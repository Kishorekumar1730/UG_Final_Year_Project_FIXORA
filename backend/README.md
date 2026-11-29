# FIXORA — Backend Infrastructure Engine

**Project:** FIXORA: An AI-Powered Intelligent On-Demand Vehicle Mechanic and Home Services Platform  
**Academic Institution:** Mahendra Institute of Technology (Autonomous) — Department of CSE  
**Review Milestone:** Review 4 — Backend Architecture & Database Connectivity  
**Status:** Operational Foundation  

---

## 1. Architecture Overview

The FIXORA backend is designed as a modular, high-performance REST and WebSocket API engine built on **FastAPI**, **SQLAlchemy 2.0**, and **PostgreSQL 18+**, serving as the single source of truth for both the Customer Booking App and Service Provider Onboarding App.

### Layered Request Flow

```text
Incoming HTTP Request (Customer / Provider App / Web)
       │
       ▼
1. CORS & Security Middleware (Origin check, Latency Header, TLS)
       │
       ▼
2. Exception Handlers (RequestValidationError -> 422, Unhandled -> 500)
       │
       ▼
3. API Gateway Router (/api/v1 prefix routing)
       │
       ▼
4. Dependency Injection (get_db session lifecycle, Security Token Auth)
       │
       ▼
5. Endpoint Handler (Pydantic DTO request validation & response serialization)
       │
       ▼
6. Business Logic & Services (BookingService, ProviderService, Scikit-Learn ML)
       │
       ▼
7. Data Access Layer (SQLAlchemy 2.0 Declarative Models)
       │
       ▼
PostgreSQL 18+ Relational Database (fixora_db)
```

---

## 2. Verified Technology Stack

| Component | Technology | Version | Purpose |
|---|---|---|---|
| **Language & Runtime** | Python (64-bit) | 3.11.9 | High-performance async runtime |
| **API Framework** | FastAPI | 0.110.1 | Modern, async REST & WebSocket web framework |
| **ASGI Web Server** | Uvicorn | 0.25.0 | Lightning-fast ASGI production server |
| **ORM & Data Access** | SQLAlchemy | 2.0.44 | Type-safe declarative database mapping |
| **Database Driver** | psycopg2-binary | 2.9.11 | High-throughput PostgreSQL C-extension driver |
| **Schema Migrations** | Alembic | 1.20.0 | Versioned, rollback-capable DDL migrations |
| **Validation & DTOs** | Pydantic / Settings | 2.12.4 / 2.15.0 | Strict schema validation and type coercion |
| **Authentication** | PyJWT | 2.10.1 | Stateless HMAC-SHA256 (HS256) JWT access tokens |
| **Password Hashing** | Passlib & Bcrypt | 1.7.4 / 4.1.3 | Irreversible salted Bcrypt password hashing |
| **Machine Learning** | Scikit-Learn | 1.9.0 | Multi-factor provider ranking pipeline |
| **Testing Engine** | Pytest & HTTPX | 9.0.1 / 0.27.0 | Automated unit, database, and integration testing |

---

## 3. Directory Structure

