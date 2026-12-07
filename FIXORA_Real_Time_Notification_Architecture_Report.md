# FIXORA Real-Time Notification Architecture Report

## 1. Dual-Channel Delivery (WebSocket + FCM)
1. **Database-First Persistence**: `create_and_dispatch_notification()` (`backend/app/services/notification_service.py`) writes the `Notification` row before dispatching over WebSocket or FCM.
2. **Real-Time WebSocket (`RealtimeConnectionManager`)**: Authenticated per-user socket channels (`backend/app/services/realtime_service.py`) deliver instant foreground events (`booking.created`, `booking.requested`, `booking.accepted`, `booking.status_updated`, `booking.cancelled`, `booking.completed`).
3. **Firebase Cloud Messaging (FCM)**: Dispatches push notifications via `firebase_admin.messaging` when `FIREBASE_CREDENTIALS_PATH` is configured, and deactivates invalid/unregistered tokens automatically.
4. **Delivery Audit**: Every channel attempt (`sent`, `skipped`, `failed`) is recorded in `notification_deliveries`.
