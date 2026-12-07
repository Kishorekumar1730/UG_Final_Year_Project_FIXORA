from typing import Optional, List, Any
from datetime import datetime
from decimal import Decimal
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from app.schemas.service import ServiceItemResponse


class BookingCreateRequest(BaseModel):
    """Payload schema for customer booking initiation."""
    service_item_id: Optional[int] = Field(
        default=None, description="Primary ID of the requested service item"
    )
    service_slug: Optional[str] = Field(
        default=None, description="Slug identifier of the requested service item"
    )
    booking_type: Optional[str] = Field(
        default="instant", description="Type: instant or scheduled"
    )
    scheduled_time: Optional[datetime] = Field(
        default=None,
        description="Target appointment timestamp for scheduled bookings",
    )
    pickup_address: str = Field(
        ..., min_length=3, description="Location where service is required"
    )
    service_latitude: float = Field(
        ...,
        ge=-90.0,
        le=90.0,
        description="GPS latitude of service delivery location",
    )
    service_longitude: float = Field(
        ...,
        ge=-180.0,
        le=180.0,
        description="GPS longitude of service delivery location",
    )
    problem_description: Optional[str] = Field(
        default=None, description="Customer text describing the fault/problem"
    )
    voice_note_url: Optional[str] = Field(
        default=None,
        max_length=500,
        description="Storage URI of recorded voice note",
    )
    problem_photo_url: Optional[str] = Field(
        default=None,
        max_length=500,
        description="Storage URI of uploaded fault photograph",
    )
    estimated_price: Optional[Decimal] = Field(
        default=None, description="Estimated price calculated on client"
    )

    @model_validator(mode="before")
    @classmethod
    def alias_coordinates(cls, data: Any) -> Any:
        if isinstance(data, dict):
            d = dict(data)
            if (d.get("service_latitude") is None) and ("latitude" in d):
                d["service_latitude"] = d["latitude"]
            if (d.get("service_longitude") is None) and ("longitude" in d):
                d["service_longitude"] = d["longitude"]
            if (d.get("service_item_id") is None) and ("service_id" in d):
                d["service_item_id"] = d["service_id"]
            if (d.get("pickup_address") is None) and ("address" in d):
                d["pickup_address"] = d["address"]
            return d
        return data

    @field_validator("pickup_address")
    @classmethod
    def validate_pickup_address(cls, v: str) -> str:
        cleaned = v.strip()
        if len(cleaned) < 3:
            raise ValueError("Pickup address must contain at least 3 non-whitespace characters.")
        return cleaned

    @field_validator("booking_type")
    @classmethod
    def validate_booking_type(cls, v: Optional[str]) -> str:
        normalized = (v or "instant").strip().lower()
        if normalized not in ("instant", "scheduled"):
            raise ValueError("booking_type must be either 'instant' or 'scheduled'.")
        return normalized

    @model_validator(mode="after")
    def validate_service_identifier(self) -> "BookingCreateRequest":
        has_id = self.service_item_id is not None and self.service_item_id > 0
        has_slug = self.service_slug is not None and len(self.service_slug.strip()) > 0
        if not has_id and not has_slug:
            raise ValueError("Either a valid service_item_id or service_slug must be provided.")
        return self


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
    service_name: Optional[str] = None
    category_name: Optional[str] = None
    customer_name: Optional[str] = None
    customer_phone: Optional[str] = None
    assigned_provider_id: Optional[int] = None
    assigned_provider_name: Optional[str] = None
    assigned_provider_phone: Optional[str] = None
    assigned_provider_rating: Optional[float] = None
    status_history: List[BookingStatusHistoryResponse] = []

    model_config = ConfigDict(from_attributes=True)

    @model_validator(mode="before")
    @classmethod
    def populate_customer_info(cls, data: Any) -> Any:
        if isinstance(data, dict):
            d = dict(data)
            customer = d.get("customer")
            if customer:
                if isinstance(customer, dict):
                    if not d.get("customer_name"):
                        d["customer_name"] = customer.get("full_name")
                    if not d.get("customer_phone"):
                        d["customer_phone"] = customer.get("phone_number")
                elif hasattr(customer, "full_name"):
                    if not d.get("customer_name"):
                        d["customer_name"] = getattr(customer, "full_name", None)
                    if not d.get("customer_phone"):
                        d["customer_phone"] = getattr(customer, "phone_number", None)
            service_item = d.get("service_item")
            if service_item:
                if isinstance(service_item, dict):
                    if not d.get("service_name"):
                        d["service_name"] = service_item.get("name")
                    if not d.get("category_name"):
                        category = service_item.get("category")
                        if isinstance(category, dict):
                            d["category_name"] = category.get("name")
                elif hasattr(service_item, "name"):
                    if not d.get("service_name"):
                        d["service_name"] = getattr(service_item, "name", None)
                    cat_obj = getattr(service_item, "category", None)
                    if not d.get("category_name") and cat_obj is not None:
                        d["category_name"] = getattr(cat_obj, "name", None)
            return d
        return data


class BookingCancelRequest(BaseModel):
    """Payload schema for customer-initiated booking cancellation."""
    reason: Optional[str] = Field(
        default="Cancelled by customer", max_length=255
    )

    @model_validator(mode="before")
    @classmethod
    def alias_cancellation_reason(cls, data: Any) -> Any:
        if isinstance(data, dict):
            d = dict(data)
            if (d.get("reason") is None) and ("cancellation_reason" in d):
                d["reason"] = d["cancellation_reason"]
            return d
        return data
