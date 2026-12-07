import uuid
from datetime import datetime, timezone
from typing import List, Optional
from fastapi import HTTPException, status
from sqlalchemy.orm import Session, joinedload

from app.models.user import User, ProviderProfile
from app.models.service import ServiceItem
from app.models.booking import Booking, BookingStatusHistory
from app.models.provider import ProviderAssignment
from app.schemas.booking import BookingCreateRequest
from app.services.notification_service import (
    create_and_dispatch_notification,
    notify_eligible_providers_for_booking,
)


def generate_booking_reference() -> str:
    """Generates an academic, traceable booking reference identifier."""
    date_part = datetime.now(timezone.utc).strftime("%Y%m%d")
    unique_suffix = uuid.uuid4().hex[:6].upper()
    return f"FXR-BK-{date_part}-{unique_suffix}"


def create_booking(
    db: Session,
    customer: User,
    data: BookingCreateRequest,
) -> Booking:
    """
    Atomically registers a new customer service booking, validates service existence,
    creates audit status history, and persists the record.
    """
    # 1. Resolve requested service item
    service_item: Optional[ServiceItem] = None
    if data.service_item_id is not None:
        service_item = db.query(ServiceItem).filter(ServiceItem.id == data.service_item_id).first()
    elif data.service_slug:
        service_item = db.query(ServiceItem).filter(ServiceItem.slug == data.service_slug.strip().lower()).first()

    if not service_item or not service_item.is_active:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="The requested service catalogue item does not exist or is inactive.",
        )

    # 2. Scheduling validation
    normalized_scheduled_time = data.scheduled_time
    if data.booking_type == "scheduled":
        if normalized_scheduled_time is None:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Scheduled appointment time is required for scheduled bookings.",
            )
        if normalized_scheduled_time.tzinfo is None:
            normalized_scheduled_time = normalized_scheduled_time.replace(tzinfo=timezone.utc)
        else:
            normalized_scheduled_time = normalized_scheduled_time.astimezone(timezone.utc)
        if normalized_scheduled_time < datetime.now(timezone.utc):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Scheduled appointment time cannot be in the past.",
            )

    # 3. Provision new Booking record
    booking_ref = generate_booking_reference()
    estimated_cost = data.estimated_price if data.estimated_price is not None else service_item.base_price

    booking = Booking(
        booking_reference=booking_ref,
        customer_id=customer.id,
        service_item_id=service_item.id,
        status="requested",
        booking_type=data.booking_type or "instant",
        scheduled_time=normalized_scheduled_time,
        pickup_address=data.pickup_address.strip(),
        service_latitude=data.service_latitude,
        service_longitude=data.service_longitude,
        problem_description=data.problem_description.strip() if data.problem_description else None,
        voice_note_url=data.voice_note_url,
        problem_photo_url=data.problem_photo_url,
        estimated_price=estimated_cost,
        final_price=None,
    )
    db.add(booking)
    db.flush()  # Acquire booking.id

    # 4. Record initial status transition in audit ledger
    status_entry = BookingStatusHistory(
        booking_id=booking.id,
        from_status=None,
        to_status="requested",
        changed_by_user_id=customer.id,
        notes="Service request submitted by customer.",
    )
    db.add(status_entry)
    db.commit()
    db.refresh(booking)

    try:
        create_and_dispatch_notification(
            db=db,
            recipient_user_id=customer.id,
            event_type="booking.created",
            title="Booking Submitted",
            body=f"Your request for {service_item.name} ({booking.booking_reference}) has been submitted.",
            booking_id=booking.id,
            booking_reference=booking.booking_reference,
            extra_data={"status": booking.status},
        )
        notify_eligible_providers_for_booking(db, booking)
    except Exception:
        pass

    return booking


def get_customer_bookings(
    db: Session,
    customer_id: int,
    status_filter: Optional[str] = None,
) -> List[Booking]:
    """Retrieves all service bookings belonging to a specific authenticated customer."""
    query = (
        db.query(Booking)
        .options(
            joinedload(Booking.service_item).joinedload(ServiceItem.category),
            joinedload(Booking.status_history),
            joinedload(Booking.assignments)
            .joinedload(ProviderAssignment.provider_profile)
            .joinedload(ProviderProfile.user),
        )
        .filter(Booking.customer_id == customer_id)
    )

    if status_filter:
        query = query.filter(Booking.status == status_filter.strip().lower())

    return query.order_by(Booking.created_at.desc()).all()


def get_booking_by_ref_or_id(
    db: Session,
    identifier: str,
    current_user: User,
) -> Booking:
    """
    Retrieves a single booking by ID or reference, strictly enforcing customer ownership
    or administrative privileges.
    """
    query = db.query(Booking).options(
        joinedload(Booking.service_item).joinedload(ServiceItem.category),
        joinedload(Booking.status_history),
        joinedload(Booking.assignments)
        .joinedload(ProviderAssignment.provider_profile)
        .joinedload(ProviderProfile.user),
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

    # Ownership / RBAC authorization check
    if current_user.role != "admin" and booking.customer_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Access forbidden: You are not authorized to view this booking.",
        )

    return booking


def cancel_booking(
    db: Session,
    identifier: str,
    current_user: User,
    reason: Optional[str] = None,
) -> Booking:
    """Cancels a pending or active booking if permitted by lifecycle rules."""
    booking = get_booking_by_ref_or_id(db, identifier, current_user)

    # Lifecycle state transition check
    if booking.status in ["completed", "cancelled", "rejected"]:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Cannot cancel a booking with status '{booking.status}'.",
        )

    previous_status = booking.status
    booking.status = "cancelled"

    # Expire or cancel any open provider assignments linked to this booking
    now = datetime.now(timezone.utc)
    for assignment in (booking.assignments or []):
        if assignment.status in ["offered", "accepted"]:
            assignment.status = "cancelled"
            assignment.responded_at = assignment.responded_at or now
            assignment.provider_notes = reason or "Booking cancelled by customer."

    # Append to status history
    history_entry = BookingStatusHistory(
        booking_id=booking.id,
        from_status=previous_status,
        to_status="cancelled",
        changed_by_user_id=current_user.id,
        notes=reason or "Customer initiated cancellation.",
    )
    db.add(history_entry)
    db.commit()
    db.refresh(booking)

    try:
        for assignment in (booking.assignments or []):
            if assignment.provider_profile and assignment.provider_profile.user_id:
                create_and_dispatch_notification(
                    db=db,
                    recipient_user_id=assignment.provider_profile.user_id,
                    event_type="booking.cancelled",
                    title="Booking Cancelled",
                    body=f"Booking {booking.booking_reference} was cancelled by the customer.",
                    booking_id=booking.id,
                    booking_reference=booking.booking_reference,
                    extra_data={"status": "cancelled"},
                )
    except Exception:
        pass

    return booking
