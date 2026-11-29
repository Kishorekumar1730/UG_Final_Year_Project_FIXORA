from typing import Optional
from pydantic import BaseModel, ConfigDict, EmailStr, Field


class CustomerProfileResponse(BaseModel):
    """Customer profile data model."""
    id: int
    user_id: int
    preferred_language: str
    default_address: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    emergency_contact: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)


class CustomerProfileUpdateRequest(BaseModel):
    """Payload schema for customer profile modifications."""
    full_name: Optional[str] = Field(default=None, min_length=2, max_length=255)
    phone_number: Optional[str] = Field(default=None, min_length=7, max_length=20)
    preferred_language: Optional[str] = Field(default=None, max_length=10)
    default_address: Optional[str] = None
    latitude: Optional[float] = Field(default=None, ge=-90.0, le=90.0)
    longitude: Optional[float] = Field(default=None, ge=-180.0, le=180.0)
    emergency_contact: Optional[str] = Field(default=None, max_length=32)


class ProviderProfileResponse(BaseModel):
    """Service provider professional profile model."""
    id: int
    user_id: int
    business_name: Optional[str] = None
    trade_license_number: Optional[str] = None
    id_proof_type: Optional[str] = None
    id_proof_url: Optional[str] = None
    experience_years: float
    operating_city: str
    service_radius_km: float
    current_latitude: Optional[float] = None
    current_longitude: Optional[float] = None
    is_online: bool
    verification_status: str
    average_rating: float
    completed_jobs_count: int

    model_config = ConfigDict(from_attributes=True)


class ProviderProfileUpdateRequest(BaseModel):
    """Payload schema for provider operational/profile updates."""
    full_name: Optional[str] = Field(default=None, min_length=2, max_length=255)
    phone_number: Optional[str] = Field(default=None, min_length=7, max_length=20)
    business_name: Optional[str] = Field(default=None, max_length=255)
    trade_license_number: Optional[str] = Field(default=None, max_length=100)
    experience_years: Optional[float] = Field(default=None, ge=0.0, le=70.0)
    operating_city: Optional[str] = Field(default=None, max_length=100)
    service_radius_km: Optional[float] = Field(default=None, ge=1.0, le=200.0)
    current_latitude: Optional[float] = Field(default=None, ge=-90.0, le=90.0)
    current_longitude: Optional[float] = Field(default=None, ge=-180.0, le=180.0)
    is_online: Optional[bool] = None


class UserResponse(BaseModel):
    """Complete user profile representation including linked sub-profile."""
    id: int
    email: EmailStr
    phone_number: str
    full_name: str
    role: str
    is_active: bool
    is_verified: bool
    customer_profile: Optional[CustomerProfileResponse] = None
    provider_profile: Optional[ProviderProfileResponse] = None

    model_config = ConfigDict(from_attributes=True)