```text
backend/
├── alembic/                         # Database migration environment
│   ├── versions/                    # Versioned migration scripts
│   │   └── 0001_initial_foundation.py # Initial baseline migration (users table)
│   ├── env.py                       # Alembic environment config (reads app.core.config)
│   └── script.py.mako               # Migration template
├── alembic.ini                      # Alembic CLI settings
├── app/
│   ├── api/
│   │   └── v1/
│   │       ├── endpoints/
│   │       │   └── health.py        # Diagnostic health, DB probe & readiness endpoints
│   │       └── api.py               # Aggregated V1 API router
│   ├── core/
│   │   ├── config.py                # Type-safe BaseSettings from .env
│   │   ├── database.py              # SQLAlchemy engine, SessionLocal, get_db dependency
│   │   ├── logging.py               # Structured logging setup
│   │   └── security.py              # Bcrypt hashing & PyJWT token utilities
│   ├── models/
│   │   ├── base.py                  # DeclarativeBase & TimestampMixin
│   │   └── user.py                  # Foundational User entity model
│   ├── schemas/
│   │   ├── common.py                # Generic StandardResponse & ErrorResponse envelopes
│   │   └── health.py                # Diagnostic health probe Pydantic DTOs
│   ├── tests/
│   │   ├── conftest.py              # Pytest fixtures, TestClient & in-memory SQLite DB
│   │   ├── test_config.py           # Configuration tests
│   │   ├── test_database.py         # Entity persistence & query tests
│   │   ├── test_health.py           # API endpoint health tests
│   │   └── test_security.py         # Password hashing & JWT validation tests
│   └── main.py                      # FastAPI application entry point & CORS configuration
├── uploads/                         # Directory for media uploads (ID proofs, problem photos)
├── .env.example                     # Sanitized configuration template
├── .env                             # Local configuration secrets (git-ignored)
├── requirements.txt                 # Python project dependencies
├── run_server.py                    # Server launch CLI script
└── README.md                        # Backend documentation
```

---

## 4. Local Setup & Execution

### 4.1 Prerequisites
- Python 3.11.x installed and accessible via PATH.
- PostgreSQL 18+ running on `localhost:5432`.

### 4.2 Environment Configuration
Copy the template to `.env`:
```cmd
copy .env.example .env
```
Open `.env` and verify the PostgreSQL credentials:
```env
DATABASE_URL=postgresql+psycopg2://postgres:YOUR_PASSWORD@localhost:5432/fixora_db
```

### 4.3 Database Migrations (Alembic)
Apply all pending schema migrations:
```cmd
python -m alembic upgrade head
```
Inspect current database revision:
```cmd
python -m alembic current
```
Review generated static SQL without executing:
```cmd
python -m alembic upgrade head --sql
```

### 4.4 Launching the Backend Server
Start the development server with auto-reload:
```cmd
python run_server.py
```
Or directly using Uvicorn:
```cmd
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

---

## 5. API Documentation & Health Endpoints

Once the server is running, interactive documentation is available at:
- **Interactive Swagger UI:** [http://127.0.0.1:8000/docs](http://127.0.0.1:8000/docs)
- **ReDoc Documentation:** [http://127.0.0.1:8000/redoc](http://127.0.0.1:8000/redoc)
- **OpenAPI Schema (JSON):** [http://127.0.0.1:8000/openapi.json](http://127.0.0.1:8000/openapi.json)

### Core Endpoints

| Method | Endpoint | Description | Expected Status |
|---|---|---|---|
| `GET` | `/` | Platform overview, metadata, and doc links | 200 OK |
| `GET` | `/api/v1/health` | Process liveness probe | 200 OK |
| `GET` | `/api/v1/health/db` | Live database connectivity probe (`SELECT 1`) | 200 OK / 503 Unavailable |
| `GET` | `/api/v1/health/ready` | Deep system readiness probe (DB + storage) | 200 OK / 503 Unavailable |

---

## 6. Running the Test Suite

Execute the automated test suite:
```cmd
python -m pytest app/tests -v
```
All tests execute in an isolated in-memory SQLite database environment, ensuring zero side-effects on the development database.

---

## 7. Troubleshooting

| Error | Root Cause | Solution |
|---|---|---|
| `FATAL: password authentication failed for user "postgres"` | Incorrect password in `DATABASE_URL` | Update `POSTGRES_PASSWORD` in `backend/.env` with your master password. |
| `fe_sendauth: no password supplied` | Missing password parameter in connection string | Ensure `DATABASE_URL` format includes `:password@`. |
| `Port 8000 already in use` | Another process is occupying port 8000 | Find and terminate via `netstat -ano \| findstr :8000` or change `BACKEND_PORT` in `.env`. |
| `Target database does not exist` | Database `fixora_db` has not been created | Connect to PostgreSQL and run `CREATE DATABASE fixora_db;`. |
