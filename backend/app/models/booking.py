from typing import Optional, List, TYPE_CHECKING
from decimal import Decimal
from datetime import datetime
from sqlalchemy import (
    Integer,
    String,
    Text,
    Float,
    Numeric,
    DateTime,
    ForeignKey,
    func,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.models.base import Base, TimestampMixin

if TYPE_CHECKING:
    from app.models.user import User
    from app.models.service import ServiceItem
    from app.models.provider import ProviderAssignment
    from app.models.matching import MatchingRequest


class Booking(Base, TimestampMixin):
    """
    Booking Entity Model for Module 2 (Service Discovery & Booking).
    Tracks customer service requests, pickup coordinates, multimedia problem triage,
    and end-to-end lifecycle status progression.
    """
    __tablename__ = "bookings"

    id: Mapped[int] = mapped_column(
        Integer, primary_key=True, index=True, autoincrement=True
    )
    booking_reference: Mapped[str] = mapped_column(
        String(32), unique=True, index=True, nullable=False
    )
    customer_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("users.id", ondelete="RESTRICT"), index=True, nullable=False
    )
    service_item_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("service_items.id", ondelete="RESTRICT"), index=True, nullable=False
    )
    status: Mapped[str] = mapped_column(
        String(32), default="requested", index=True, nullable=False
    )  # requested, matching, assigned, accepted, in_progress, completed, cancelled, rejected
    booking_type: Mapped[str] = mapped_column(
        String(16), default="instant", nullable=False
    )  # instant, scheduled
    scheduled_time: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True), nullable=True
    )

    # Location Telemetry for AI/ML Matching & Provider Navigation
    pickup_address: Mapped[str] = mapped_column(Text, nullable=False)
    service_latitude: Mapped[float] = mapped_column(Float, nullable=False)
    service_longitude: Mapped[float] = mapped_column(Float, nullable=False)

    # Multimodal Problem Triage (Preserves teammate's voice notes & camera photo uploads)
    problem_description: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    voice_note_url: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    problem_photo_url: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)

    # Pricing
    estimated_price: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 2), nullable=True)
    final_price: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 2), nullable=True)

    # Relationships
    customer: Mapped["User"] = relationship(
        "User", back_populates="bookings", foreign_keys=[customer_id]
    )
    service_item: Mapped["ServiceItem"] = relationship(
        "ServiceItem", back_populates="bookings"
    )
    status_history: Mapped[List["BookingStatusHistory"]] = relationship(
        "BookingStatusHistory",
        back_populates="booking",
        cascade="all, delete-orphan",
        order_by="BookingStatusHistory.created_at",
    )
    assignments: Mapped[List["ProviderAssignment"]] = relationship(
        "ProviderAssignment", back_populates="booking", cascade="all, delete-orphan"
    )
    matching_requests: Mapped[List["MatchingRequest"]] = relationship(
        "MatchingRequest", back_populates="booking", cascade="all, delete-orphan"
    )

    @property
    def customer_name(self) -> Optional[str]:
        """Convenience accessor for customer full name in serialization."""
        return self.customer.full_name if self.customer else None

    @property
    def customer_phone(self) -> Optional[str]:
        """Convenience accessor for customer phone number in serialization."""
        return self.customer.phone_number if self.customer else None

    @property
    def service_name(self) -> Optional[str]:
        """Convenience accessor for service item name in serialization."""
        return self.service_item.name if self.service_item else None

    @property
    def category_name(self) -> Optional[str]:
        """Convenience accessor for service category name in serialization."""
        return self.service_item.category.name if (self.service_item and self.service_item.category) else None

    def __repr__(self) -> str:
        return f"<Booking ref='{self.booking_reference}' status='{self.status}' price={self.final_price}>"


class BookingStatusHistory(Base):
    """
    Booking Lifecycle Audit Ledger.
    Records every atomic status transition, timestamp, and actor for review traceability.
    """
    __tablename__ = "booking_status_history"

    id: Mapped[int] = mapped_column(
        Integer, primary_key=True, index=True, autoincrement=True
    )
    booking_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("bookings.id", ondelete="CASCADE"), index=True, nullable=False
    )
    from_status: Mapped[Optional[str]] = mapped_column(String(32), nullable=True)
    to_status: Mapped[str] = mapped_column(String(32), nullable=False)
    changed_by_user_id: Mapped[Optional[int]] = mapped_column(
        Integer, ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    notes: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    # Relationships
    booking: Mapped["Booking"] = relationship(
        "Booking", back_populates="status_history"
    )
    changed_by: Mapped[Optional["User"]] = relationship("User")

    def __repr__(self) -> str:
        return f"<BookingStatusHistory booking_id={self.booking_id} transition='{self.from_status}->{self.to_status}'>"
