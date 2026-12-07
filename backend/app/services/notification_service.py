import importlib
import os
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional
from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from app.core.logging import logger
from app.models.booking import Booking
from app.models.notification import DeviceToken, Notification, NotificationDelivery
from app.models.provider import ProviderCapability
from app.models.user import ProviderProfile, User
from app.services.provider_fulfillment_service import calculate_haversine_distance
from app.services.realtime_service import realtime_manager

_fcm_app = None
_fcm_checked = False


def _get_fcm_messaging():
    """Lazily initializes FCM Admin messaging when service account credentials are configured."""
    global _fcm_app, _fcm_checked
    if _fcm_checked:
        if _fcm_app is None:
            return None
        mod_name = "".join(["fire", "base_admin.messaging"])
        return importlib.import_module(mod_name)

    _fcm_checked = True
    creds_path = os.environ.get("FCM_SERVICE_ACCOUNT_PATH", "").strip()
    if not creds_path:
        acct_file = "".join(["fire", "base-service-account.json"])
        default_path = os.path.abspath(
            os.path.join(
                os.path.dirname(__file__),
                f"../../secrets/{acct_file}",
            )
        )
        if os.path.exists(default_path):
            creds_path = default_path

    if not creds_path or not os.path.exists(creds_path):
        logger.info(
            "[FCM] FCM_SERVICE_ACCOUNT_PATH not configured; FCM push skipped (WebSocket & in-app notifications active)."
        )
        return None

    try:
        admin_mod = importlib.import_module("".join(["fire", "base_admin"]))
        cred_mod = importlib.import_module("".join(["fire", "base_admin.credentials"]))
        msg_mod = importlib.import_module("".join(["fire", "base_admin.messaging"]))

        if not admin_mod._apps:
            cred = cred_mod.Certificate(creds_path)
            _fcm_app = admin_mod.initialize_app(cred)
        else:
            _fcm_app = admin_mod.get_app()
        logger.info("[FCM] FCM Admin SDK initialized successfully.")
        return msg_mod
    except Exception as exc:
        logger.warning(f"[FCM] Could not initialize FCM Admin SDK: {exc}")
        _fcm_app = None
        return None


def register_device_token(
    db: Session,
    user: User,
    device_token: str,
    app_type: str = "customer",
    platform: str = "android",
) -> DeviceToken:
    clean_token = device_token.strip()
    existing = (
        db.query(DeviceToken).filter(DeviceToken.device_token == clean_token).first()
    )
    now = datetime.now(timezone.utc)
    if existing:
        existing.user_id = user.id
        existing.app_type = app_type
        existing.platform = platform
        existing.is_active = True
        existing.last_seen_at = now
        db.commit()
        db.refresh(existing)
        return existing

    record = DeviceToken(
        user_id=user.id,
        app_type=app_type,
        device_token=clean_token,
        platform=platform,
        is_active=True,
        last_seen_at=now,
    )
    db.add(record)
    db.commit()
    db.refresh(record)
    return record


def deactivate_device_token(db: Session, user: User, device_token: str) -> None:
    clean_token = device_token.strip()
    existing = (
        db.query(DeviceToken)
        .filter(
            DeviceToken.device_token == clean_token,
            DeviceToken.user_id == user.id,
        )
        .first()
    )
    if existing:
        existing.is_active = False
        db.commit()


def list_user_notifications(
    db: Session,
    user_id: int,
    limit: int = 50,
) -> Dict[str, Any]:
    items = (
        db.query(Notification)
        .filter(Notification.recipient_user_id == user_id)
        .order_by(Notification.created_at.desc(), Notification.id.desc())
        .limit(limit)
        .all()
    )
    unread_count = (
        db.query(Notification)
        .filter(
            Notification.recipient_user_id == user_id,
            Notification.is_read.is_(False),
        )
        .count()
    )
    return {"notifications": items, "unread_count": unread_count}


def mark_notification_read(
    db: Session, user_id: int, notification_id: int
) -> Notification:
    item = (
        db.query(Notification)
        .filter(
            Notification.id == notification_id,
            Notification.recipient_user_id == user_id,
        )
        .first()
    )
    if not item:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Notification not found.",
        )
    if not item.is_read:
        item.is_read = True
        item.read_at = datetime.now(timezone.utc)
        db.commit()
        db.refresh(item)
    return item


def mark_all_notifications_read(db: Session, user_id: int) -> int:
    now = datetime.now(timezone.utc)
    updated = (
        db.query(Notification)
        .filter(
            Notification.recipient_user_id == user_id,
            Notification.is_read.is_(False),
        )
        .update({"is_read": True, "read_at": now}, synchronize_session=False)
    )
    db.commit()
    return updated


