#!/usr/bin/env python
"""
FIXORA Backend Development Server Runner.
Launches the FastAPI application using Uvicorn ASGI server with hot reloading.
"""
import uvicorn
from app.core.config import settings

if __name__ == "__main__":
    uvicorn.run(
        "app.main:app",
        host=settings.BACKEND_HOST,
        port=settings.BACKEND_PORT,
        reload=settings.DEBUG,
        log_level="info" if not settings.DEBUG else "debug"
    )
