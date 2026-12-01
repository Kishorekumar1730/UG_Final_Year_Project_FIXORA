# FIXORA Backend Foundation Architecture

**Project:** FIXORA — An AI-Powered Intelligent On-Demand Vehicle Mechanic and Home Services Platform  
**Component:** Independent Backend Foundation (`backend/`)  
**Active Branch:** `academic/phase1-main`  
**Runtime Stack:** Python 3.11.9, FastAPI 0.110.1, Uvicorn 0.25.0, Pydantic 2.12.4 / Pydantic-Settings 2.15.0, SQLAlchemy 2.0.44, Alembic 1.20.0, PyJWT 2.10.1, Passlib 1.7.4 / Bcrypt 4.1.3, Scikit-Learn 1.9.0

---

## 1. Architectural Purpose & Scope

The FIXORA backend serves as the single independent server tier uniting both Flutter mobile clients:

1. **Customer Booking App** (`fixora-main`)
2. **Service Provider Onboarding App** (`fixoraexpert-main`)

Following Phase 1 forensic auditing and Phase 2 removal of startup Firebase (`fixora-bb37d`) bindings from both apps, the backend operates independently without external startup BaaS APIs, databases, webhooks, or credentials.

It is organized strictly to support the **four approved Phase-I modules**:

1. **Module 1 — User & Access Management** (`/api/v1/auth/*`, `/api/v1/users/*`)
2. **Module 2 — Service Discovery & Booking** (`/api/v1/services/*`, `/api/v1/bookings/*`)
3. **Module 3 — Provider Operations & Fulfilment** (`/api/v1/provider/*`)
4. **Module 4 — AI/ML & Provider Matching** (`/api/v1/matching/*`, backed by local Scikit-Learn artifacts in `ml/`)

---

## 2. Layered Backend Request Lifecycle

```mermaid
flowchart TD
    Client["Mobile Clients (fixora-main / fixoraexpert-main)"] --> CORS["CORS Middleware (Allowed Dev/Prod Origins)"]
    CORS --> SecMW["Security & Observability Middleware\n(Rate Limiter, X-Request-ID, Security Headers, Latency Timer)"]
    SecMW --> Exc["Global Exception Handlers\n(422 VALIDATION_ERROR / Sanitized 500)"]
    Exc --> Router["Versioned API Router (/api/v1)"]
    Router --> Health["Health & Readiness Probes (/health, /health/db, /health/ready)"]
    Router --> ModRouters["Module 1–4 Endpoints + RBAC Dependencies\n(get_current_user, require_customer, require_provider, require_admin)"]
    ModRouters --> Services["Domain Services Layer (app/services/)"]
    ModRouters --> DBDep["Database Boundary (get_db -> SessionLocal -> SQLAlchemy Engine)"]
    Services --> ML["ML Boundary (ml/models/matching_model.joblib)"]
    DBDep --> DB[("Relational Database\nActive Dev: sqlite:///backend/fixora.db\nTarget DB Phase: PostgreSQL 18 fixora_db")]
```

---

## 3. Directory Structure & Responsibility Boundaries

