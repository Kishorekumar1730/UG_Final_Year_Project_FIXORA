from typing import Optional, List, TYPE_CHECKING
from sqlalchemy import Boolean, Integer, String, Float, Text, ForeignKey
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.models.base import Base, TimestampMixin

if TYPE_CHECKING:
    from app.models.booking import Booking
    from app.models.provider import ProviderCapability, ProviderAssignment
    from app.models.matching import MatchingResult


class User(Base, TimestampMixin):
    """
    Unified User Identity Model for Module 1 (User & Access Management).
    Serves as the single identity anchor for Customers, Service Providers, and Administrators.
    """
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True, autoincrement=True)
    email: Mapped[str] = mapped_column(String(255), unique=True, index=True, nullable=False)
    phone_number: Mapped[str] = mapped_column(String(32), unique=True, index=True, nullable=False)
    hashed_password: Mapped[str] = mapped_column(String(255), nullable=False)
    full_name: Mapped[str] = mapped_column(String(255), nullable=False)
    role: Mapped[str] = mapped_column(String(32), default="customer", index=True, nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    is_verified: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    # 1:1 Relationships to domain profiles
    customer_profile: Mapped[Optional["CustomerProfile"]] = relationship(
        "CustomerProfile", back_populates="user", uselist=False, cascade="all, delete-orphan"
    )
    provider_profile: Mapped[Optional["ProviderProfile"]] = relationship(
        "ProviderProfile", back_populates="user", uselist=False, cascade="all, delete-orphan"
    )
    
    # 1:N Relationship to bookings placed by this user as a customer
    bookings: Mapped[List["Booking"]] = relationship(
        "Booking", back_populates="customer", foreign_keys="Booking.customer_id"
    )

    def __repr__(self) -> str:
        return f"<User id={self.id} email='{self.email}' role='{self.role}'>"


class CustomerProfile(Base, TimestampMixin):
    """
    Customer Profile Entity Model.
    Stores customer-specific preferences, saved location, and localized settings.
    """
    __tablename__ = "customer_profiles"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False, index=True
    )
    preferred_language: Mapped[str] = mapped_column(String(10), default="en", nullable=False)
    default_address: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    latitude: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    longitude: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    emergency_contact: Mapped[Optional[str]] = mapped_column(String(32), nullable=True)

    # Relationship back to User
    user: Mapped["User"] = relationship("User", back_populates="customer_profile")

    def __repr__(self) -> str:
        return f"<CustomerProfile id={self.id} user_id={self.user_id}>"


class ProviderProfile(Base, TimestampMixin):
    """
    Service Provider Profile Entity Model for Modules 1 & 3.
    Stores technician onboarding data, trade credentials, real-time availability, and service coordinates.
    """
    __tablename__ = "provider_profiles"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False, index=True
    )
    business_name: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)
    trade_license_number: Mapped[Optional[str]] = mapped_column(String(100), nullable=True)
    id_proof_type: Mapped[Optional[str]] = mapped_column(String(50), nullable=True)  # aadhaar, driving_license, pan
    id_proof_url: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    experience_years: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    operating_city: Mapped[str] = mapped_column(String(100), default="Chennai", index=True, nullable=False)
    service_radius_km: Mapped[float] = mapped_column(Float, default=15.0, nullable=False)
    current_latitude: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    current_longitude: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    is_online: Mapped[bool] = mapped_column(Boolean, default=False, index=True, nullable=False)
    verification_status: Mapped[str] = mapped_column(String(32), default="pending", index=True, nullable=False)
    average_rating: Mapped[float] = mapped_column(Float, default=5.0, nullable=False)
    completed_jobs_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)

    # Relationships
    user: Mapped["User"] = relationship("User", back_populates="provider_profile")
    capabilities: Mapped[List["ProviderCapability"]] = relationship(
        "ProviderCapability", back_populates="provider_profile", cascade="all, delete-orphan"
    )
    assignments: Mapped[List["ProviderAssignment"]] = relationship(
        "ProviderAssignment", back_populates="provider_profile"
    )
    matching_results: Mapped[List["MatchingResult"]] = relationship(
        "MatchingResult", back_populates="provider_profile"
    )

    def __repr__(self) -> str:
        return f"<ProviderProfile id={self.id} user_id={self.user_id} online={self.is_online}>"
