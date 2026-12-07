import math
from datetime import datetime, timezone, date
from decimal import Decimal
from typing import List, Optional, Tuple, Dict, Any
from fastapi import HTTPException, status
from sqlalchemy.orm import Session, joinedload
from sqlalchemy import func, or_, and_

from app.models.user import User, ProviderProfile
from app.models.service import ServiceItem, ServiceCategory
from app.models.booking import Booking, BookingStatusHistory
from app.models.provider import ProviderAssignment, ProviderCapability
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


def calculate_haversine_distance(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Calculates spherical distance in kilometers between two GPS coordinates."""
    r = 6371.0  # Earth's mean radius in kilometers
    dlat = math.radians(lat2 - lat1)
    dlon = math.radians(lon2 - lon1)
    a = (math.sin(dlat / 2) ** 2 +
         math.cos(math.radians(lat1)) * math.cos(math.radians(lat2)) *
         math.sin(dlon / 2) ** 2)
    c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
    return round(r * c, 2)


def get_provider_profile(db: Session, user: User) -> ProviderProfile:
    """Resolves provider profile entity with RBAC verification."""
    if user.role != "service_provider" and user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Forbidden: Only authenticated service providers can perform this operation.",
        )
    profile = db.query(ProviderProfile).filter(ProviderProfile.user_id == user.id).first()
    if not profile:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Provider profile not found for the authenticated account.",
        )
    return profile


def update_provider_availability(
    db: Session,
    provider_user: User,
    data: ProviderAvailabilityUpdate,
) -> ProviderProfile:
    """Updates real-time technician availability flag in database."""
    profile = get_provider_profile(db, provider_user)
    profile.is_online = data.is_online
    db.commit()
    db.refresh(profile)
    return profile


def update_provider_service_area(
    db: Session,
    provider_user: User,
    data: ProviderServiceAreaUpdate,
) -> ProviderProfile:
    """Updates provider locality, operational geofence radius, and telemetry coordinates."""
    profile = get_provider_profile(db, provider_user)
    if data.operating_city is not None:
        profile.operating_city = data.operating_city.strip()
    if data.service_radius_km is not None:
        profile.service_radius_km = data.service_radius_km
    if data.latitude is not None:
        profile.current_latitude = data.latitude
    if data.longitude is not None:
        profile.current_longitude = data.longitude
    db.commit()
    db.refresh(profile)
    return profile


def _format_booking_for_provider(
    booking: Booking,
    provider_lat: Optional[float] = None,
    provider_lon: Optional[float] = None,
) -> Dict[str, Any]:
    """Helper to construct rich ProviderJobItemResponse dictionary with safety defaults."""
    distance = 0.0
    if provider_lat is not None and provider_lon is not None and booking.service_latitude and booking.service_longitude:
        distance = calculate_haversine_distance(
            provider_lat, provider_lon, booking.service_latitude, booking.service_longitude
        )

    # Determine assigned provider if any
    assigned_id = None
    for asgn in booking.assignments:
        if asgn.status in ["accepted", "completed"]:
            assigned_id = asgn.provider_profile_id
            break

    cust_name = booking.customer.full_name if booking.customer else "Fixora Customer"
    cust_phone = booking.customer.phone_number if booking.customer else ""

    service_name = booking.service_item.name if booking.service_item else "General Service"
    cat_name = booking.service_item.category.name if booking.service_item and booking.service_item.category else "Services"
    cat_slug = booking.service_item.category.slug if booking.service_item and booking.service_item.category else "general"

    return {
        "id": booking.id,
        "booking_reference": booking.booking_reference,
        "customer_id": booking.customer_id,
        "customer_name": cust_name,
        "customer_phone": cust_phone,
        "service_item_id": booking.service_item_id,
        "service_name": service_name,
        "category_name": cat_name,
        "category_slug": cat_slug,
        "status": booking.status,
        "booking_type": booking.booking_type,
        "scheduled_time": booking.scheduled_time,
        "pickup_address": booking.pickup_address,
        "service_latitude": booking.service_latitude,
        "service_longitude": booking.service_longitude,
        "distance_km": distance,
        "problem_description": booking.problem_description,
        "problem_photo_url": booking.problem_photo_url,
        "voice_note_url": booking.voice_note_url,
        "estimated_price": booking.estimated_price,
        "final_price": booking.final_price,
        "created_at": booking.created_at,
        "updated_at": booking.updated_at,
        "assigned_provider_id": assigned_id,
        "status_history": booking.status_history,
    }


def list_available_job_requests(
    db: Session,
    provider_user: User,
    limit: int = 50,
) -> List[Dict[str, Any]]:
    """
    Returns unassigned or newly requested bookings eligible for technician acceptance.
    Excludes offline providers, bookings already accepted by any technician, previously
    rejected by this technician, and exclusive offers directed to another provider.
    """
    profile = get_provider_profile(db, provider_user)

    if not profile.is_online:
        return []

    # Subquery for bookings rejected/declined by this specific provider
    declined_subquery = (
        db.query(ProviderAssignment.booking_id)
        .filter(
            ProviderAssignment.provider_profile_id == profile.id,
            ProviderAssignment.status.in_(["rejected", "declined"]),
        )
    )

    # Subquery for bookings already accepted by ANY provider
    accepted_subquery = (
        db.query(ProviderAssignment.booking_id)
        .filter(ProviderAssignment.status.in_(["accepted", "completed"]))
    )

    # Exclusive dispatch offer protection for 'assigned' bookings
    offered_any_subquery = (
        db.query(ProviderAssignment.booking_id)
        .filter(ProviderAssignment.status == "offered")
    )
    offered_me_subquery = (
        db.query(ProviderAssignment.booking_id)
        .filter(
            ProviderAssignment.status == "offered",
            ProviderAssignment.provider_profile_id == profile.id,
        )
    )

    # Fetch available bookings
    query = (
        db.query(Booking)
        .options(
            joinedload(Booking.service_item).joinedload(ServiceItem.category),
            joinedload(Booking.customer),
            joinedload(Booking.status_history),
            joinedload(Booking.assignments),
        )
        .filter(
            or_(
                Booking.status.in_(["requested", "matching"]),
                and_(
                    Booking.status == "assigned",
                    or_(
                        Booking.id.in_(offered_me_subquery),
                        ~Booking.id.in_(offered_any_subquery),
                    ),
                ),
            ),
            ~Booking.id.in_(declined_subquery),
            ~Booking.id.in_(accepted_subquery),
        )
        .order_by(Booking.created_at.desc())
        .limit(limit)
    )

    bookings = query.all()
    results = [
        _format_booking_for_provider(
            b, profile.current_latitude, profile.current_longitude
        )
        for b in bookings
    ]

    return results


def get_provider_booking_detail(
    db: Session,
    provider_user: User,
    identifier: str,
) -> Dict[str, Any]:
    """
    Retrieves complete job details for a provider.
    Enforces authorization: booking must be either available or assigned to this provider.
    """
    profile = get_provider_profile(db, provider_user)

    query = db.query(Booking).options(
        joinedload(Booking.service_item).joinedload(ServiceItem.category),
        joinedload(Booking.customer),
        joinedload(Booking.status_history),
        joinedload(Booking.assignments),
    )

    if identifier.isdigit():
        booking = query.filter(Booking.id == int(identifier)).first()
    else:
        booking = query.filter(Booking.booking_reference == identifier.strip()).first()

    if not booking:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Booking '{identifier}' was not found.",
        )

    # Authorization Check:
    # If the booking is already accepted or in-progress, verify it belongs to this provider
    if booking.status in ["accepted", "on_the_way", "arrived", "in_progress", "completed"]:
        assigned_to_this_provider = any(
            a.provider_profile_id == profile.id and a.status in ["accepted", "completed"]
            for a in booking.assignments
        )
        if not assigned_to_this_provider and provider_user.role != "admin":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Access forbidden: This job is assigned to another service provider.",
            )
    elif booking.status == "assigned":
        offered_exists = any(a.status == "offered" for a in booking.assignments)
        offered_to_me = any(
            a.provider_profile_id == profile.id and a.status == "offered"
            for a in booking.assignments
        )
        if offered_exists and not offered_to_me and provider_user.role != "admin":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Access forbidden: This job offer is dispatched to another service provider.",
            )
    elif booking.status in ["cancelled", "rejected"]:
        related = any(a.provider_profile_id == profile.id for a in booking.assignments)
        if not related and provider_user.role != "admin":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Access forbidden: Cannot access '{booking.status}' booking not assigned to you.",
            )

    return _format_booking_for_provider(
        booking, profile.current_latitude, profile.current_longitude
    )


def accept_booking_atomic(
    db: Session,
    provider_user: User,
    identifier: str,
) -> Dict[str, Any]:
    """
    Atomically locks and accepts a service booking for the authenticated technician.
    Prevents race conditions / double acceptance using transaction isolation.
    """
    profile = get_provider_profile(db, provider_user)

    # Resolve booking with row locking
    query = db.query(Booking).options(
        joinedload(Booking.service_item).joinedload(ServiceItem.category),
        joinedload(Booking.customer),
        joinedload(Booking.status_history),
        joinedload(Booking.assignments),
    )

    if identifier.isdigit():
        booking = query.filter(Booking.id == int(identifier)).with_for_update().first()
    else:
        booking = query.filter(Booking.booking_reference == identifier.strip()).with_for_update().first()

    if not booking:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Booking '{identifier}' was not found.",
        )

    # Validation: Is booking already idempotently accepted by this provider?
    if any(
        a.provider_profile_id == profile.id and a.status == "accepted"
        for a in booking.assignments
    ) and booking.status in ["accepted", "on_the_way", "arrived", "in_progress"]:
        return _format_booking_for_provider(
            booking, profile.current_latitude, profile.current_longitude
        )

    # Provider availability guard
    if not profile.is_online:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="You must be ONLINE to accept incoming service bookings.",
        )

    # Validation: Is booking eligible for acceptance?
    if booking.status not in ["requested", "matching", "assigned"]:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Cannot accept booking: It is currently '{booking.status}' and no longer available.",
        )

    # Check if another provider has already accepted or completed it in assignments
    if any(a.status in ["accepted", "completed"] and a.provider_profile_id != profile.id for a in booking.assignments):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="This booking has already been accepted by another service provider.",
        )

    # If booking is exclusively dispatched ('assigned'), require offered assignment to this provider
    if booking.status == "assigned":
        offered_assignments = [a for a in booking.assignments if a.status == "offered"]
        if offered_assignments and not any(
            a.provider_profile_id == profile.id for a in offered_assignments
        ):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="This booking is currently reserved for another dispatched provider.",
            )

    now = datetime.now(timezone.utc)
    prev_status = booking.status

    # Update or create ProviderAssignment
    assignment = None
    for a in booking.assignments:
        if a.provider_profile_id == profile.id:
            assignment = a
        elif a.status == "offered":
            a.status = "expired"
            a.responded_at = now

    if assignment:
        assignment.status = "accepted"
        assignment.responded_at = now
    else:
        assignment = ProviderAssignment(
            booking_id=booking.id,
            provider_profile_id=profile.id,
            status="accepted",
            dispatch_order=1,
            offered_at=now,
            responded_at=now,
        )
        db.add(assignment)

    # Update Booking Status
    booking.status = "accepted"

    # Append to BookingStatusHistory audit trail
    history = BookingStatusHistory(
        booking_id=booking.id,
        from_status=prev_status,
        to_status="accepted",
        changed_by_user_id=provider_user.id,
        notes=f"Job accepted by provider: {profile.business_name or provider_user.full_name}",
    )
    db.add(history)

    db.commit()
    db.refresh(booking)

    try:
        from app.services.notification_service import create_and_dispatch_notification

        provider_label = profile.business_name or provider_user.full_name
        create_and_dispatch_notification(
            db=db,
            recipient_user_id=booking.customer_id,
            event_type="booking.accepted",
            title="Expert Assigned",
            body=f"{provider_label} accepted your booking ({booking.booking_reference}).",
            booking_id=booking.id,
            booking_reference=booking.booking_reference,
            extra_data={"status": booking.status},
        )
    except Exception:
        pass

    return _format_booking_for_provider(
        booking, profile.current_latitude, profile.current_longitude
    )


def decline_booking(
    db: Session,
    provider_user: User,
    identifier: str,
    data: Optional[ProviderJobDeclineRequest] = None,
) -> Dict[str, Any]:
    """
    Logs provider decline reason without cancelling customer booking,
    re-queuing request for other candidate providers.
    """
    profile = get_provider_profile(db, provider_user)

    query = db.query(Booking)
    if identifier.isdigit():
        booking = query.filter(Booking.id == int(identifier)).first()
    else:
        booking = query.filter(Booking.booking_reference == identifier.strip()).first()

    if not booking:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Booking '{identifier}' was not found.",
        )

    if booking.status in ["completed", "cancelled", "rejected"]:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Cannot decline booking with terminal status '{booking.status}'.",
        )

    if booking.status in ["accepted", "on_the_way", "arrived", "in_progress"]:
        accepted_other = (
            db.query(ProviderAssignment)
            .filter(
                ProviderAssignment.booking_id == booking.id,
                ProviderAssignment.status == "accepted",
                ProviderAssignment.provider_profile_id != profile.id,
            )
            .first()
        )
        if accepted_other:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="This booking has already been accepted by another service provider.",
            )

    reason_msg = data.reason if data and data.reason else "Declined by service provider."
    now = datetime.now(timezone.utc)
    prev_status = booking.status

    # Record or update rejected assignment
    assignment = (
        db.query(ProviderAssignment)
        .filter(
            ProviderAssignment.booking_id == booking.id,
            ProviderAssignment.provider_profile_id == profile.id,
        )
        .first()
    )

    if assignment:
        assignment.status = "rejected"
        assignment.responded_at = now
        assignment.provider_notes = reason_msg
    else:
        assignment = ProviderAssignment(
            booking_id=booking.id,
            provider_profile_id=profile.id,
            status="rejected",
            dispatch_order=1,
            offered_at=now,
            responded_at=now,
            provider_notes=reason_msg,
        )
        db.add(assignment)

    db.flush()

    # If an assigned/accepted job by this provider was declined, return booking to 'matching' pool
    if booking.status in ["assigned", "accepted"]:
        remaining_active = (
            db.query(ProviderAssignment)
            .filter(
                ProviderAssignment.booking_id == booking.id,
                ProviderAssignment.status.in_(["offered", "accepted"]),
            )
            .first()
        )
        if not remaining_active:
            booking.status = "matching"

    # Audit history record
    history = BookingStatusHistory(
        booking_id=booking.id,
        from_status=prev_status,
        to_status=booking.status,
        changed_by_user_id=provider_user.id,
        notes=f"Provider {profile.id} declined job: {reason_msg}",
    )
    db.add(history)

    db.commit()

    return {
        "success": True,
        "message": "Job request declined successfully.",
        "booking_reference": booking.booking_reference,
    }


def update_booking_status(
    db: Session,
    provider_user: User,
    identifier: str,
    data: ProviderStatusUpdateRequest,
) -> Dict[str, Any]:
    """
    Advances booking lifecycle sequentially (accepted -> on_the_way -> arrived -> in_progress -> completed).
    Enforces authorization: only the assigned provider can advance status.
    """
    profile = get_provider_profile(db, provider_user)

    query = db.query(Booking).options(
        joinedload(Booking.service_item).joinedload(ServiceItem.category),
        joinedload(Booking.customer),
        joinedload(Booking.status_history),
        joinedload(Booking.assignments),
    )

    if identifier.isdigit():
        booking = query.filter(Booking.id == int(identifier)).first()
    else:
        booking = query.filter(Booking.booking_reference == identifier.strip()).first()

    if not booking:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Booking '{identifier}' was not found.",
        )

    # Verify that this provider is the assigned provider
    assignment = next(
        (a for a in booking.assignments if a.provider_profile_id == profile.id and a.status in ["accepted", "completed"]),
        None,
    )
    if not assignment and provider_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Forbidden: You are not the assigned service provider for this booking.",
        )

    # Normalize target status and validate allowed state transitions
    raw_target = data.status.strip().lower()
    # Normalize aliases
    status_aliases = {
        "en_route": "on_the_way",
        "service_started": "in_progress",
        "started": "in_progress",
    }
    target_status = status_aliases.get(raw_target, raw_target)

    # Sequential transition matrix
    allowed_transitions = {
        "accepted": ["on_the_way", "arrived"],
        "on_the_way": ["arrived"],
        "arrived": ["in_progress"],
        "in_progress": ["completed"],
        "completed": [],
        "cancelled": [],
    }

    current_status = booking.status.lower()
    valid_targets = allowed_transitions.get(current_status, [])

    if target_status not in valid_targets and target_status != current_status:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Invalid status transition from '{current_status}' to '{target_status}'. Valid next states: {valid_targets}",
        )

    # Apply state changes if not redundant
    now = datetime.now(timezone.utc)
    if target_status != current_status:
        booking.status = target_status
        if assignment:
            if target_status == "arrived":
                assignment.arrived_at = now
            elif target_status == "completed":
                assignment.completed_at = now
                assignment.status = "completed"
        if target_status == "completed":
            if booking.final_price is None:
                booking.final_price = booking.estimated_price or Decimal("500.00")
            profile.completed_jobs_count = (profile.completed_jobs_count or 0) + 1

        history = BookingStatusHistory(
            booking_id=booking.id,
            from_status=current_status,
            to_status=target_status,
            changed_by_user_id=provider_user.id,
            notes=data.notes or f"Status transitioned to '{target_status}' by technician.",
        )
        db.add(history)

    # Update technician telemetry if provided
    if data.current_latitude is not None and data.current_longitude is not None:
        profile.current_latitude = data.current_latitude
        profile.current_longitude = data.current_longitude

    db.commit()
    db.refresh(booking)

    try:
        from app.services.notification_service import create_and_dispatch_notification

        evt = "booking.completed" if booking.status == "completed" else "booking.status_updated"
        create_and_dispatch_notification(
            db=db,
            recipient_user_id=booking.customer_id,
            event_type=evt,
            title=f"Booking {booking.status.replace('_', ' ').title()}",
            body=f"Your booking {booking.booking_reference} is now {booking.status.replace('_', ' ')}.",
            booking_id=booking.id,
            booking_reference=booking.booking_reference,
            extra_data={"status": booking.status},
        )
    except Exception:
        pass

    return _format_booking_for_provider(
        booking, profile.current_latitude, profile.current_longitude
    )


def complete_booking(
    db: Session,
    provider_user: User,
    identifier: str,
    data: Optional[ProviderJobCompleteRequest] = None,
) -> Dict[str, Any]:
    """
    Finalizes service delivery: records actual price, increments provider job counter,
    and transitions booking to completed state.
    """
    profile = get_provider_profile(db, provider_user)

    query = db.query(Booking).options(
        joinedload(Booking.service_item).joinedload(ServiceItem.category),
        joinedload(Booking.customer),
        joinedload(Booking.status_history),
        joinedload(Booking.assignments),
    )

    if identifier.isdigit():
        booking = query.filter(Booking.id == int(identifier)).first()
    else:
        booking = query.filter(Booking.booking_reference == identifier.strip()).first()

    if not booking:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Booking '{identifier}' was not found.",
        )

    # Check assignment
    assignment = next(
        (a for a in booking.assignments if a.provider_profile_id == profile.id and a.status in ["accepted", "completed"]),
        None,
    )
    if not assignment and provider_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Forbidden: You are not the assigned service provider for this booking.",
        )

    # Check lifecycle eligibility before completing
    if booking.status == "completed":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Booking has already been completed.",
        )
    if booking.status not in ["arrived", "in_progress"]:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Cannot complete booking with status '{booking.status}'. Advance workflow to 'arrived' or 'in_progress' first.",
        )

    now = datetime.now(timezone.utc)
    prev_status = booking.status

    # Set completion values
    booking.status = "completed"
    final_amount = data.final_price if (data and data.final_price is not None) else (booking.estimated_price or Decimal("500.00"))
    booking.final_price = final_amount

    if assignment:
        assignment.completed_at = now
        assignment.status = "completed"
        if data and data.completion_notes:
            assignment.provider_notes = data.completion_notes

    # Increment completed jobs count on provider profile
    profile.completed_jobs_count = (profile.completed_jobs_count or 0) + 1

    history = BookingStatusHistory(
        booking_id=booking.id,
        from_status=prev_status,
        to_status="completed",
        changed_by_user_id=provider_user.id,
        notes=data.completion_notes if (data and data.completion_notes) else f"Work completed by provider. Final billing: ₹{final_amount}",
    )
    db.add(history)

    db.commit()
    db.refresh(booking)

    try:
        from app.services.notification_service import create_and_dispatch_notification

        provider_label = profile.business_name or provider_user.full_name
        create_and_dispatch_notification(
            db=db,
            recipient_user_id=booking.customer_id,
            event_type="booking.accepted",
            title="Expert Assigned",
            body=f"{provider_label} accepted your booking ({booking.booking_reference}).",
            booking_id=booking.id,
            booking_reference=booking.booking_reference,
            extra_data={"status": booking.status},
        )
    except Exception:
        pass

    return _format_booking_for_provider(
        booking, profile.current_latitude, profile.current_longitude
    )


def list_provider_assigned_bookings(
    db: Session,
    provider_user: User,
    filter_type: str = "all",
) -> List[Dict[str, Any]]:
    """
    Retrieves all service bookings assigned to the authenticated provider.
    filter_type options: 'active', 'completed', 'all'.
    """
    profile = get_provider_profile(db, provider_user)

    assigned_booking_ids = (
        db.query(ProviderAssignment.booking_id)
        .filter(
            ProviderAssignment.provider_profile_id == profile.id,
            ProviderAssignment.status.in_(["accepted", "completed"]),
        )
        .scalar_subquery()
    )

    query = (
        db.query(Booking)
        .options(
            joinedload(Booking.service_item).joinedload(ServiceItem.category),
            joinedload(Booking.customer),
            joinedload(Booking.status_history),
            joinedload(Booking.assignments),
        )
        .filter(Booking.id.in_(assigned_booking_ids))
    )

    if filter_type == "active":
        query = query.filter(Booking.status.in_(["accepted", "on_the_way", "arrived", "in_progress"]))
    elif filter_type == "completed":
        query = query.filter(Booking.status.in_(["completed"]))

    bookings = query.order_by(Booking.created_at.desc()).all()

    return [
        _format_booking_for_provider(
            b, profile.current_latitude, profile.current_longitude
        )
        for b in bookings
    ]


def get_provider_dashboard_metrics(
    db: Session,
    provider_user: User,
) -> ProviderDashboardResponse:
    """
    Computes real-time operational dashboard stats for the technician:
    - Today's completed jobs and active jobs
    - Today's earnings sum
    - Count of available requests
    - Active assigned booking (if any)
    """
    profile = get_provider_profile(db, provider_user)

    # 1. Active assigned bookings
    active_assignments = (
        db.query(Booking)
        .join(ProviderAssignment, ProviderAssignment.booking_id == Booking.id)
        .options(
            joinedload(Booking.service_item).joinedload(ServiceItem.category),
            joinedload(Booking.customer),
            joinedload(Booking.status_history),
            joinedload(Booking.assignments),
        )
        .filter(
            ProviderAssignment.provider_profile_id == profile.id,
            ProviderAssignment.status == "accepted",
            Booking.status.in_(["accepted", "on_the_way", "arrived", "in_progress"]),
        )
        .all()
    )

    active_jobs_count = len(active_assignments)
    active_booking_dict = None
    if active_assignments:
        active_booking_dict = _format_booking_for_provider(
            active_assignments[0], profile.current_latitude, profile.current_longitude
        )

    # 2. Today's completed jobs
    today_start = datetime.now(timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)
    today_completed = (
        db.query(Booking)
        .join(ProviderAssignment, ProviderAssignment.booking_id == Booking.id)
        .filter(
            ProviderAssignment.provider_profile_id == profile.id,
            ProviderAssignment.status == "completed",
            Booking.status == "completed",
            ProviderAssignment.completed_at >= today_start,
        )
        .all()
    )

    today_earnings = sum(
        (b.final_price or b.estimated_price or Decimal("0.00")) for b in today_completed
    )
    today_jobs_count = len(today_completed) + active_jobs_count

    # 3. Available unassigned requests count
    available_requests = list_available_job_requests(db, provider_user, limit=100)
    pending_available_count = len(available_requests)

    return ProviderDashboardResponse(
        provider_profile_id=profile.id,
        business_name=profile.business_name,
        is_online=profile.is_online,
        operating_city=profile.operating_city,
        service_radius_km=profile.service_radius_km,
        today_jobs_count=today_jobs_count,
        active_jobs_count=active_jobs_count,
        pending_available_count=pending_available_count,
        completed_jobs_count=profile.completed_jobs_count or 0,
        today_earnings=Decimal(str(today_earnings)),
        average_rating=profile.average_rating or 5.0,
        active_booking=ProviderJobItemResponse(**active_booking_dict) if active_booking_dict else None,
    )


def get_provider_capabilities(
    db: Session,
    provider_user: User,
) -> List[ProviderCapabilityItemResponse]:
    """Lists all registered skill capabilities for the authenticated provider."""
    profile = get_provider_profile(db, provider_user)
    caps = (
        db.query(ProviderCapability)
        .options(joinedload(ProviderCapability.service_item).joinedload(ServiceItem.category))
        .filter(ProviderCapability.provider_profile_id == profile.id)
        .all()
    )
    results: List[ProviderCapabilityItemResponse] = []
    for cap in caps:
        item = cap.service_item
        if not item:
            continue
        results.append(
            ProviderCapabilityItemResponse(
                id=cap.id,
                service_item_id=item.id,
                service_slug=item.slug,
                service_name=item.name,
                category_slug=item.category.slug if item.category else None,
                category_name=item.category.name if item.category else None,
                experience_tier=cap.experience_tier,
                is_certified=cap.is_certified,
            )
        )
    return results


def replace_provider_capabilities(
    db: Session,
    provider_user: User,
    data: ProviderCapabilitiesUpdateRequest,
) -> List[ProviderCapabilityItemResponse]:
    """Replaces the provider's skill capability rows based on service IDs, slugs, or entries."""
    profile = get_provider_profile(db, provider_user)

    entries: List[Tuple[int, str, bool]] = []
    seen_ids = set()

    if data.capabilities:
        for entry in data.capabilities:
            item = None
            if entry.service_item_id:
                item = db.query(ServiceItem).filter(ServiceItem.id == entry.service_item_id).first()
            elif entry.service_slug:
                item = db.query(ServiceItem).filter(ServiceItem.slug == entry.service_slug.strip().lower()).first()
            if not item:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail="Specified service capability item does not exist.",
                )
            if item.id not in seen_ids:
                seen_ids.add(item.id)
                tier = (entry.experience_tier or "standard").strip().lower()
                if tier not in ("apprentice", "standard", "master"):
                    tier = "standard"
                entries.append((item.id, tier, bool(entry.is_certified)))

    if data.service_item_ids:
        for sid in data.service_item_ids:
            item = db.query(ServiceItem).filter(ServiceItem.id == sid).first()
            if not item:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail=f"Service item #{sid} not found.",
                )
            if item.id not in seen_ids:
                seen_ids.add(item.id)
                entries.append((item.id, "standard", True))

    if data.service_slugs:
        for slug in data.service_slugs:
            item = db.query(ServiceItem).filter(ServiceItem.slug == slug.strip().lower()).first()
            if not item:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail=f"Service slug '{slug}' not found.",
                )
            if item.id not in seen_ids:
                seen_ids.add(item.id)
                entries.append((item.id, "standard", True))

    db.query(ProviderCapability).filter(
        ProviderCapability.provider_profile_id == profile.id
    ).delete(synchronize_session=False)

    for item_id, tier, certified in entries:
        db.add(
            ProviderCapability(
                provider_profile_id=profile.id,
                service_item_id=item_id,
                experience_tier=tier,
                is_certified=certified,
            )
        )

    db.commit()
    return get_provider_capabilities(db, provider_user)
