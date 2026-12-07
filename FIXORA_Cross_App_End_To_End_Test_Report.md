# FIXORA Cross-App End-to-End Test Report

## 1. Backend Verification
- **`backend/app/tests/test_notifications_and_sync.py`**: Verifies FCM device token registration/deactivation, geofence-matched `booking.requested` notification creation, atomic provider acceptance (`POST /api/v1/provider/bookings/{ref}/accept`) generating `booking.accepted` for the customer, mark-all-read, and authenticated WebSocket `/api/v1/ws` `connection.ready` + `ping`/`pong`.
- **Full Backend Regression (`pytest -q`)**: Verified alongside all Phase-1 tests.

## 2. Mobile Verification
- **`fixora-main`**: `flutter analyze` and `flutter test` (`test/ui_screens_smoke_test.dart`, `test/widget_test.dart`).
- **`fixoraexpert-main`**: `flutter analyze` and `flutter test` (`test/widget_test.dart`).

## 3. Remaining Manual Verification
- Place `backend/secrets/firebase-service-account.json` and run `pip install firebase-admin` on the backend to enable live OS-level FCM push delivery to background/terminated Android devices.
