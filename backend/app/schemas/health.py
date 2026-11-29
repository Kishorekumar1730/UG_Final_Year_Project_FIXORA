from datetime import datetime
from typing import Dict, Any, Optional
from pydantic import BaseModel, Field


class HealthResponse(BaseModel):
    """Diagnostic response for basic backend process health."""
    status: str = Field(default="healthy", description="Overall health state")
    environment: str = Field(description="Active runtime environment")
    project: str = Field(description="Project name and title")
    version: str = Field(description="Backend application version")
    timestamp: datetime = Field(description="UTC timestamp of the probe response")


class DatabaseHealthResponse(BaseModel):
    """Diagnostic response for live database connectivity probe."""
    connected: bool = Field(description="True if database probe succeeded")
    status: str = Field(description="healthy or unhealthy")
    database_dialect: str = Field(description="SQLAlchemy database dialect (postgresql, sqlite)")
    server_version: Optional[str] = Field(default=None, description="Database server release banner")
    latency_ms: float = Field(description="Round-trip query latency in milliseconds")
    error: Optional[str] = Field(default=None, description="Diagnostic error message if probe failed")


class ServiceStatus(BaseModel):
    """Component status within readiness assessment."""
    status: str
    details: Optional[Dict[str, Any]] = None


class ReadinessResponse(BaseModel):
    """Deep readiness probe for orchestrators and client bootstrapping."""
    ready: bool = Field(description="True if all critical foundational dependencies are ready")
    services: Dict[str, Any] = Field(description="Status of individual subcomponents")
    timestamp: datetime = Field(description="UTC probe timestamp")
