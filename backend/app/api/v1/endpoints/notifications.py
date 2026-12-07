from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User
from app.schemas.common import StandardResponse
from app.schemas.notification import (
    DeviceTokenDeactivateRequest,
    DeviceTokenRegisterRequest,
    DeviceTokenResponse,
    NotificationListResponse,
    NotificationResponse,
)
from app.services.notification_service import (
    deactivate_device_token,
    list_user_notifications,
    mark_all_notifications_read,
    mark_notification_read,
    register_device_token,
)

router = APIRouter(prefix="/notifications")


@router.post(
    "/devices",
    response_model=StandardResponse[DeviceTokenResponse],
    summary="Register FCM device token for authenticated user",
)
def register_device(
    payload: DeviceTokenRegisterRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    record = register_device_token(
        db=db,
        user=current_user,
        device_token=payload.device_token,
        app_type=payload.app_type,
        platform=payload.platform,
    )
    return StandardResponse(
        success=True,
        message="Device token registered successfully.",
        data=DeviceTokenResponse.model_validate(record),
    )


@router.delete(
    "/devices",
    response_model=StandardResponse[dict],
    summary="Deactivate FCM device token on logout",
)
def unregister_device(
    payload: DeviceTokenDeactivateRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    deactivate_device_token(db=db, user=current_user, device_token=payload.device_token)
    return StandardResponse(
        success=True,
        message="Device token deactivated.",
        data={"deactivated": True},
    )


@router.get(
    "",
    response_model=StandardResponse[NotificationListResponse],
    summary="List persistent notifications for authenticated user",
)
def get_notifications(
    limit: int = Query(default=50, ge=1, le=100),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    result = list_user_notifications(db=db, user_id=current_user.id, limit=limit)
    return StandardResponse(
        success=True,
        message="Notifications retrieved successfully.",
        data=NotificationListResponse(
            notifications=[
                NotificationResponse.model_validate(n) for n in result["notifications"]
            ],
            unread_count=result["unread_count"],
        ),
    )


@router.put(
    "/{notification_id}/read",
    response_model=StandardResponse[NotificationResponse],
    summary="Mark a notification as read",
)
def read_notification(
    notification_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    item = mark_notification_read(
        db=db, user_id=current_user.id, notification_id=notification_id
    )
    return StandardResponse(
        success=True,
        message="Notification marked as read.",
        data=NotificationResponse.model_validate(item),
    )


@router.put(
    "/read-all",
    response_model=StandardResponse[dict],
    summary="Mark all notifications as read",
)
def read_all_notifications(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    count = mark_all_notifications_read(db=db, user_id=current_user.id)
    return StandardResponse(
        success=True,
        message=f"Marked {count} notifications as read.",
        data={"updated_count": count},
    )
