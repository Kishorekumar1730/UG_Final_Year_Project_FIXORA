from fastapi import APIRouter
from app.api.v1.endpoints import (
    health,
    auth,
    users,
    services,
    bookings,
    provider_fulfillment,
    matching,
    notifications,
    realtime,
)

api_router = APIRouter()

# Register core health & diagnostic endpoints
api_router.include_router(health.router, tags=["Health & Diagnostics"])

# Register Module 1: User & Access Management endpoints
api_router.include_router(auth.router, tags=["Module 1: Authentication & Authorization"])
api_router.include_router(users.router, tags=["Module 1: User Management & Profiles"])

# Register Module 2: Service Discovery & Booking endpoints
api_router.include_router(services.router, tags=["Module 2: Service Discovery & Catalogue"])
api_router.include_router(bookings.router, tags=["Module 2: Booking Management"])

# Register Module 3: Provider Operations & Fulfilment endpoints
api_router.include_router(provider_fulfillment.router, prefix="/provider", tags=["Module 3: Provider Operations & Fulfilment"])

# Register Module 4: AI/ML & Provider Matching endpoints
api_router.include_router(matching.router, prefix="/matching", tags=["Module 4: AI/ML & Provider Matching"])

# Register Real-Time Sync & Persistent Notification endpoints
api_router.include_router(notifications.router, tags=["Notifications & Device Tokens"])
api_router.include_router(realtime.router, tags=["Real-Time WebSocket Sync"])
