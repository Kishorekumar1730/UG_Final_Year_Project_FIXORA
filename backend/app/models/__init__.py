"""
FIXORA Relational Database Models Aggregator.
Registers all Phase-I domain entities with SQLAlchemy DeclarativeBase for Alembic migrations.
"""
from app.models.base import Base, TimestampMixin
from app.models.user import User, CustomerProfile, ProviderProfile
from app.models.service import ServiceCategory, ServiceItem
from app.models.booking import Booking, BookingStatusHistory
from app.models.provider import ProviderCapability, ProviderAssignment
from app.models.matching import MatchingRequest, MatchingResult
from app.models.notification import DeviceToken, Notification, NotificationDelivery

__all__ = [
    "Base",
    "TimestampMixin",
    "User",
    "CustomerProfile",
    "ProviderProfile",
    "ServiceCategory",
    "ServiceItem",
    "Booking",
    "BookingStatusHistory",
    "ProviderCapability",
    "ProviderAssignment",
    "MatchingRequest",
    "MatchingResult",
    "DeviceToken",
    "Notification",
    "NotificationDelivery",
]
