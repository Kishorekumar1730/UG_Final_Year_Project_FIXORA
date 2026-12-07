# FIXORA Backend Synchronization, Real-Time Booking & Push Notification — Forensic Audit

## 1. Existing Architecture
- **Shared Backend (`backend/`)**: FastAPI (`app/main.py`), SQLAlchemy 2.0 + Alembic (`app/models/`), JWT auth (`pyjwt` / `passlib`), Scikit-Learn Random Forest matching (`app/services/matching_service.py`).
  - **Module 1**: `/api/v1/auth`, `/api/v1/users`
  - **Module 2**: `/api/v1/services`, `/api/v1/bookings`
  - **Module 3**: `/api/v1/provider`
  - **Module 4**: `/api/v1/matching`
- **Customer App (`fixora-main`)**: Flutter (`Provider` state management in `AppState`, `http` + `flutter_secure_storage` in `ApiService`). Package ID: `com.example.fixora`.
- **Expert App (`fixoraexpert-main`)**: Flutter (`FixoraApiClient` + `JobService` + `TechnicianService`). Package ID: `com.fixora.expert`.

## 2. Existing Booking Workflow
1. Customer submits booking via `AppState.createBooking` → `ApiService.submitBookingDetailed` → `POST /api/v1/bookings/`.
2. `Booking` record is persisted in SQLAlchemy (`pending` / `finding_provider`), and `MatchingEngineService` can rank eligible providers (`POST /api/v1/matching/recommend` or `/dispatch`).
3. Expert App fetches requests via `GET /api/v1/provider/jobs` (`JobService.getNearbyRequestsForTechnician`) and accepts/rejects via `PUT /api/v1/provider/jobs/{id}/accept` or `/reject`.
4. **Gap**: Updates are currently pull-only (manual refresh / polling) — neither app receives real-time push or WebSocket events when a booking is created, accepted, rejected, or cancelled.

## 3. Existing Notification Implementation
- **Backend**: No `Notification`, `DeviceToken`, or `NotificationDelivery` SQLAlchemy models or `/api/v1/notifications` endpoints exist yet.
- **Firebase / FCM**:
  - `backend/requirements.txt` does **not** include `firebase-admin`.
  - `fixora-main` and `fixoraexpert-main` do **not** have `firebase_core`, `firebase_messaging`, or `google-services.json`.

## 4. Existing Real-Time Communication
- `backend/requirements.txt` includes `websockets>=12.0`, but **no WebSocket router or connection manager** is registered in `backend/app/api/v1/api.py` or `backend/app/main.py`.
- Both Flutter apps have no `web_socket_channel` client.

## 5. Missing Components & Database Deficiencies
1. **Database Tables Needed**: `notifications`, `device_tokens`, `notification_deliveries` (or outbox/delivery tracking) with foreign keys to `users` and `bookings`.
2. **Backend Real-Time & Push Services**:
   - Authenticated WebSocket endpoint (`/api/v1/ws`) with user/role channels, heartbeat, and missed-event recovery.
   - Persistent Notification REST API (`/api/v1/notifications`, mark-as-read, mark-all-read, device token registration `/api/v1/notifications/devices`).
   - Firebase Admin SDK push dispatcher (`firebase-admin`) triggered after DB commit.
3. **Concurrency & Idempotency**:
   - Atomic conditional update / row locking on booking acceptance (`PUT /api/v1/provider/jobs/{id}/accept`) to prevent two providers accepting simultaneously, plus idempotency key support on `POST /api/v1/bookings/`.
4. **Mobile Integration**:
   - WebSocket client + exponential backoff reconnection in both apps.
   - In-app Notification Center UI & unread badge in both apps.
   - `firebase_core` + `firebase_messaging` + `flutter_local_notifications` + notification deep linking.

## 6. Reusable Components
- Existing JWT authentication (`get_current_user`, `require_customer`, `require_provider`).
- Existing `Booking`, `BookingStatusHistory`, `ProviderAssignment`, and `MatchingEngineService`.
- Existing `ApiService` (`fixora-main`) and `FixoraApiClient` (`fixoraexpert-main`).

## 7. Implementation Recommendations
1. **Complete Firebase Cloud Messaging Manual Setup** (checkpoint below) if FCM background/terminated push notifications are required now.
2. Add `notifications` & `device_tokens` models + controlled Alembic migration.
3. Implement WebSocket ConnectionManager + Notification Center APIs + atomic booking acceptance.
4. Wire WebSocket + Notification Center + FCM + deep linking into `fixora-main` and `fixoraexpert-main`.
