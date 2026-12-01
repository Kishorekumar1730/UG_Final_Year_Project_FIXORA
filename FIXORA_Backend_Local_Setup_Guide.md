# FIXORA Backend Local Setup & Execution Guide

**Target Component:** `backend/` (Python FastAPI + Uvicorn ASGI)  
**Verified Platform:** Windows 11 (x64) | Python `3.11.9` | Workspace Root: `d:\Final_Year_Project_Build`

---

## 1. Prerequisites

| Requirement | Verified Status in Workspace | Notes |
|---|---|---|
| **Python Runtime** | Verified (`Python 3.11.9`, 64-bit) | Requires Python `3.10+` / `3.11.x` |
| **pip Package Manager** | Verified (`pip`) | Used to install `backend/requirements.txt` |
| **PostgreSQL Database Server** | Running on port `5432` | `psycopg2-binary 2.9.11` installed; local dev `.env` currently uses SQLite `fixora.db` until Database Architecture Phase credentials are set |
| **Port `8000` Availability** | Verified free when backend stopped | Bound by FastAPI/Uvicorn during runtime |

---

## 2. Installation (One Command at a Time)

Run each command from `d:\Final_Year_Project_Build\backend`:

1. Navigate to the backend directory:
   ```powershell
   cd d:\Final_Year_Project_Build\backend
   ```
2. *(Optional if not using global Python 3.11)* Create and activate a virtual environment:
   ```powershell
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   ```
3. Install pinned requirements:
   ```powershell
   pip install -r requirements.txt
   ```
4. Verify key runtimes are importable:
   ```powershell
   python -c "import fastapi, uvicorn, sqlalchemy, alembic, pydantic_settings, jwt, passlib, sklearn; print('Backend dependencies OK')"
   ```

---

## 3. Configuration (Placeholders Only)

Copy [backend/.env.example](file:///d:/Final_Year_Project_Build/backend/.env.example) to `backend/.env` if setting up a clean machine:

```powershell
cd d:\Final_Year_Project_Build\backend
Copy-Item .env.example .env
```

Edit `backend/.env` and replace placeholder secrets:

| Variable | Description | Example / Placeholder Value |
|---|---|---|
| `ENVIRONMENT` | Runtime profile (`development`, `staging`, `production`, `test`) | `development` |
| `PROJECT_NAME` | Service title shown in OpenAPI & `/` | `"FIXORA Academic Platform"` |
| `API_V1_PREFIX` | Versioned route prefix | `"/api/v1"` |
| `BACKEND_HOST` | Bind host (`0.0.0.0` exposes localhost & emulator `10.0.2.2`) | `"0.0.0.0"` |
| `BACKEND_PORT` | HTTP port | `8000` |
| `DEBUG` | Enables verbose error details & SQL logging in local dev (`False` required in production) | `True` |
| `DATABASE_URL` | Active SQLAlchemy connection URI | `postgresql+psycopg2://postgres:YOUR_POSTGRES_PASSWORD_HERE@localhost:5432/fixora_db` *(or `sqlite:///D:/Final_Year_Project_Build/backend/fixora.db` for offline local dev)* |
| `TEST_DATABASE_URL` | Isolated test DB URI | `sqlite:///./test_fixora.db` |
| `JWT_SECRET_KEY` | HS256 signing secret (`>= 32` chars, generate with `openssl rand -hex 32`) | `CHANGE_ME_GENERATE_STRONG_RANDOM_SECRET` |
| `JWT_ALGORITHM` | JWT signature algorithm | `HS256` |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | Token lifetime in minutes | `1440` |
| `BACKEND_CORS_ORIGINS` | Allowed CORS origins JSON list or CSV | `["http://localhost","http://localhost:3000","http://localhost:8080","http://127.0.0.1","http://10.0.2.2:8000"]` |
| `RATE_LIMIT_ENABLED` | Enables sliding-window rate limiting | `True` |
| `RATE_LIMIT_REQUESTS_PER_MINUTE` | Max requests per IP per 60s window | `240` |
| `STATIC_UPLOADS_DIR` | Local upload storage path | `"D:/Final_Year_Project_Build/backend/uploads"` |
| `ML_MODEL_PATH` | Scikit-Learn trained model artifact path | `"D:/Final_Year_Project_Build/ml/models/matching_model.joblib"` |

> **Never commit `backend/.env` or expose real `JWT_SECRET_KEY` / database passwords in Git, logs, screenshots, or reports.**

---

## 4. Startup Procedure

From `d:\Final_Year_Project_Build\backend`:

```powershell
python run_server.py
```

Expected local URLs:
- **Host / Browser:** `http://127.0.0.1:8000`
- **Swagger UI (dev/staging only):** `http://localhost:8000/docs`
- **Android Emulator Loopback (`fixora-main` / `fixoraexpert-main`):** `http://10.0.2.2:8000`

*(Alternative direct Uvicorn invocation from `d:\Final_Year_Project_Build\backend`: `python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload --app-dir .`)*

---

## 5. Verification Procedure

In a second terminal (while the server is running):

```powershell
Invoke-RestMethod http://127.0.0.1:8000/api/v1/health
Invoke-RestMethod http://127.0.0.1:8000/api/v1/health/db
Invoke-RestMethod http://127.0.0.1:8000/api/v1/health/ready
```

And run the automated backend suite from `d:\Final_Year_Project_Build\backend`:

```powershell
pytest -v
```

---

## 6. Shutdown Procedure

Press `Ctrl + C` once in the terminal running `python run_server.py` so Uvicorn executes the FastAPI `lifespan` shutdown hook cleanly (`=== Shutting down FIXORA Academic Platform ===`). Verify port `8000` is released:

```powershell
Get-NetTCPConnection -LocalPort 8000 -ErrorAction SilentlyContinue
```

---

## 7. Troubleshooting

- **Port `8000` already in use:** Identify the owning PID with `Get-NetTCPConnection -LocalPort 8000` and terminate the stale Python/Uvicorn process (`Stop-Process -Id <PID>`) or update `BACKEND_PORT` in `.env`.
- **Runtime / Python version mismatch:** Run `python --version` and ensure Python `3.11.x` is active before `pip install -r requirements.txt`.
- **Missing dependencies (`ModuleNotFoundError`):** Run `pip install -r requirements.txt` inside `backend/`, and start via `python run_server.py` (which injects `BACKEND_DIR` into `sys.path` and `PYTHONPATH` for Windows reload workers).
- **Missing or invalid configuration (`ValidationError` on boot):** Ensure `backend/.env` exists and `ENVIRONMENT` (`development`/`staging`/`production`/`test`), `API_V1_PREFIX` (starts with `/`), and `BACKEND_PORT` (`1..65535`) are valid. In `staging`/`production`, non-default `JWT_SECRET_KEY` (>= 32 chars) and `DEBUG=False` (production) are strictly enforced.
- **Database `/health/db` returns `503 Service Unavailable`:** Check PostgreSQL service status (`postgresql-x64-18`) and `DATABASE_URL` credentials in `backend/.env`, or confirm `backend/fixora.db` is accessible.
- **Android Emulator cannot connect to `localhost:8000`:** Emulator traffic must target `http://10.0.2.2:8000/api/v1` (the default in both mobile REST clients when `--dart-define=FIXORA_API_URL` is omitted).
