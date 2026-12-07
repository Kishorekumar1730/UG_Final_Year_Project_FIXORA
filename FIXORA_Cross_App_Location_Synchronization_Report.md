# FIXORA Cross-App Location Synchronization Report

## 1. Shared Backend Integration
Both mobile applications synchronize exclusively through the shared FastAPI backend (`/api/v1`):
- **Provider Service Area Sync**: `TechnicianService.updateServiceArea` -> `FixoraApiClient.updateServiceAreaDetailed` -> `PUT /api/v1/provider/service-area` (`ProviderServiceAreaUpdate` validates `operating_city`, `service_radius_km` 1..200, `latitude` -90..90, `longitude` -180..180).
- **Customer Profile Address Sync**: `ApiService.updateCustomerProfile` -> `PUT /api/v1/users/customer/profile` (`CustomerProfileUpdateRequest` validates `default_address`, `latitude`, `longitude`).
- **Booking Location Sync**: `AppState.createBooking` -> `POST /api/v1/bookings/` stores `pickup_address`, `service_latitude`, and `service_longitude`.
- **Provider Matching & Discovery**: `MatchingEngineService` (`backend/app/services/matching_service.py`) performs Stage 1 spatial Haversine geofencing using the provider's `current_latitude`, `current_longitude`, and `service_radius_km` against the booking's `service_latitude` and `service_longitude`, followed by Stage 2 Random Forest ranking.
- **Provider Job Feed**: `_format_booking_for_provider` computes `distance_km` using `calculate_haversine_distance` and exposes authorized booking pickup address & coordinates only to eligible/assigned providers.
