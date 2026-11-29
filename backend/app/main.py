import time
from contextlib import asynccontextmanager
from typing import AsyncGenerator
from fastapi import FastAPI, Request, status
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from app.core.config import settings
from app.core.logging import logger
from app.api.v1.api import api_router


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator[None, None]:
    """
    Application lifespan context manager.
    Executes startup initialization and graceful shutdown cleanup.
    """
    logger.info(f"=== Starting {settings.PROJECT_NAME} ===")
    logger.info(f"Environment: {settings.ENVIRONMENT} | Debug: {settings.DEBUG}")
    logger.info(f"API Prefix: {settings.API_V1_PREFIX}")
    logger.info(f"Allowed CORS Origins: {settings.BACKEND_CORS_ORIGINS}")
    yield
    logger.info(f"=== Shutting down {settings.PROJECT_NAME} ===")


app = FastAPI(
    title=settings.PROJECT_NAME,
    description=(
        "FIXORA Academic Final Year Project — Unified Backend API Engine.\n\n"
        "Provides foundational REST APIs, real-time WebSockets, PostgreSQL relational persistence, "
        "and Scikit-Learn multi-factor matching for Customer and Provider mobile clients."
    ),
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
    openapi_url="/openapi.json",
    lifespan=lifespan
)

# Configure Cross-Origin Resource Sharing (CORS) for Flutter Web, Emulator, and Localhost
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.BACKEND_CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.middleware("http")
async def add_process_time_header(request: Request, call_next):
    """Logs incoming requests and appends execution latency headers."""
    start_time = time.time()
    response = await call_next(request)
    process_time = time.time() - start_time
    response.headers["X-Process-Time-Sec"] = f"{process_time:.4f}"
    return response


@app.exception_handler(RequestValidationError)
async def validation_exception_handler(request: Request, exc: RequestValidationError):
    """Transforms Pydantic validation errors into a standardized JSON response."""
    logger.warning(f"Request validation failure on {request.url.path}: {exc.errors()}")
    return JSONResponse(
        status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
        content={
            "success": False,
            "error_code": "VALIDATION_ERROR",
            "message": "Input validation failed on one or more request parameters.",
            "details": exc.errors()
        }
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
