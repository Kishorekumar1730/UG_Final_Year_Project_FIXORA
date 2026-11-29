from typing import Optional, TYPE_CHECKING
from decimal import Decimal
from datetime import datetime
from sqlalchemy import Boolean, Integer, String, Text, Numeric, DateTime, ForeignKey, UniqueConstraint, func
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.models.base import Base, TimestampMixin

if TYPE_CHECKING:
    from app.models.user import ProviderProfile
    from app.models.service import ServiceItem
    from app.models.booking import Booking


class ProviderCapability(Base, TimestampMixin):
    """
    Provider Capability Mapping Entity Model for Module 3 (Provider Operations).
    Associates technicians with specific service offerings, experience tiers, and certifications.
    """
    __tablename__ = "provider_capabilities"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True, autoincrement=True)
    provider_profile_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("provider_profiles.id", ondelete="CASCADE"), index=True, nullable=False
    )
    service_item_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("service_items.id", ondelete="CASCADE"), index=True, nullable=False
    )
    experience_tier: Mapped[str] = mapped_column(
        String(32), default="standard", nullable=False
    )  # apprentice, standard, master
    custom_hourly_rate: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 2), nullable=True)
    is_certified: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    # Relationships
    provider_profile: Mapped["ProviderProfile"] = relationship("ProviderProfile", back_populates="capabilities")
    service_item: Mapped["ServiceItem"] = relationship("ServiceItem", back_populates="provider_capabilities")

    __table_args__ = (
        UniqueConstraint("provider_profile_id", "service_item_id", name="uq_provider_service_capability"),
    )

    def __repr__(self) -> str:
        return f"<ProviderCapability provider={self.provider_profile_id} service={self.service_item_id} tier='{self.experience_tier}'>"


class ProviderAssignment(Base, TimestampMixin):
    """
    Provider Job Assignment Entity Model for Module 3 (Fulfilment).
    Manages atomic job dispatch, technician acceptance/rejection, on-site arrival, and completion timestamps.
    """
    __tablename__ = "provider_assignments"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True, autoincrement=True)
    booking_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("bookings.id", ondelete="CASCADE"), index=True, nullable=False
    )
    provider_profile_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("provider_profiles.id", ondelete="RESTRICT"), index=True, nullable=False
    )
    status: Mapped[str] = mapped_column(
        String(32), default="offered", index=True, nullable=False
    )  # offered, accepted, rejected, expired, completed
    dispatch_order: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    
    # Operational Telemetry Milestones
    offered_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )
    responded_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    arrived_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    completed_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    provider_notes: Mapped[Optional[str]] = mapped_column(Text, nullable=True)

    # Relationships
    booking: Mapped["Booking"] = relationship("Booking", back_populates="assignments")
    provider_profile: Mapped["ProviderProfile"] = relationship("ProviderProfile", back_populates="assignments")

    def __repr__(self) -> str:
        return f"<ProviderAssignment id={self.id} booking={self.booking_id} provider={self.provider_profile_id} status='{self.status}'>"
