from fastapi import APIRouter
from app.api.v1.endpoints import health, auth, users

api_router = APIRouter()

# Register core health & diagnostic endpoints
api_router.include_router(health.router, tags=["Health & Diagnostics"])

# Register Module 1: User & Access Management endpoints
api_router.include_router(auth.router, tags=["Module 1: Authentication & Authorization"])
api_router.include_router(users.router, tags=["Module 1: User Management & Profiles"])
