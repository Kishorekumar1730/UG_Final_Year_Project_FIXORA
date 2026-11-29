from typing import Optional, List
from decimal import Decimal
from pydantic import BaseModel, ConfigDict, Field


class ServiceItemResponse(BaseModel):
    """Schema for individual service catalogue items."""
    id: int
    category_id: int
    slug: str
    name: str
    description: Optional[str] = None
    base_price: Decimal
    estimated_duration_minutes: int
    is_emergency_supported: bool
    is_active: bool

    model_config = ConfigDict(from_attributes=True)


class ServiceCategoryResponse(BaseModel):
    """Schema for service domain categories with nested service items."""
    id: int
    slug: str
    name: str
    description: Optional[str] = None
    icon_url: Optional[str] = None
    display_order: int
    is_active: bool
    items: List[ServiceItemResponse] = []

    model_config = ConfigDict(from_attributes=True)


class ServiceDetailResponse(BaseModel):
    """Schema for detailed service item view with category context."""
    id: int
    category_id: int
    slug: str
    name: str
    description: Optional[str] = None
    base_price: Decimal
    estimated_duration_minutes: int
    is_emergency_supported: bool
    is_active: bool
    category_name: Optional[str] = None
    category_slug: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)
