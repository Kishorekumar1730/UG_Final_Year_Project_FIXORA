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
from app.services.provider_fulfillment_service import (
    calculate_haversine_distance,
    update_provider_availability,
    update_provider_service_area,
    list_available_job_requests,
    get_provider_booking_detail,
    accept_booking_atomic,
    decline_booking,
    update_booking_status,
    complete_booking,
    list_provider_assigned_bookings,
    get_provider_dashboard_metrics,
)
from app.services.matching_service import (
    MatchingEngineService,
    execute_matching_workflow,
    dispatch_matched_provider_to_booking,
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
    "calculate_haversine_distance",
    "update_provider_availability",
    "update_provider_service_area",
    "list_available_job_requests",
    "get_provider_booking_detail",
    "accept_booking_atomic",
    "decline_booking",
    "update_booking_status",
    "complete_booking",
    "list_provider_assigned_bookings",
    "get_provider_dashboard_metrics",
    "MatchingEngineService",
    "execute_matching_workflow",
    "dispatch_matched_provider_to_booking",
]
