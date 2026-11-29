"""Pydantic validation schemas and data transfer objects."""
from app.schemas.health import HealthResponse, DatabaseHealthResponse, ReadinessResponse
from app.schemas.common import StandardResponse, ErrorResponse
from app.schemas.auth import (
    CustomerRegisterRequest,
    ProviderRegisterRequest,
    LoginRequest,
    TokenResponse,
    TokenPayload,
)
from app.schemas.user import (
    CustomerProfileResponse,
    CustomerProfileUpdateRequest,
    ProviderProfileResponse,
    ProviderProfileUpdateRequest,
    UserResponse,
)
from app.schemas.service import (
    ServiceItemResponse,
    ServiceCategoryResponse,
    ServiceDetailResponse,
)
from app.schemas.booking import (
    BookingCreateRequest,
    BookingResponse,
    BookingStatusHistoryResponse,
    BookingCancelRequest,
)
from app.schemas.provider_fulfillment import (
    ProviderAvailabilityUpdate,
    ProviderServiceAreaUpdate,
    ProviderStatusUpdateRequest,
    ProviderJobDeclineRequest,
    ProviderJobCompleteRequest,
    ProviderAssignmentResponse,
    ProviderJobItemResponse,
    ProviderDashboardResponse,
)
from app.schemas.matching import (
    MatchingRequestCreate,
    MatchFactorBreakdown,
    MatchedCandidateResponse,
    MatchingResponse,
    DispatchMatchRequest,
    DispatchMatchResponse,
)

__all__ = [
    "HealthResponse",
    "DatabaseHealthResponse",
    "ReadinessResponse",
    "StandardResponse",
    "ErrorResponse",
    "CustomerRegisterRequest",
    "ProviderRegisterRequest",
    "LoginRequest",
    "TokenResponse",
    "TokenPayload",
    "CustomerProfileResponse",
    "CustomerProfileUpdateRequest",
    "ProviderProfileResponse",
    "ProviderProfileUpdateRequest",
    "UserResponse",
    "ServiceItemResponse",
    "ServiceCategoryResponse",
    "ServiceDetailResponse",
    "BookingCreateRequest",
    "BookingResponse",
    "BookingStatusHistoryResponse",
    "BookingCancelRequest",
    "ProviderAvailabilityUpdate",
    "ProviderServiceAreaUpdate",
    "ProviderStatusUpdateRequest",
    "ProviderJobDeclineRequest",
    "ProviderJobCompleteRequest",
    "ProviderAssignmentResponse",
    "ProviderJobItemResponse",
    "ProviderDashboardResponse",
    "MatchingRequestCreate",
    "MatchFactorBreakdown",
    "MatchedCandidateResponse",
    "MatchingResponse",
    "DispatchMatchRequest",
    "DispatchMatchResponse",
]
