from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, ConfigDict, Field


class DeviceTokenRegisterRequest(BaseModel):
    device_token: str = Field(..., min_length=10, max_length=512)
    app_type: str = Field(default="customer", pattern="^(customer|expert)$")
    platform: str = Field(default="android", max_length=32)


class DeviceTokenDeactivateRequest(BaseModel):
    device_token: str = Field(..., min_length=10, max_length=512)


class DeviceTokenResponse(BaseModel):
    id: int
    user_id: int
    app_type: str
    platform: str
    is_active: bool

    model_config = ConfigDict(from_attributes=True)


class NotificationResponse(BaseModel):
    id: int
    recipient_user_id: int
    booking_id: Optional[int] = None
    booking_reference: Optional[str] = None
    event_type: str
    title: str
    body: str
    is_read: bool
    read_at: Optional[datetime] = None
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class NotificationListResponse(BaseModel):
    notifications: List[NotificationResponse]
    unread_count: int
