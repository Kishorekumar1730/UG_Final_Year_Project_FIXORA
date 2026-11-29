from typing import Optional, List, Any
from datetime import datetime
from decimal import Decimal
from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.schemas.service import ServiceItemResponse


class BookingCreateRequest(BaseModel):
    """Payload schema for customer booking initiation."""
    service_item_id: Optional[int] = Field(default=None, description="Primary ID of the requested service item")
    service_slug: Optional[str] = Field(default=None, description="Slug identifier of the requested service item")
    booking_type: Optional[str] = Field(default="instant", description="Type: instant or scheduled")
    scheduled_time: Optional[datetime] = Field(default=None, description="Target appointment timestamp for scheduled bookings")
    pickup_address: str = Field(..., min_length=3, description="Location where service is required")
    service_latitude: float = Field(..., ge=-90.0, le=90.0, description="GPS latitude of service delivery location")
    service_longitude: float = Field(..., ge=-180.0, le=180.0, description="GPS longitude of service delivery location")
    problem_description: Optional[str] = Field(default=None, description="Customer text describing the fault/problem")
    voice_note_url: Optional[str] = Field(default=None, max_length=500, description="Storage URI of recorded voice note")
    problem_photo_url: Optional[str] = Field(default=None, max_length=500, description="Storage URI of uploaded fault photograph")
    estimated_price: Optional[Decimal] = Field(default=None, description="Estimated price calculated on client")

    @model_validator(mode="before")
    @classmethod
    def alias_coordinates(cls, data: Any) -> Any:
        if isinstance(data, dict):
            if "service_latitude" not in data and "latitude" in data:
                data["service_latitude"] = data["latitude"]
            if "service_longitude" not in data and "longitude" in data:
                data["service_longitude"] = data["longitude"]
            if "service_item_id" not in data and "service_id" in data:
                data["service_item_id"] = data["service_id"]
        return data


class BookingStatusHistoryResponse(BaseModel):
    """Schema for individual audit trail status transitions."""
    id: int
    booking_id: int
    from_status: Optional[str] = None
    to_status: str
    changed_by_user_id: Optional[int] = None
    notes: Optional[str] = None
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class BookingResponse(BaseModel):
    """Complete booking representation returned to client."""
    id: int
    booking_reference: str
    customer_id: int
    service_item_id: int
    status: str
    booking_type: str
    scheduled_time: Optional[datetime] = None
    pickup_address: str
    service_latitude: float
    service_longitude: float
    problem_description: Optional[str] = None
    voice_note_url: Optional[str] = None
    problem_photo_url: Optional[str] = None
    estimated_price: Optional[Decimal] = None
    final_price: Optional[Decimal] = None
    created_at: datetime
    updated_at: Optional[datetime] = None
    service_item: Optional[ServiceItemResponse] = None
    customer_name: Optional[str] = None
    customer_phone: Optional[str] = None
    status_history: List[BookingStatusHistoryResponse] = []

    model_config = ConfigDict(from_attributes=True)


class BookingCancelRequest(BaseModel):
    """Payload schema for customer-initiated booking cancellation."""
    reason: Optional[str] = Field(default="Cancelled by customer", max_length=255)
