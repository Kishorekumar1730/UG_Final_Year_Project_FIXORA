# FIXORA Booking Lifecycle & Dispatch Report

## 1. Authoritative State Machine & Concurrency
- **Creation (`create_booking`)**: Persists `Booking` (`requested`) + `BookingStatusHistory`, notifies customer (`booking.created`), and runs `notify_eligible_providers_for_booking()` using Haversine geofence (`service_radius_km`) and `ProviderCapability` matching to dispatch `booking.requested` to eligible online providers.
- **Atomic Acceptance (`accept_booking_atomic`)**: Uses SQLAlchemy row locking (`with_for_update()`) to prevent concurrent double-acceptance, transitions booking to `accepted`, records `BookingStatusHistory`, and dispatches `booking.accepted` to the customer.
- **Status Transitions (`update_booking_status`)**: Enforces `accepted -> on_the_way -> arrived -> in_progress -> completed` and notifies the customer on every transition (`booking.status_updated` / `booking.completed`).
- **Cancellation (`cancel_booking`)**: Cancels open assignments and notifies the assigned provider (`booking.cancelled`).