| Path | Layer | Purpose |
|---|---|---|
| `backend/run_server.py` | Local Launcher | Configures `PYTHONPATH`, prints local/emulator endpoints, and launches Uvicorn with Windows-safe hot reload (`app_dir=BACKEND_DIR`) |
| `backend/app/main.py` | Application Entry Point | Initializes FastAPI app, `lifespan` startup/shutdown hooks, CORS policy, security/rate-limit middleware, exception handlers, and root metadata endpoint `/` |
| `backend/app/core/config.py` | Configuration Foundation | Type-safe `Settings` (`BaseSettings`) loading `.env`, validating `ENVIRONMENT`, `BACKEND_PORT`, `API_V1_PREFIX`, and strict production secret/debug invariants |
| `backend/app/core/logging.py` | Logging Foundation | Configures structured stdout logging with `SensitiveDataFilter` redacting `Bearer` tokens, query secrets, and DB URI passwords |
| `backend/app/core/security.py` | Cryptographic Primitives | Bcrypt salted password hashing (`pwd_context`) and PyJWT `HS256` token creation/verification |
| `backend/app/core/security_middleware.py` | Security Middleware Helpers | Thread-safe `SlidingWindowRateLimiter`, HTTP security header enforcement, `X-Request-ID` correlation, and HTTP 429 envelopes |
| `backend/app/core/dependencies.py` | Auth & RBAC Guard | OAuth2 Bearer extraction (`get_current_user`) and role checks (`require_customer`, `require_provider`, `require_admin`) |
| `backend/app/core/database.py` | Database Boundary | Dialect-aware SQLAlchemy engine (SQLite dev / PostgreSQL pooling `pool_size=10`, `max_overflow=20`), `SessionLocal`, `get_db`, and live `check_database_connection()` (`SELECT 1`) |
| `backend/app/api/v1/api.py` | API Versioning Hub | Aggregates health and Module 1–4 routers cleanly under `/api/v1` |
| `backend/app/api/v1/endpoints/` | Route Controllers | Thin FastAPI handlers (`health.py`, `auth.py`, `users.py`, `services.py`, `bookings.py`, `provider_fulfillment.py`, `matching.py`) |
| `backend/app/schemas/` | DTO & Validation Layer | Pydantic v2 request/response models including `StandardResponse[T]`, `ErrorResponse`, and diagnostic health schemas |
| `backend/app/services/` | Domain Business Logic | Service modules separated from HTTP transport |
| `backend/app/models/` & `backend/alembic/` | ORM & Schema Migrations | Declarative SQLAlchemy 2.0 models and Alembic revision history (`0001_initial_foundation`, `0002_phase1_database_architecture`) |
| `backend/app/websockets/` | Real-Time Boundary (Phase II) | Reserved directory for future live driver tracking and dispatch WebSockets (currently empty) |
| `backend/app/tests/` | Automated Test Suite | Pytest + HTTPX tests with isolated in-memory SQLite transaction rollback fixture (`conftest.py`) |

---

## 4. Database Integration Boundary & Stack Reconciliation

- **Approved Architecture Target:** PostgreSQL 15+ / 18+ (`postgresql+psycopg2://...`) managed via SQLAlchemy 2.0 + Alembic.
- **Current Local Configuration (`backend/.env`):** `DATABASE_URL` currently points to local file-backed SQLite (`sqlite:///D:/Final_Year_Project_Build/backend/fixora.db`) while PostgreSQL 18 is running on port `5432` and `psycopg2-binary 2.9.11` is installed.
- **Boundary Separation:** SQLAlchemy engine construction and `get_db()` dependency injection abstract the underlying dialect cleanly (`check_same_thread=False` for SQLite dev vs. connection pooling + `pool_pre_ping=True` for PostgreSQL). Switching to dedicated FIXORA PostgreSQL in the database architecture phase requires only configuring the PostgreSQL credentials in `.env` and applying Alembic migrations against `fixora_db`.

---

## 5. Phase-I Module Integration Plan

1. **Module 1 (User & Access Management):** Routes `/api/v1/auth/*` and `/api/v1/users/*` receive Pydantic-validated payloads, delegate to `auth_service.py` / `user_service.py` with `get_db`, hash passwords via `security.py`, and enforce access boundaries via `dependencies.py`. Missing Phase-II item: `/auth/password-reset` endpoint.
2. **Module 2 (Service Discovery & Booking):** `/api/v1/services/*` and `/api/v1/bookings/*` validate catalog queries and booking creation, persisting transactional records through `booking_service.py` / `service_service.py`. Real-time provider coordinate streaming awaits Phase-II activation of `app/websockets/`.
3. **Module 3 (Provider Operations & Fulfilment):** `/api/v1/provider/*` protects technician routes via `require_provider`, handling availability, service-area updates, and atomic job transitions through `provider_fulfillment_service.py`. Dedicated remote SOS endpoint awaits Phase II.
4. **Module 4 (AI/ML & Provider Matching):** `/api/v1/matching/*` delegates geofence filtering and RandomForest scoring to `matching_service.py`, loading `ml/models/matching_model.joblib` locally with readiness reported on `/api/v1/health/ready`.
