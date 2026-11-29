from typing import List, Optional
from fastapi import HTTPException, status
from sqlalchemy.orm import Session, joinedload
from sqlalchemy import or_

from app.models.service import ServiceCategory, ServiceItem


def list_categories(db: Session, active_only: bool = True) -> List[ServiceCategory]:
    """Retrieves all service categories with their active catalogue items."""
    query = db.query(ServiceCategory).options(joinedload(ServiceCategory.items))
    if active_only:
        query = query.filter(ServiceCategory.is_active == True)
    return query.order_by(ServiceCategory.display_order.asc()).all()


def get_category_by_id_or_slug(db: Session, identifier: str) -> ServiceCategory:
    """Retrieves a single service category by integer ID or unique text slug."""
    query = db.query(ServiceCategory).options(joinedload(ServiceCategory.items))
    if identifier.isdigit():
        category = query.filter(ServiceCategory.id == int(identifier)).first()
    else:
        category = query.filter(ServiceCategory.slug == identifier.strip().lower()).first()

    if not category:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Service category '{identifier}' was not found.",
        )
    return category


def list_service_items(
    db: Session,
    category_id: Optional[int] = None,
    category_slug: Optional[str] = None,
    search: Optional[str] = None,
    is_emergency: Optional[bool] = None,
    min_price: Optional[float] = None,
    max_price: Optional[float] = None,
) -> List[ServiceItem]:
    """
    Retrieves filtered and searched service catalogue items.
    Supports category constraints, keyword searching across name/description, and price bounds.
    """
    query = db.query(ServiceItem).options(joinedload(ServiceItem.category)).filter(ServiceItem.is_active == True)

    if category_id is not None:
        query = query.filter(ServiceItem.category_id == category_id)

    if category_slug:
        query = query.join(ServiceItem.category).filter(ServiceCategory.slug == category_slug.strip().lower())

    if search:
        search_pattern = f"%{search.strip()}%"
        query = query.filter(
            or_(
                ServiceItem.name.ilike(search_pattern),
                ServiceItem.description.ilike(search_pattern),
                ServiceItem.slug.ilike(search_pattern),
            )
        )

    if is_emergency is not None:
        query = query.filter(ServiceItem.is_emergency_supported == is_emergency)

    if min_price is not None:
        query = query.filter(ServiceItem.base_price >= min_price)

    if max_price is not None:
        query = query.filter(ServiceItem.base_price <= max_price)

    return query.all()


def get_service_item_by_id_or_slug(db: Session, identifier: str) -> ServiceItem:
    """Retrieves an individual service item by integer ID or unique slug."""
    query = db.query(ServiceItem).options(joinedload(ServiceItem.category))
    if identifier.isdigit():
        item = query.filter(ServiceItem.id == int(identifier)).first()
    else:
        item = query.filter(ServiceItem.slug == identifier.strip().lower()).first()

    if not item:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Service item '{identifier}' was not found.",
        )
    return item
