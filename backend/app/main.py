import asyncio
import os
import time
from contextlib import asynccontextmanager
from typing import AsyncGenerator
from fastapi import FastAPI, Request, status
from fastapi.encoders import jsonable_encoder
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from app.core.config import settings
from app.core.logging import logger
from app.core.security_middleware import (
    SlidingWindowRateLimiter,
    apply_security_headers,
    build_rate_limit_response,
    is_rate_limit_exempt,
    resolve_request_id,
)
from app.api.v1.api import api_router

rate_limiter = SlidingWindowRateLimiter(
    max_requests=settings.RATE_LIMIT_REQUESTS_PER_MINUTE,
    window_seconds=60,
)


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator[None, None]:
    """
    Application lifespan context manager.
    Executes startup initialization and graceful shutdown cleanup.
    """
    os.makedirs(settings.STATIC_UPLOADS_DIR, exist_ok=True)
    ml_present = os.path.exists(settings.ML_MODEL_PATH)
    try:
        from app.services.realtime_service import realtime_manager
        from app.core.database import engine
        from app.models import Base

        realtime_manager.set_event_loop(asyncio.get_running_loop())
        Base.metadata.create_all(bind=engine)
    except Exception as exc:
        logger.warning(f"Startup DB/Realtime init note: {exc}")

    logger.info(f"=== Starting {settings.PROJECT_NAME} ===")
    logger.info(
        f"Environment: {settings.ENVIRONMENT} | Debug: {settings.DEBUG} | DB Dialect: {settings.database_dialect}"
    )
    logger.info(
        f"API Prefix: {settings.API_V1_PREFIX} | Rate Limit: "
        f"{'enabled' if settings.RATE_LIMIT_ENABLED else 'disabled'} "
        f"({settings.RATE_LIMIT_REQUESTS_PER_MINUTE}/min)"
    )
    logger.info(f"Allowed CORS Origins: {settings.BACKEND_CORS_ORIGINS}")
    logger.info(f"ML Model Artifact Ready: {ml_present}")
    yield
    logger.info(f"=== Shutting down {settings.PROJECT_NAME} ===")


_expose_docs = settings.DEBUG or settings.ENVIRONMENT != "production"

app = FastAPI(
    title=settings.PROJECT_NAME,
    description=(
        "FIXORA Academic Final Year Project — Unified Backend API Engine.\n\n"
        "Provides foundational REST APIs, real-time WebSockets, relational persistence, "
        "and Scikit-Learn multi-factor matching for Customer and Provider mobile clients."
    ),
    version="1.0.0",
    docs_url="/docs" if _expose_docs else None,
    redoc_url="/redoc" if _expose_docs else None,
    openapi_url="/openapi.json" if _expose_docs else None,
    lifespan=lifespan,
)

# Configure Cross-Origin Resource Sharing (CORS) for Flutter Web, Emulator, and Localhost
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.BACKEND_CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type", "Accept", "X-Request-ID"],
)


@app.middleware("http")
async def security_and_observability_middleware(request: Request, call_next):
    """Applies rate limiting, request ID correlation, security headers, and safe access logs."""
    request_id = resolve_request_id(request)
    if settings.RATE_LIMIT_ENABLED and not is_rate_limit_exempt(request.url.path):
        client_host = request.client.host if request.client else "unknown"
        allowed, remaining, retry_after = rate_limiter.check(client_host)
        if not allowed:
            logger.warning(
                f"Rate limit exceeded for {client_host} on {request.method} {request.url.path} [req={request_id}]"
            )
            return build_rate_limit_response(request_id, retry_after)
    else:
        remaining = None

    start_time = time.time()
    response = await call_next(request)
    process_time = time.time() - start_time

    response.headers["X-Process-Time-Sec"] = f"{process_time:.4f}"
    if remaining is not None:
        response.headers["X-RateLimit-Remaining"] = str(remaining)
    apply_security_headers(response, request.url.path, request_id)
    logger.info(
        f"{request.method} {request.url.path} -> {response.status_code} ({process_time * 1000:.1f}ms) [req={request_id}]"
    )
    return response


@app.exception_handler(RequestValidationError)
async def validation_exception_handler(request: Request, exc: RequestValidationError):
    """Transforms Pydantic validation errors into a standardized JSON response."""
    sanitized_errors = jsonable_encoder(
        exc.errors(),
        custom_encoder={Exception: lambda err: str(err)},
    )
    logger.warning(f"Request validation failure on {request.url.path}: {sanitized_errors}")
    return JSONResponse(
        status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
        content={
            "success": False,
            "error_code": "VALIDATION_ERROR",
            "message": "Input validation failed on one or more request parameters.",
            "details": sanitized_errors,
        },
    )


@app.exception_handler(Exception)
async def generic_exception_handler(request: Request, exc: Exception):
    """Catches unhandled server exceptions and sanitizes output to prevent information leakage."""
    logger.error(f"Unhandled exception processing {request.method} {request.url.path}: {str(exc)}", exc_info=True)
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={
            "success": False,
            "error_code": "INTERNAL_SERVER_ERROR",
            "message": "An internal server error occurred while processing the request.",
            "details": str(exc) if settings.DEBUG else None
        }
    )


# Mount API V1 router hierarchy
app.include_router(api_router, prefix=settings.API_V1_PREFIX)


@app.get("/", tags=["Root"])
def root_summary():
    """Root entry point providing platform metadata and navigation links."""
    return {
        "project": settings.PROJECT_NAME,
        "academic_institution": "Mahendra Institute of Technology",
        "milestone": "Review 4 — Backend Infrastructure Foundation",
        "version": "1.0.0",
        "status": "operational",
        "documentation": {
            "swagger_ui": "/docs",
            "redoc": "/redoc",
            "openapi_json": "/openapi.json"
        },
        "endpoints": {
            "health": f"{settings.API_V1_PREFIX}/health",
            "database_health": f"{settings.API_V1_PREFIX}/health/db",
            "readiness": f"{settings.API_V1_PREFIX}/health/ready"
        }
    }
