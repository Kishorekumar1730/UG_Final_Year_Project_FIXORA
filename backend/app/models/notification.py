from datetime import datetime, timezone
from sqlalchemy import (
    Boolean,
    Column,
    DateTime,
    ForeignKey,
    Integer,
    String,
    Text,
)
from sqlalchemy.orm import relationship
from app.models.base import Base, TimestampMixin


class DeviceToken(Base, TimestampMixin):
    """Registered FCM device tokens linked to authenticated Customer or Expert users."""

    __tablename__ = "device_tokens"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    app_type = Column(String(32), nullable=False, default="customer")  # customer | expert
    device_token = Column(String(512), unique=True, nullable=False, index=True)
    platform = Column(String(32), nullable=False, default="android")
    is_active = Column(Boolean, default=True, nullable=False, index=True)
    last_seen_at = Column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        nullable=False,
    )


class Notification(Base, TimestampMixin):
    """Persistent in-app and push notification records synchronized across FIXORA."""

    __tablename__ = "notifications"

    id = Column(Integer, primary_key=True, index=True)
    recipient_user_id = Column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    booking_id = Column(
        Integer, ForeignKey("bookings.id", ondelete="SET NULL"), nullable=True, index=True
    )
    booking_reference = Column(String(64), nullable=True, index=True)
    event_type = Column(String(64), nullable=False, index=True)
    title = Column(String(200), nullable=False)
    body = Column(Text, nullable=False)
    is_read = Column(Boolean, default=False, nullable=False, index=True)
    read_at = Column(DateTime(timezone=True), nullable=True)

    deliveries = relationship(
        "NotificationDelivery",
        back_populates="notification",
        cascade="all, delete-orphan",
    )


class NotificationDelivery(Base, TimestampMixin):
    """Delivery audit trail for WebSocket and FCM notification channels."""

    __tablename__ = "notification_deliveries"

    id = Column(Integer, primary_key=True, index=True)
    notification_id = Column(
        Integer,
        ForeignKey("notifications.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    channel = Column(String(32), nullable=False)  # websocket | fcm
    status = Column(String(32), nullable=False, default="pending")  # pending | sent | failed | skipped
    attempt_count = Column(Integer, default=1, nullable=False)
    error_detail = Column(Text, nullable=True)
    last_attempted_at = Column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        nullable=False,
    )

    notification = relationship("Notification", back_populates="deliveries")
