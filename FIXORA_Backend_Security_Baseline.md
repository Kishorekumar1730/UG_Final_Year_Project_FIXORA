# FIXORA Backend Security Baseline

**Scope:** Phase 3 Backend Foundation (`backend/`)  
**Compliance Objective:** Establish independent security controls with zero reliance on external startup Firebase credentials (`fixora-bb37d`).

---

## 1. Security Controls Implemented & Verified

| Control Domain | Implementation | Source Location | Verification |
|---|---|---|---|
| **Startup Configuration Validation** | Pydantic `Settings` validates `ENVIRONMENT` (`development`/`staging`/`production`/`test`), `BACKEND_PORT` (`1..65535`), `API_V1_PREFIX`, and positive TTL/rate limits; refuses default/weak `JWT_SECRET_KEY` (<32 chars), `DEBUG=True`, and wildcard `*` CORS in `production` | `backend/app/core/config.py` | Verified by `test_invalid_environment_rejected`, `test_invalid_port_and_prefix_rejected`, `test_production_requires_hardened_secrets_and_debug_false` |
| **Secret Isolation & Hygiene** | `.env` holds runtime environment secrets locally and stays out of Git; `.env.example` contains redacted placeholders only (`YOUR_POSTGRES_PASSWORD_HERE`, `CHANGE_ME_GENERATE_STRONG_RANDOM_SECRET`) | `backend/.env.example` | Inspected `.env.example` & Phase 2 sanitization |
| **Password Hashing** | Irreversible salted Bcrypt password hashing (`passlib.context.CryptContext(schemes=["bcrypt"])`, `bcrypt 4.1.3`) | `backend/app/core/security.py` | Verified by `test_password_hashing_and_verification` |
| **Stateless JWT & RBAC Guards** | `HS256` signed JWT tokens with explicit `iat`/`exp`/`sub`/`role`/`type` claims (`PyJWT 2.10.1`); FastAPI dependency guards (`get_current_user`, `require_customer`, `require_provider`, `require_admin`) check active user state and enforce 401/403 responses | `backend/app/core/security.py`, `backend/app/core/dependencies.py` | Verified by `test_jwt_token_generation_and_decoding`, `test_jwt_token_expiration`, `test_auth.py` |
| **HTTP Security & Trace Headers** | Middleware sets `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy`, `X-Request-ID`, `X-Process-Time-Sec`, and `Cache-Control: no-store` on `/auth/` routes | `backend/app/core/security_middleware.py`, `backend/app/main.py` | Verified by `test_security_and_trace_headers_applied`, `test_auth_routes_disable_client_caching` |
| **CORS Origin Restriction** | `CORSMiddleware` allows explicitly configured origins, explicit HTTP methods (`GET, POST, PUT, PATCH, DELETE, OPTIONS`), and explicit headers (`Authorization, Content-Type, Accept, X-Request-ID`) | `backend/app/main.py` | Verified by `test_cors_allowed_vs_disallowed_origins` |
| **Sliding-Window Rate Limiting** | Thread-safe in-memory per-IP sliding-window limiter throttles bursts (`429 RATE_LIMIT_EXCEEDED` + `Retry-After`), while exempting health/readiness probes | `backend/app/core/security_middleware.py` | Verified by `test_rate_limiter_sliding_window_and_reset` |
| **Sensitive Log Scrubbing** | `SensitiveDataFilter` masks `Bearer <token>`, URL query credentials, `://user:pass@`, and `JWT_SECRET_KEY`/`password` assignments before stdout logging | `backend/app/core/logging.py` | Verified by `test_sensitive_data_log_filter_redaction` |
| **Sanitized Error Envelopes & Docs Gating** | Validation failures emit structured `422 VALIDATION_ERROR`; unhandled `500` errors omit `details` when `DEBUG=False`; `/docs`, `/redoc`, `/openapi.json` automatically disable in `production` when `DEBUG=False` | `backend/app/main.py` | Verified by `test_validation_error_envelope_structure` |
| **Startup Infrastructure Independence** | Zero Firebase SDKs, RTDB/Firestore URLs, or external startup webhooks anywhere in `backend/app/` | `backend/` | Verified by `test_no_startup_firebase_or_external_references_in_backend` |

---

## 2. Controls Intentionally Deferred to Database / Deployment Phases

1. **TLS / HTTPS Termination (`Strict-Transport-Security`):** Terminate TLS behind a reverse proxy or cloud gateway before any non-local deployment; disable `usesCleartextTraffic="true"` on mobile manifests once HTTPS is active.
2. **PostgreSQL Production Credential Cutover & Dev Secret Rotation:** Rotate local development `JWT_SECRET_KEY` in `backend/.env` and replace local SQLite `fixora.db` with dedicated FIXORA PostgreSQL credentials in the Database Architecture phase.
3. **JWT Revocation / Refresh Token Rotation & Password Reset:** Currently single stateless 24-hour `access_token` is used for Phase-I academic scope; token revocation list and `/auth/password-reset` belong to Phase-II/production hardening.
4. **File Upload Content-Type & Malware Scanning:** Local `STATIC_UPLOADS_DIR` storage validation and extension/MIME enforcement belong to full media upload hardening.