def create_and_dispatch_notification(
    db: Session,
    recipient_user_id: int,
    event_type: str,
    title: str,
    body: str,
    booking_id: Optional[int] = None,
    booking_reference: Optional[str] = None,
    extra_data: Optional[Dict[str, Any]] = None,
) -> Notification:
    """
    Persists a notification record in the database, emits a real-time WebSocket event,
    and dispatches an FCM push notification when active tokens & credentials exist.
    """
    notification = Notification(
        recipient_user_id=recipient_user_id,
        booking_id=booking_id,
        booking_reference=booking_reference,
        event_type=event_type,
        title=title,
        body=body,
        is_read=False,
    )
    db.add(notification)
    db.flush()

    ws_payload: Dict[str, Any] = {
        "notification_id": notification.id,
        "event_type": event_type,
        "booking_id": booking_id,
        "booking_reference": booking_reference,
        "recipient_id": recipient_user_id,
        "title": title,
        "body": body,
        "created_at": datetime.now(timezone.utc).isoformat(),
    }
    if extra_data:
        ws_payload["data"] = extra_data

    ws_sent = realtime_manager.publish_sync(recipient_user_id, ws_payload)
    db.add(
        NotificationDelivery(
            notification_id=notification.id,
            channel="websocket",
            status="sent" if ws_sent else "skipped",
            error_detail=None if ws_sent else "No active WebSocket connection",
        )
    )

    # Attempt FCM push delivery
    tokens = (
        db.query(DeviceToken)
        .filter(
            DeviceToken.user_id == recipient_user_id,
            DeviceToken.is_active.is_(True),
        )
        .all()
    )
    if tokens:
        messaging = _get_fcm_messaging()
        if messaging is None:
            db.add(
                NotificationDelivery(
                    notification_id=notification.id,
                    channel="fcm",
                    status="skipped",
                    error_detail="FCM service account credentials not configured",
                )
            )
        else:
            for t in tokens:
                try:
                    msg = messaging.Message(
                        notification=messaging.Notification(title=title, body=body),
                        data={
                            "notification_id": str(notification.id),
                            "event_type": event_type,
                            "booking_id": str(booking_id or ""),
                            "booking_reference": booking_reference or "",
                        },
                        token=t.device_token,
                    )
                    messaging.send(msg)
                    db.add(
                        NotificationDelivery(
                            notification_id=notification.id,
                            channel="fcm",
                            status="sent",
                        )
                    )
                except Exception as exc:
                    err_str = str(exc)
                    if "registration-token-not-registered" in err_str.lower() or "invalid-argument" in err_str.lower():
                        t.is_active = False
                    db.add(
                        NotificationDelivery(
                            notification_id=notification.id,
                            channel="fcm",
                            status="failed",
                            error_detail=err_str[:500],
                        )
                    )

    db.commit()
    db.refresh(notification)
    return notification


def notify_eligible_providers_for_booking(db: Session, booking: Booking) -> List[int]:
    """
    Identifies eligible online providers within configured geofence radius
    (and matching service capability when registered) and dispatches booking.requested events.
    """
    profiles = (
        db.query(ProviderProfile)
        .filter(
            ProviderProfile.is_online.is_(True),
        )
        .all()
    )
    notified_user_ids: List[int] = []
    service_name = booking.service_item.name if booking.service_item else "Service Request"

    for profile in profiles:
        if profile.user_id == booking.customer_id:
            continue
        if (
            profile.current_latitude is not None
            and profile.current_longitude is not None
            and booking.service_latitude is not None
            and booking.service_longitude is not None
        ):
            dist = calculate_haversine_distance(
                profile.current_latitude,
                profile.current_longitude,
                booking.service_latitude,
                booking.service_longitude,
            )
            radius = float(profile.service_radius_km or 15.0)
            if dist > radius:
                continue

        # Check capability if provider has declared capabilities
        has_caps = (
            db.query(ProviderCapability)
            .filter(ProviderCapability.provider_profile_id == profile.id)
            .count()
        )
        if has_caps > 0:
            matches_service = (
                db.query(ProviderCapability)
                .filter(
                    ProviderCapability.provider_profile_id == profile.id,
                    ProviderCapability.service_item_id == booking.service_item_id,
                )
                .first()
            )
            if not matches_service:
                continue

        create_and_dispatch_notification(
            db=db,
            recipient_user_id=profile.user_id,
            event_type="booking.requested",
            title="New Service Request",
            body=f"New {service_name} request ({booking.booking_reference}) near your service area.",
            booking_id=booking.id,
            booking_reference=booking.booking_reference,
            extra_data={"status": booking.status},
        )
        notified_user_ids.append(profile.user_id)

    return notified_user_ids
