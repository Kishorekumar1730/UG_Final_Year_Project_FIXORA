"""Business service layer for FIXORA modules."""
from app.services.auth_service import (
    register_customer,
    register_provider,
    authenticate_user,
)
from app.services.user_service import (
    get_user_by_id,
    get_customer_profile,
    update_customer_profile,
    get_provider_profile,
    update_provider_profile,
)
from app.services.service_service import (
    list_categories,
    get_category_by_id_or_slug,
    list_service_items,
    get_service_item_by_id_or_slug,
)
from app.services.booking_service import (
    create_booking,
    get_customer_bookings,
    get_booking_by_ref_or_id,
    cancel_booking,
)

__all__ = [
    "register_customer",
    "register_provider",
    "authenticate_user",
    "get_user_by_id",
    "get_customer_profile",
    "update_customer_profile",
    "get_provider_profile",
    "update_provider_profile",
    "list_categories",
    "get_category_by_id_or_slug",
    "list_service_items",
    "get_service_item_by_id_or_slug",
    "create_booking",
    "get_customer_bookings",
    "get_booking_by_ref_or_id",
    "cancel_booking",
]
