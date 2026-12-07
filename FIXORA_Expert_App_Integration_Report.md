# FIXORA Expert App Integration Report (`fixoraexpert-main`)

## 1. Changes Implemented
- **Firebase & WebSocket Dependencies** (`fixoraexpert-main/fixoraexpert-main/pubspec.yaml`, `android/app/google-services.json`, `android/settings.gradle.kts`, `android/app/build.gradle.kts`, `AndroidManifest.xml`): Added `firebase_core`, `firebase_messaging`, `web_socket_channel`, Google Services Gradle plugin, and `POST_NOTIFICATIONS` permission.
- **`ExpertRealtimeSyncService`** (`lib/services/realtime_sync_service.dart`): Registers Expert FCM token (`app_type: "expert"`), maintains authenticated WebSocket connection with automatic reconnection and `sync`, and exposes notification REST methods.
- **`MainShellScreen`** (`lib/screens/main_shell/main_shell_screen.dart`): Connects WebSocket & FCM on launch and displays live `booking.*` alert banners with quick navigation to incoming requests.
- **`NotificationsScreen`** (`lib/screens/notifications/notifications_screen.dart`): Persistent notification list backed by `GET /api/v1/notifications` with mark-read, mark-all-read, and tap-to-open `/requests`.
