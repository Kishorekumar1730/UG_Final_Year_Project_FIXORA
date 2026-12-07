# FIXORA Real-Time Location Architecture Report

## 1. Overview
FIXORA separates location data across five distinct domain concepts so device GPS never silently overwrites saved user profiles or booking records:

1. **Provider Primary Service Location**: Configured in `ServiceAreaScreen` (`operating_city`, `service_radius_km`, `current_latitude`, `current_longitude` via `PUT /api/v1/provider/service-area`). Used for spatial geofencing and AI/ML provider matching.
2. **Provider Current Device Location**: Live GPS coordinates acquired via `LocationService.resolveCurrentLocationWithAddress()` / `watchPositionStream()`. Used for "Use Current" refresh and authorized active-job tracking.
3. **Customer Saved Address**: Persisted in `CustomerProfile.default_address` via `PUT /api/v1/users/customer/profile` (`EditProfileScreen`).
4. **Customer Selected Service Location**: Held in `AppState.selectedServiceAddress` / `selectedServiceLat` / `selectedServiceLng` (`CustomerHome` location chip & sheet, `BookServiceScreen`). Can be switched between GPS, saved address, or searched address without overwriting `currentUserModel.location`.
5. **Booking Service Location**: Permanently stored on each `Booking` record (`pickup_address`, `service_latitude`, `service_longitude`) via `POST /api/v1/bookings/`.
