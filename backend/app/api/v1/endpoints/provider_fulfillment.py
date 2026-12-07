from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.dependencies import get_current_user, require_provider
from app.models.user import User
from app.schemas.common import StandardResponse
from app.schemas.user import ProviderProfileResponse
from app.schemas.provider_fulfillment import (
    ProviderAvailabilityUpdate,
    ProviderServiceAreaUpdate,
    ProviderStatusUpdateRequest,
    ProviderJobDeclineRequest,
    ProviderJobCompleteRequest,
    ProviderJobItemResponse,
    ProviderDashboardResponse,
    ProviderCapabilitiesUpdateRequest,
    ProviderCapabilityItemResponse,
)
from app.services.provider_fulfillment_service import (
    get_provider_profile,
    update_provider_availability,
    update_provider_service_area,
    list_available_job_requests,
    get_provider_booking_detail,
    accept_booking_atomic,
    decline_booking,
    update_booking_status,
    complete_booking,
    list_provider_assigned_bookings,
    get_provider_dashboard_metrics,
    get_provider_capabilities,
    replace_provider_capabilities,
)

router = APIRouter()


@router.put(
    "/availability",
    response_model=StandardResponse[ProviderProfileResponse],
    summary="Toggle Technician Availability (ONLINE / OFFLINE)",
    description="Updates provider real-time dispatch availability in database.",
)
def set_availability(
    payload: ProviderAvailabilityUpdate,
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    profile = update_provider_availability(db, provider, payload)
    return StandardResponse(
        success=True,
        message=f"Provider availability set to {'ONLINE' if profile.is_online else 'OFFLINE'}.",
        data=profile,
    )


@router.put(
    "/service-area",
    response_model=StandardResponse[ProviderProfileResponse],
    summary="Configure Operational Locality & Geofence Radius",
    description="Updates operational city, operating radius in km, and current GPS coordinates.",
)
def set_service_area(
    payload: ProviderServiceAreaUpdate,
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    profile = update_provider_service_area(db, provider, payload)
    return StandardResponse(
        success=True,
        message="Provider service locality and geofence parameters updated successfully.",
        data=profile,
    )


@router.get(
    "/dashboard",
    response_model=StandardResponse[ProviderDashboardResponse],
    summary="Provider Operations Dashboard Telemetry",
    description="Computes real-time operational dashboard stats, today's jobs count, earnings, and active booking.",
)
def get_dashboard(
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    metrics = get_provider_dashboard_metrics(db, provider)
    return StandardResponse(
        success=True,
        message="Provider operational dashboard retrieved successfully.",
        data=metrics,
    )


@router.get(
    "/bookings/requests",
    response_model=StandardResponse[List[ProviderJobItemResponse]],
    summary="Stream Available Service Requests",
    description="Returns incoming unassigned bookings eligible for provider acceptance, excluding declined ones.",
)
def get_available_requests(
    limit: int = Query(default=50, ge=1, le=100),
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    requests = list_available_job_requests(db, provider, limit=limit)
    return StandardResponse(
        success=True,
        message=f"Retrieved {len(requests)} available service requests.",
        data=[ProviderJobItemResponse(**r) for r in requests],
    )


@router.get(
    "/bookings/active",
    response_model=StandardResponse[List[ProviderJobItemResponse]],
    summary="Active Assigned Bookings",
    description="Returns in-flight jobs currently assigned to this technician (accepted, on_the_way, arrived, in_progress).",
)
def get_active_bookings(
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    active_jobs = list_provider_assigned_bookings(db, provider, filter_type="active")
    return StandardResponse(
        success=True,
        message=f"Retrieved {len(active_jobs)} active assigned jobs.",
        data=[ProviderJobItemResponse(**j) for j in active_jobs],
    )


@router.get(
    "/bookings/history",
    response_model=StandardResponse[List[ProviderJobItemResponse]],
    summary="Completed Job History",
    description="Returns historical completed jobs and earnings for this technician.",
)
def get_job_history(
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    history_jobs = list_provider_assigned_bookings(db, provider, filter_type="completed")
    return StandardResponse(
        success=True,
        message=f"Retrieved {len(history_jobs)} completed jobs in history.",
        data=[ProviderJobItemResponse(**j) for j in history_jobs],
    )


@router.get(
    "/bookings/{identifier}",
    response_model=StandardResponse[ProviderJobItemResponse],
    summary="Provider Job Detail",
    description="Retrieves comprehensive booking details and customer location for a specific job.",
)
def get_job_detail(
    identifier: str,
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    job = get_provider_booking_detail(db, provider, identifier)
    return StandardResponse(
        success=True,
        message="Service job detail retrieved successfully.",
        data=ProviderJobItemResponse(**job),
    )


@router.post(
    "/bookings/{identifier}/accept",
    response_model=StandardResponse[ProviderJobItemResponse],
    summary="Atomic Job Acceptance",
    description="Locks and accepts booking atomically for this provider. Prevents double acceptance with HTTP 409.",
)
def accept_job(
    identifier: str,
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    accepted_job = accept_booking_atomic(db, provider, identifier)
    return StandardResponse(
        success=True,
        message="Service job successfully accepted and locked to your schedule.",
        data=ProviderJobItemResponse(**accepted_job),
    )


@router.post(
    "/bookings/{identifier}/decline",
    response_model=StandardResponse[dict],
    summary="Decline Service Request",
    description="Logs technician decline reason without cancelling booking, making it available for alternative matching.",
)
def decline_job(
    identifier: str,
    payload: Optional[ProviderJobDeclineRequest] = None,
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    result = decline_booking(db, provider, identifier, payload)
    return StandardResponse(
        success=True,
        message="Service request declined and returned to candidate matching pool.",
        data=result,
    )


@router.put(
    "/bookings/{identifier}/status",
    response_model=StandardResponse[ProviderJobItemResponse],
    summary="Sequential Job Status Progression",
    description="Advances status: accepted -> on_the_way -> arrived -> in_progress -> completed. Enforces strict state sequence.",
)
def update_status(
    identifier: str,
    payload: ProviderStatusUpdateRequest,
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    updated_job = update_booking_status(db, provider, identifier, payload)
    return StandardResponse(
        success=True,
        message=f"Job status successfully updated to '{payload.status}'.",
        data=ProviderJobItemResponse(**updated_job),
    )


@router.post(
    "/bookings/{identifier}/complete",
    response_model=StandardResponse[ProviderJobItemResponse],
    summary="Finalize and Complete Service Delivery",
    description="Records actual final billing, writes completion remarks, and increments technician completed jobs counter.",
)
def complete_job(
    identifier: str,
    payload: Optional[ProviderJobCompleteRequest] = None,
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    completed = complete_booking(db, provider, identifier, payload)
    return StandardResponse(
        success=True,
        message="Service job finalized, billing logged, and marked COMPLETED.",
        data=ProviderJobItemResponse(**completed),
    )


@router.get(
    "/capabilities",
    response_model=StandardResponse[List[ProviderCapabilityItemResponse]],
    summary="List Provider Service Capabilities",
    description="Retrieves service catalogue skills/capabilities associated with the authenticated provider.",
)
def list_capabilities(
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    caps = get_provider_capabilities(db, provider)
    return StandardResponse(
        success=True,
        message=f"Retrieved {len(caps)} registered service capabilities.",
        data=caps,
    )


@router.put(
    "/capabilities",
    response_model=StandardResponse[List[ProviderCapabilityItemResponse]],
    summary="Update Provider Service Capabilities",
    description="Replaces the authenticated provider's skill capabilities from service IDs, slugs, or structured entries.",
)
def update_capabilities(
    payload: ProviderCapabilitiesUpdateRequest,
    db: Session = Depends(get_db),
    provider: User = Depends(require_provider),
):
    caps = replace_provider_capabilities(db, provider, payload)
    return StandardResponse(
        success=True,
        message=f"Updated provider capabilities ({len(caps)} services registered).",
        data=caps,
    )
