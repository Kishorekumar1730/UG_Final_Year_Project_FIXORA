import os
from datetime import datetime, timezone
from fastapi import APIRouter, status, Response
from app.core.config import settings
from app.core.database import check_database_connection
from app.schemas.health import HealthResponse, DatabaseHealthResponse, ReadinessResponse

router = APIRouter()


@router.get(
    "/health",
    response_model=HealthResponse,
    status_code=status.HTTP_200_OK,
    summary="Process Health Probe",
    description="Verifies that the backend process is actively executing and processing HTTP requests."
)
def get_health() -> HealthResponse:
    """Basic health probe endpoint returning active environment and server timestamp."""
    return HealthResponse(
        status="healthy",
        environment=settings.ENVIRONMENT,
        project=settings.PROJECT_NAME,
        version="1.0.0",
        timestamp=datetime.now(timezone.utc)
    )


@router.get(
    "/health/db",
    response_model=DatabaseHealthResponse,
    summary="Live Database Connectivity Probe",
    description="Executes a live query against the configured database engine and reports latency and health.",
    responses={
        200: {"description": "Database is connected and healthy"},
        503: {"description": "Database connection probe failed"}
    }
)
def get_database_health(response: Response) -> DatabaseHealthResponse:
    """
    Real database health probe. Executes a low-level SELECT 1 query via SQLAlchemy engine.
    Returns HTTP 200 on success, or HTTP 503 Service Unavailable if the database is unreachable.
    """
    db_status = check_database_connection()
    if not db_status.get("connected", False):
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
        
    return DatabaseHealthResponse(
        connected=db_status.get("connected", False),
        status=db_status.get("status", "unhealthy"),
        database_dialect=db_status.get("database_dialect", "unknown"),
        server_version=db_status.get("server_version"),
        latency_ms=db_status.get("latency_ms", 0.0),
        error=db_status.get("error")
    )


@router.get(
    "/health/ready",
    response_model=ReadinessResponse,
    summary="System Readiness Probe",
    description="Deep diagnostic probe assessing readiness of all critical subcomponents."
)
def get_readiness(response: Response) -> ReadinessResponse:
    """
    Evaluates backend runtime, live database connectivity, and filesystem upload paths.
    """
    db_check = check_database_connection()
    uploads_ready = os.path.exists(settings.STATIC_UPLOADS_DIR)
    ml_ready = os.path.exists(settings.ML_MODEL_PATH)

    is_ready = db_check.get("connected", False) and uploads_ready
    if not is_ready:
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE

    services = {
        "api_gateway": {
            "status": "ready",
            "environment": settings.ENVIRONMENT,
        },
        "configuration": {
            "status": "loaded",
            "environment": settings.ENVIRONMENT,
            "api_prefix": settings.API_V1_PREFIX,
        },
        "database": {
            "status": "ready" if db_check.get("connected") else "unready",
            "dialect": db_check.get("database_dialect"),
            "latency_ms": db_check.get("latency_ms"),
        },
        "storage": {
            "status": "ready" if uploads_ready else "unready",
            "path": os.path.basename(settings.STATIC_UPLOADS_DIR) or "uploads",
        },
        "ml_artifact": {
            "status": "ready" if ml_ready else "missing",
            "artifact": os.path.basename(settings.ML_MODEL_PATH),
        },
    }
    
    return ReadinessResponse(
        ready=is_ready,
        services=services,
        timestamp=datetime.now(timezone.utc)
    )
