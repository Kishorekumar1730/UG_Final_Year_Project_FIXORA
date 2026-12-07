# FIXORA GPS Integration Report

## 1. Dependencies & Native Permissions
- Both `fixora-main` and `fixoraexpert-main` use `geolocator: ^14.0.2` and `geocoding: ^4.0.0`.
- Both Android manifests (`fixora-main/android/app/src/main/AndroidManifest.xml` and `fixoraexpert-main/fixoraexpert-main/android/app/src/main/AndroidManifest.xml`) declare foreground location permissions only (`ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION`). Background location is not requested unnecessarily.

## 2. Expert App (`fixoraexpert-main`)
- **`LocationService`** (`lib/services/location_service.dart`):
  - `resolveCurrentLocation()` checks GPS service status, foreground permission (`denied`, `deniedForever`, granted), acquires `LocationAccuracy.high` position with `getLastKnownPosition()` fallback, and returns `LocationSnapshot` with coordinates, accuracy, and timestamp.
  - `reverseGeocode(lat, lng)` uses `placemarkFromCoordinates` to extract `subLocality`, `locality`, `district`, `state`, `country`, `postalCode`, and `sectorSuggestions`.
  - `searchLocations(query)` uses `locationFromAddress` + `reverseGeocode` for real address/locality lookup.
- **`ServiceAreaScreen`** (`lib/screens/profile/service_area_screen.dart`):
  - Preserves existing saved primary location if configured; automatically detects GPS on first-time open when no saved primary location exists.
  - Provides explicit `"Use Current"` refresh, live GPS status banner with `"Enable GPS"` / `"Settings"` / `"Retry"` actions, forward-geocoded search, dynamic Quick Sector chips, and `5 / 10 / 15 / 25 km` radius selection.

## 3. Customer App (`fixora-main`)
- **`CustomerLocationService`** (`lib/services/location_service.dart`) & **`AppState`** (`lib/providers/app_state.dart`):
  - Automatically detects current GPS & reverse-geocodes on `CustomerHome` launch if no saved or selected address exists.
  - Provides a tappable location chip and `"Delivering Service To"` bottom sheet to switch between GPS, Saved Address, or searched locality without overwriting the saved home address.
