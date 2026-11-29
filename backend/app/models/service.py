from typing import Optional, List, TYPE_CHECKING
from decimal import Decimal
from sqlalchemy import Boolean, Integer, String, Text, Numeric, ForeignKey
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.models.base import Base, TimestampMixin

if TYPE_CHECKING:
    from app.models.booking import Booking
    from app.models.provider import ProviderCapability
    from app.models.matching import MatchingRequest


class ServiceCategory(Base, TimestampMixin):
    """
    Service Category Entity Model for Module 2 (Service Discovery & Booking).
    Organizes services into primary domains (e.g. Vehicle Breakdown, Electrician, Plumber, Appliances).
    """
    __tablename__ = "service_categories"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True, autoincrement=True)
    slug: Mapped[str] = mapped_column(String(64), unique=True, index=True, nullable=False)
    name: Mapped[str] = mapped_column(String(128), nullable=False)
    description: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    icon_url: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)
    display_order: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, index=True, nullable=False)

    # 1:N Relationship to service items within this category
    items: Mapped[List["ServiceItem"]] = relationship(
        "ServiceItem", back_populates="category", cascade="all, delete-orphan"
    )

    def __repr__(self) -> str:
        return f"<ServiceCategory id={self.id} slug='{self.slug}' name='{self.name}'>"


class ServiceItem(Base, TimestampMixin):
    """
    Service Item Entity Model for Module 2 Catalogue.
    Individual actionable services (e.g. Car Battery Jumpstart, Flat Tyre Replacement, AC Repair).
    """
    __tablename__ = "service_items"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True, autoincrement=True)
    category_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("service_categories.id", ondelete="RESTRICT"), index=True, nullable=False
    )
    slug: Mapped[str] = mapped_column(String(64), unique=True, index=True, nullable=False)
    name: Mapped[str] = mapped_column(String(128), nullable=False)
    description: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    base_price: Mapped[Decimal] = mapped_column(Numeric(10, 2), default=Decimal("199.00"), nullable=False)
    estimated_duration_minutes: Mapped[int] = mapped_column(Integer, default=60, nullable=False)
    is_emergency_supported: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, index=True, nullable=False)

    # Relationships
    category: Mapped["ServiceCategory"] = relationship("ServiceCategory", back_populates="items")
    bookings: Mapped[List["Booking"]] = relationship("Booking", back_populates="service_item")
    provider_capabilities: Mapped[List["ProviderCapability"]] = relationship(
        "ProviderCapability", back_populates="service_item"
    )
    matching_requests: Mapped[List["MatchingRequest"]] = relationship(
        "MatchingRequest", back_populates="requested_service"
    )

    def __repr__(self) -> str:
        return f"<ServiceItem id={self.id} slug='{self.slug}' price={self.base_price}>"
