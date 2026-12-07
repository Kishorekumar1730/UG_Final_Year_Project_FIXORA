from typing import Optional, List
from datetime import datetime
from decimal import Decimal
from pydantic import BaseModel, ConfigDict, Field

from app.schemas.service import ServiceItemResponse
from app.schemas.booking import BookingStatusHistoryResponse


class ProviderAvailabilityUpdate(BaseModel):
    """Payload schema for toggling provider online/active status."""
    is_online: bool = Field(..., description="True if technician is available for dispatch, False if offline")


class ProviderServiceAreaUpdate(BaseModel):
    """Payload schema for updating service operating radius and center locality."""
    operating_city: Optional[str] = Field(default=None, max_length=100, description="City or primary municipal operational zone")
    service_radius_km: Optional[float] = Field(default=None, gt=0, le=100.0, description="Operating radius in kilometers")
    latitude: Optional[float] = Field(default=None, ge=-90.0, le=90.0, description="Current latitude of provider")
    longitude: Optional[float] = Field(default=None, ge=-180.0, le=180.0, description="Current longitude of provider")


class ProviderStatusUpdateRequest(BaseModel):
    """Payload schema for sequential technician status advancement."""
    status: str = Field(..., description="Target status: on_the_way, arrived, in_progress, completed")
    notes: Optional[str] = Field(default=None, max_length=500, description="Optional technician notes or milestone memo")
    current_latitude: Optional[float] = Field(default=None, ge=-90.0, le=90.0)
    current_longitude: Optional[float] = Field(default=None, ge=-180.0, le=180.0)


class ProviderJobDeclineRequest(BaseModel):
    """Payload schema for declining an offered or available booking request."""
    reason: Optional[str] = Field(default="Provider unavailable / trade mismatch", max_length=255)


class ProviderJobCompleteRequest(BaseModel):
    """Payload schema for finalizing and closing a service booking."""
    final_price: Optional[Decimal] = Field(default=None, description="Actual finalized billing price")
    completion_notes: Optional[str] = Field(default=None, max_length=500, description="Work completion summary or invoice remarks")


class ProviderAssignmentResponse(BaseModel):
    """Detailed provider job assignment record."""
    id: int
    booking_id: int
    provider_profile_id: int
    status: str
    dispatch_order: int
    offered_at: datetime
    responded_at: Optional[datetime] = None
    arrived_at: Optional[datetime] = None
    completed_at: Optional[datetime] = None
    provider_notes: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)


class ProviderJobItemResponse(BaseModel):
    """Normalized service request representation tailored for technician mobile UI."""
    id: int
    booking_reference: str
    customer_id: int
    customer_name: str
    customer_phone: str
    service_item_id: int
    service_name: str
    category_name: str
    category_slug: str
    status: str
    booking_type: str
    scheduled_time: Optional[datetime] = None
    pickup_address: str
    service_latitude: float
    service_longitude: float
    distance_km: float = 0.0
    problem_description: Optional[str] = None
    problem_photo_url: Optional[str] = None
    voice_note_url: Optional[str] = None
    estimated_price: Optional[Decimal] = None
    final_price: Optional[Decimal] = None
    created_at: datetime
    updated_at: Optional[datetime] = None
    assigned_provider_id: Optional[int] = None
    status_history: List[BookingStatusHistoryResponse] = []

    model_config = ConfigDict(from_attributes=True)


class ProviderDashboardResponse(BaseModel):
    """Executive operational dashboard metrics for technician home screen."""
    provider_profile_id: int
    business_name: Optional[str] = None
    is_online: bool
    operating_city: str
    service_radius_km: float
    today_jobs_count: int
    active_jobs_count: int
    pending_available_count: int
    completed_jobs_count: int
    today_earnings: Decimal
    average_rating: float
    active_booking: Optional[ProviderJobItemResponse] = None

    model_config = ConfigDict(from_attributes=True)


class ProviderCapabilityItemResponse(BaseModel):
    """Capability mapping returned to technician profile / skills screens."""
    id: int
    service_item_id: int
    service_slug: str
    service_name: str
    category_slug: Optional[str] = None
    category_name: Optional[str] = None
    experience_tier: str = "standard"
    is_certified: bool = False

    model_config = ConfigDict(from_attributes=True)


class ProviderCapabilityEntry(BaseModel):
    """Single capability assignment payload entry."""
    service_item_id: Optional[int] = None
    service_slug: Optional[str] = None
    experience_tier: str = Field(default="standard")
    is_certified: bool = False


class ProviderCapabilitiesUpdateRequest(BaseModel):
    """Bulk replace payload for provider service skills/capabilities."""
    service_item_ids: Optional[List[int]] = None
    service_slugs: Optional[List[str]] = None
    capabilities: Optional[List[ProviderCapabilityEntry]] = None
