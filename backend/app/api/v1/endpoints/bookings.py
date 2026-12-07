from typing import List, Optional
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.dependencies import get_current_user, require_customer
from app.models.user import User
from app.schemas.booking import (
    BookingCreateRequest,
    BookingResponse,
    BookingCancelRequest,
    BookingStatusHistoryResponse,
)
from app.schemas.service import ServiceItemResponse
from app.schemas.common import StandardResponse
from app.services.booking_service import (
    create_booking,
    get_customer_bookings,
    get_booking_by_ref_or_id,
    cancel_booking,
)

router = APIRouter(prefix="/bookings")


def _format_booking_response(booking) -> BookingResponse:
    """Helper to convert ORM Booking model into complete BookingResponse schema."""
    service_item_resp = None
    if booking.service_item:
        service_item_resp = ServiceItemResponse.model_validate(booking.service_item)

    history_resp = [
        BookingStatusHistoryResponse.model_validate(h)
        for h in (booking.status_history or [])
    ]

    assigned_provider_id = None
    assigned_provider_name = None
    assigned_provider_phone = None
    assigned_provider_rating = None

    assignments = booking.assignments or []
    preferred_assignment = next(
        (a for a in assignments if a.status in ("accepted", "completed")),
        None,
    ) or next((a for a in assignments if a.status == "offered"), None)
    if preferred_assignment and preferred_assignment.provider_profile:
        prof = preferred_assignment.provider_profile
        assigned_provider_id = prof.id
        assigned_provider_name = prof.business_name or (prof.user.full_name if prof.user else None)
        assigned_provider_phone = prof.user.phone_number if prof.user else None
        assigned_provider_rating = prof.average_rating

    return BookingResponse(
        id=booking.id,
        booking_reference=booking.booking_reference,
        customer_id=booking.customer_id,
        service_item_id=booking.service_item_id,
        status=booking.status,
        booking_type=booking.booking_type,
        scheduled_time=booking.scheduled_time,
        pickup_address=booking.pickup_address,
        service_latitude=booking.service_latitude,
        service_longitude=booking.service_longitude,
        problem_description=booking.problem_description,
        voice_note_url=booking.voice_note_url,
        problem_photo_url=booking.problem_photo_url,
        estimated_price=booking.estimated_price,
        final_price=booking.final_price,
        created_at=booking.created_at,
        updated_at=booking.updated_at,
        service_item=service_item_resp,
        customer_name=booking.customer.full_name if booking.customer else None,
        customer_phone=booking.customer.phone_number if booking.customer else None,
        assigned_provider_id=assigned_provider_id,
        assigned_provider_name=assigned_provider_name,
        assigned_provider_phone=assigned_provider_phone,
        assigned_provider_rating=assigned_provider_rating,
        status_history=history_resp,
    )


@router.post(
    "",
    response_model=StandardResponse[BookingResponse],
    status_code=status.HTTP_201_CREATED,
    summary="Create a new service booking",
    description="Submits an instant or scheduled service request, binds it to the authenticated customer, and initialises audit history.",
)
def create_new_booking(
    payload: BookingCreateRequest,
    current_user: User = Depends(require_customer),
    db: Session = Depends(get_db),
):
    booking = create_booking(db, current_user, payload)
    return StandardResponse(
        success=True,
        message=f"Booking created successfully with reference '{booking.booking_reference}'.",
        data=_format_booking_response(booking),
    )


@router.get(
    "",
    response_model=StandardResponse[List[BookingResponse]],
    summary="Retrieve authenticated customer's booking history",
    description="Returns all service requests placed by the active customer with optional status filtering.",
)
def list_customer_bookings(
    status_filter: Optional[str] = Query(default=None, alias="status", description="Filter by status (requested, matching, completed, etc.)"),
    current_user: User = Depends(require_customer),
    db: Session = Depends(get_db),
):
    bookings = get_customer_bookings(db, current_user.id, status_filter=status_filter)
    return StandardResponse(
        success=True,
        message=f"Retrieved {len(bookings)} bookings for customer.",
        data=[_format_booking_response(b) for b in bookings],
    )


@router.get(
    "/{identifier}",
    response_model=StandardResponse[BookingResponse],
    summary="Get booking details by ID or reference",
    description="Fetches full booking details with audit trail. Strictly enforces customer ownership.",
)
def get_booking_details(
    identifier: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = get_booking_by_ref_or_id(db, identifier, current_user)
    return StandardResponse(
        success=True,
        message=f"Booking '{booking.booking_reference}' retrieved successfully.",
        data=_format_booking_response(booking),
    )


@router.post(
    "/{identifier}/cancel",
    response_model=StandardResponse[BookingResponse],
    summary="Cancel a booking",
    description="Cancels an eligible pending booking and appends the cancellation reason to the status audit trail.",
)
def cancel_existing_booking(
    identifier: str,
    payload: Optional[BookingCancelRequest] = None,
    current_user: User = Depends(require_customer),
    db: Session = Depends(get_db),
):
    reason = payload.reason if payload else "Cancelled by customer"
    cancelled = cancel_booking(db, identifier, current_user, reason=reason)
    return StandardResponse(
        success=True,
        message=f"Booking '{cancelled.booking_reference}' has been cancelled.",
        data=_format_booking_response(cancelled),
    )
