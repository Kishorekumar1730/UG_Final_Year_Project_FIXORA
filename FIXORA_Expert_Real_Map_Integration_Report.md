# FIXORA Expert — Real Map Integration Report

**Project:** `fixoraexpert-main`  
**Date:** 2026-12-06  

## 1. Files Inspected
- `fixoraexpert-main/fixoraexpert-main/pubspec.yaml`
- `fixoraexpert-main/fixoraexpert-main/android/app/src/main/AndroidManifest.xml`
- `fixoraexpert-main/fixoraexpert-main/lib/widgets/mini_radar_map.dart`
- `fixoraexpert-main/fixoraexpert-main/lib/screens/service_requests/service_requests_map_screen.dart`
- `fixoraexpert-main/fixoraexpert-main/lib/screens/home/expert_home_screen.dart`
- `fixoraexpert-main/fixoraexpert-main/lib/services/job_service.dart`

## 2. Files Created / Modified
- **Created:** `fixoraexpert-main/fixoraexpert-main/lib/services/location_service.dart`
- **Modified:** `fixoraexpert-main/fixoraexpert-main/pubspec.yaml`
- **Modified:** `fixoraexpert-main/fixoraexpert-main/lib/widgets/mini_radar_map.dart`
- **Modified:** `fixoraexpert-main/fixoraexpert-main/lib/screens/home/expert_home_screen.dart`
- **Modified:** `fixoraexpert-main/fixoraexpert-main/lib/screens/service_requests/service_requests_map_screen.dart`
- **Modified:** `fixoraexpert-main/fixoraexpert-main/lib/services/job_service.dart`

## 3. Map Provider & Dependencies Used
- **Map Provider Selected:** **OpenStreetMap (`flutter_map: ^8.3.0` + `latlong2: ^0.9.1`)** — matches `fixora-main`'s existing map stack, requires no paid billing or API key, and renders genuine interactive street, road, and locality tiles (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`) with a dark-mode color filter.
- **Location SDK:** `geolocator: ^14.0.2`.

## 4. Android Permissions
Verified in `android/app/src/main/AndroidManifest.xml`:
- `android.permission.INTERNET`
- `android.permission.ACCESS_NETWORK_STATE`
- `android.permission.ACCESS_FINE_LOCATION`
- `android.permission.ACCESS_COARSE_LOCATION`
- Background location permission was **not** added as continuous background tracking is not required.

## 5. Location & Backend Integration
- **Real GPS (`LocationService`):** Handles `serviceDisabled`, `permissionDenied`, `permissionDeniedForever`, `loading`, and `error` states cleanly with retry / Settings actions. Uses `LocationSettings(accuracy: LocationAccuracy.medium, distanceFilter: 25)` and `WidgetsBindingObserver` lifecycle pause/resume for battery efficiency.
- **Backend Endpoints:**
  - `GET /api/v1/provider/bookings/requests` (nearby eligible service requests with real coordinates)
  - `PUT /api/v1/provider/service-area` (syncs provider coordinates only when authenticated and moved >= 100m)
  - `GET /api/v1/provider/dashboard` (fixed `today_earnings` Decimal-string parsing in `JobService.getDashboardOverviewStats`)
- **Interactive Markers & Bottom Sheet:** Category-coded markers (`Vehicle`, `Electrical`, `Plumbing`, `Appliances`) open a bottom sheet with straight-line Haversine distance (`~X.X km away`), locality, requested time, status badge, and `View Request Details` action—without exposing private customer phone numbers.

## 6. Status Classification
- **Real Interactive Map & GPS Integration:** **Implemented, Tested, and Verified** on `emulator-5556` (`[flutter_map]` initialized, GPS permissions granted, simulated GPS fix applied, zero analyzer errors).
