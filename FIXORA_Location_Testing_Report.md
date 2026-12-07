# FIXORA Location Testing Report

## 1. Static Analysis & Automated Widget/Unit Tests
- **`fixora-main`**: `flutter analyze` and `flutter test` (`test/ui_screens_smoke_test.dart`, `test/widget_test.dart`) verified across `320x640`, `390x844`, and `600x960` viewports.
- **`fixoraexpert-main`**: `flutter analyze` and `flutter test` (`test/widget_test.dart`, including `LocationService.calculateStraightLineKm` Haversine distance verification) verified.

## 2. Location Edge Cases Covered in Code
- **GPS Disabled**: `LocationAccessState.serviceDisabled` / `CustomerLocationState.serviceDisabled` displays `"Enable GPS"` action opening device location settings.
- **Permission Denied / Permanently Denied**: Displays `"Retry"` or `"Settings"` (`openAppSettings()`) without crashing or faking coordinates.
- **Address Lookup Unavailable**: Preserves acquired coordinates and allows manual label editing.
- **Saved Location Preservation**: `ServiceAreaScreen` retains saved `serviceAreaLocality` & coordinates on reopen; `AppState` keeps `currentUserModel.location` separate from `selectedServiceAddress` and `detectedGpsAddress`.

## 3. Manual Emulator Verification Checklist
To verify end-to-end with a live backend & emulator GPS:
1. Start FastAPI backend (`uvicorn app.main:app --host 0.0.0.0 --port 8000`).
2. Set a mock GPS coordinate on Android Emulator (`Extended Controls -> Location`).
3. Open Expert App -> Profile -> Service Area Settings: verify automatic GPS detection & reverse geocoding, select radius (`5 km` / `10 km`), and tap **Save Service Area & Radius**.
4. Open Customer App -> Home location chip -> verify GPS detection, search/select location, and submit a booking (`OnSpotBookingScreen` or `BookServiceScreen`).
5. Confirm matching/requests in Expert App reflect the updated coordinates and radius.
