from typing import Optional
from pydantic import BaseModel, EmailStr, Field


class CustomerRegisterRequest(BaseModel):
    """Payload schema for customer onboarding."""
    email: EmailStr = Field(..., description="Unique customer email address")
    phone_number: str = Field(..., min_length=7, max_length=20, description="Unique phone number with optional country code")
    password: str = Field(..., min_length=6, description="Plaintext password to be salted and hashed via Bcrypt")
    full_name: str = Field(..., min_length=2, max_length=255, description="Customer full legal or display name")
    preferred_language: Optional[str] = Field(default="en", max_length=10, description="Preferred UI language code (en, ta, etc.)")
    default_address: Optional[str] = Field(default=None, description="Primary service delivery address")
    latitude: Optional[float] = Field(default=None, ge=-90.0, le=90.0, description="GPS latitude coordinate")
    longitude: Optional[float] = Field(default=None, ge=-180.0, le=180.0, description="GPS longitude coordinate")
    emergency_contact: Optional[str] = Field(default=None, max_length=32, description="Optional secondary phone number")


class ProviderRegisterRequest(BaseModel):
    """Payload schema for service provider onboarding."""
    email: EmailStr = Field(..., description="Unique technician/business email address")
    phone_number: str = Field(..., min_length=7, max_length=20, description="Unique phone number with optional country code")
    password: str = Field(..., min_length=6, description="Plaintext password to be salted and hashed via Bcrypt")
    full_name: str = Field(..., min_length=2, max_length=255, description="Technician legal full name")
    business_name: Optional[str] = Field(default=None, max_length=255, description="Registered enterprise or workshop title")
    trade_license_number: Optional[str] = Field(default=None, max_length=100, description="Government or municipal trade license ID")
    id_proof_type: Optional[str] = Field(default="aadhaar", max_length=50, description="Verification document type (aadhaar, driving_license, pan)")
    id_proof_url: Optional[str] = Field(default=None, max_length=500, description="Secure URI to document proof")
    experience_years: Optional[float] = Field(default=0.0, ge=0.0, le=70.0, description="Years in trade or mechanical field")
    operating_city: Optional[str] = Field(default="Chennai", max_length=100, description="Primary operational municipality")
    service_radius_km: Optional[float] = Field(default=15.0, ge=1.0, le=200.0, description="Service coverage radius in kilometers")
    current_latitude: Optional[float] = Field(default=None, ge=-90.0, le=90.0, description="Initial GPS latitude")
    current_longitude: Optional[float] = Field(default=None, ge=-180.0, le=180.0, description="Initial GPS longitude")


class LoginRequest(BaseModel):
    """Payload schema for authenticating users via email or phone."""
    username: str = Field(..., min_length=3, description="Registered email address or phone number")
    password: str = Field(..., min_length=1, description="Account password")


class TokenResponse(BaseModel):
    """Stateless cryptographically signed JWT authentication response."""
    access_token: str = Field(..., description="HS256 signed JSON Web Token")
    token_type: str = Field(default="bearer", description="OAuth2 Bearer token classification")
    expires_in: int = Field(..., description="Token lifespan in seconds")
    role: str = Field(..., description="User role: customer, service_provider, or admin")
    user_id: int = Field(..., description="Primary user ID anchor")
    email: str = Field(..., description="User email address")
    full_name: str = Field(..., description="User full display name")


class TokenPayload(BaseModel):
    """Decoded internal JWT claim payload."""
    sub: str = Field(..., description="Subject identifier (User ID)")
    role: str = Field(..., description="Authorized role")
    exp: int = Field(..., description="Expiration POSIX timestamp")
    iat: Optional[int] = Field(default=None, description="Issued-at POSIX timestamp")
    type: Optional[str] = Field(default="access_token", description="Token type designation")
