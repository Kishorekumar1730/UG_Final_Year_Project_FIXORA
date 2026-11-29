from typing import List, Optional
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.schemas.service import (
    ServiceCategoryResponse,
    ServiceItemResponse,
    ServiceDetailResponse,
)
from app.schemas.common import StandardResponse
from app.services.service_service import (
    list_categories,
    get_category_by_id_or_slug,
    list_service_items,
    get_service_item_by_id_or_slug,
)

router = APIRouter(prefix="/services")


@router.get(
    "/categories",
    response_model=StandardResponse[List[ServiceCategoryResponse]],
    summary="List all service categories",
    description="Retrieves active service categories with nested catalogue items.",
)
def get_categories(
    active_only: bool = Query(default=True, description="Filter only active categories"),
    db: Session = Depends(get_db),
):
    categories = list_categories(db, active_only=active_only)
    return StandardResponse(
        success=True,
        message="Service categories retrieved successfully.",
        data=[ServiceCategoryResponse.model_validate(c) for c in categories],
    )


@router.get(
    "/categories/{identifier}",
    response_model=StandardResponse[ServiceCategoryResponse],
    summary="Get service category by ID or slug",
    description="Retrieves a specific service category by integer ID or text slug.",
)
def get_category(
    identifier: str,
    db: Session = Depends(get_db),
):
    category = get_category_by_id_or_slug(db, identifier)
    return StandardResponse(
        success=True,
        message=f"Service category '{category.name}' retrieved successfully.",
        data=ServiceCategoryResponse.model_validate(category),
    )


@router.get(
    "/items",
    response_model=StandardResponse[List[ServiceItemResponse]],
    summary="Search and filter service items",
    description="Lists actionable services with multi-criteria filtering: category, keyword search, emergency flag, price.",
)
def get_service_items(
    category_id: Optional[int] = Query(default=None, description="Filter by category ID"),
    category_slug: Optional[str] = Query(default=None, description="Filter by category slug"),
    search: Optional[str] = Query(default=None, description="Keyword search in name, description, slug"),
    is_emergency: Optional[bool] = Query(default=None, description="Filter emergency-supported services"),
    min_price: Optional[float] = Query(default=None, ge=0.0, description="Minimum base price threshold"),
    max_price: Optional[float] = Query(default=None, ge=0.0, description="Maximum base price threshold"),
    db: Session = Depends(get_db),
):
    items = list_service_items(
        db,
        category_id=category_id,
        category_slug=category_slug,
        search=search,
        is_emergency=is_emergency,
        min_price=min_price,
        max_price=max_price,
    )
    return StandardResponse(
        success=True,
        message=f"Found {len(items)} matching service items.",
        data=[ServiceItemResponse.model_validate(i) for i in items],
    )


@router.get(
    "/items/{identifier}",
    response_model=StandardResponse[ServiceDetailResponse],
    summary="Get service item details",
    description="Retrieves full pricing, estimated duration, emergency capability, and category context for a service.",
)
def get_service_item(
    identifier: str,
    db: Session = Depends(get_db),
):
    item = get_service_item_by_id_or_slug(db, identifier)
    detail = ServiceDetailResponse(
        id=item.id,
        category_id=item.category_id,
        slug=item.slug,
        name=item.name,
        description=item.description,
        base_price=item.base_price,
        estimated_duration_minutes=item.estimated_duration_minutes,
        is_emergency_supported=item.is_emergency_supported,
        is_active=item.is_active,
        category_name=item.category.name if item.category else None,
        category_slug=item.category.slug if item.category else None,
    )
    return StandardResponse(
        success=True,
        message=f"Service item '{item.name}' retrieved successfully.",
        data=detail,
    )
