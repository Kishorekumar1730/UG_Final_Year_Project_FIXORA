# FIXORA Customer App Integration Report (`fixora-main`)

## 1. Changes Implemented
- **Firebase & WebSocket Dependencies** (`fixora-main/pubspec.yaml`, `android/app/google-services.json`, `android/settings.gradle.kts`, `android/app/build.gradle.kts`, `AndroidManifest.xml`): Added `firebase_core`, `firebase_messaging`, `web_socket_channel`, Google Services Gradle plugin, and `POST_NOTIFICATIONS` permission.
- **`RealtimeSyncService`** (`fixora-main/lib/services/realtime_sync_service.dart`): Handles Firebase init, background handler, FCM token registration (`/api/v1/notifications/devices`), WebSocket connection with exponential backoff reconnection, heartbeat `ping`, and missed-event `sync`.
- **`AppState`** (`fixora-main/lib/providers/app_state.dart`): Auto-starts sync on customer login, refreshes bookings & notifications on incoming `booking.*` events, and disconnects cleanly on logout.
- **`NotificationsScreen`** (`fixora-main/lib/screens/customer/notifications_screen.dart`): Persistent notification center wired to the top header bell in `CustomerHome`, with unread badge, mark-as-read, mark-all-read, and tap-to-open `BookingDetailsScreen`.
