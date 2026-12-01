# FIXORA Backend API Foundation Documentation

**Base Prefix:** `/api/v1`  
**Interactive Docs (Development/Staging):** `/docs` (Swagger UI), `/redoc` (ReDoc), `/openapi.json`  
**Standard Envelopes:** `StandardResponse[T]` (`success`, `message`, `data`, `errors`) and standardized `VALIDATION_ERROR` / `INTERNAL_SERVER_ERROR` / `RATE_LIMIT_EXCEEDED` JSON error payloads.

---

## 1. Root & Foundational Diagnostic Endpoints

| Method | Path | Purpose | Status Codes | Notes |
|---|---|---|---|---|
| `GET` | `/` | Root platform summary & API discovery links | `200 OK` | Returns service metadata, doc links, and health probe URLs |
| `GET` | `/api/v1/health` | Process liveness probe | `200 OK` | Confirms ASGI app is running and configuration loaded; rate-limit exempt |
| `GET` | `/api/v1/health/db` | Live database probe | `200 OK` / `503 Service Unavailable` | Executes real `SELECT 1` + dialect version check via SQLAlchemy engine |
| `GET` | `/api/v1/health/ready` | Deep system readiness probe | `200 OK` / `503 Service Unavailable` | Verifies API gateway, loaded configuration, live DB, uploads directory, and ML artifact existence |

---

## 2. Standard HTTP Headers & Conventions

- **Response Trace & Timing Headers:** Every response carries `X-Request-ID` (propagated if client passes a safe alphanumeric/hyphenated ID up to 64 chars, otherwise generated UUID4 hex) and `X-Process-Time-Sec`.
- **Security Headers:** `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy: geolocation=(), microphone=(), camera=()`, plus `Cache-Control: no-store` on `/auth/` routes.
- **Rate Limiting:** Returns `429 Too Many Requests` with `Retry-After` and error code `RATE_LIMIT_EXCEEDED` on non-health routes when exceeding `RATE_LIMIT_REQUESTS_PER_MINUTE`, with `X-RateLimit-Remaining` header on normal requests.
- **Validation & Server Exceptions:**
  - Invalid request bodies/query params return `422 Unprocessable Entity` with `{"success": false, "error_code": "VALIDATION_ERROR", "message": "...", "details": [...]}`.
  - Unhandled exceptions return `500 Internal Server Error` with `{"success": false, "error_code": "INTERNAL_SERVER_ERROR", "message": "...", "details": null}` in non-debug mode (`details` omitted in production).

---

## 3. Mounted Phase-I Module Router Groups (`/api/v1`)

All four approved Phase-I module routers are aggregated in `app/api/v1/api.py`:

| Module | Router File | Mount Prefix | Boundary & Dependencies |
|---|---|---|---|
| **Health & Diagnostics** | `app/api/v1/endpoints/health.py` | `/api/v1` | `check_database_connection()`, `settings` |
| **Module 1 — Auth** | `app/api/v1/endpoints/auth.py` | `/api/v1/auth` | `get_db`, `get_current_user`, `auth_service` |
| **Module 1 — Users & Profiles** | `app/api/v1/endpoints/users.py` | `/api/v1/users` | `require_customer`, `require_provider`, `user_service` |
| **Module 2 — Service Catalogue** | `app/api/v1/endpoints/services.py` | `/api/v1/services` | `get_db`, `service_service` |
| **Module 2 — Bookings** | `app/api/v1/endpoints/bookings.py` | `/api/v1/bookings` | `require_customer`, `get_current_user`, `booking_service` |
| **Module 3 — Provider Operations** | `app/api/v1/endpoints/provider_fulfillment.py` | `/api/v1/provider` | `require_provider`, `provider_fulfillment_service` |
| **Module 4 — AI/ML Matching** | `app/api/v1/endpoints/matching.py` | `/api/v1/matching` | `get_current_user`, `require_customer`, `matching_service` |

### Endpoints Intentionally Deferred Beyond Phase-I Foundation
- Customer Email/OTP Password Reset (`/api/v1/auth/password-reset`) — pending Phase-II backend work.
- WebSocket Real-Time Location & Dispatch Streams (`backend/app/websockets/`) — directory reserved, pending Phase-II socket handlers.
- Dedicated Provider SOS Remote Alert Endpoint (`/api/v1/provider/sos`) — pending Phase-II safety feature implementation.
