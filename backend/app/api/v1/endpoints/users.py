from fastapi import APIRouter, Depends, status, HTTPException
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.dependencies import get_current_user, require_customer, require_provider
from app.models.user import User
from app.schemas.user import (
    UserResponse,
    CustomerProfileResponse,
    CustomerProfileUpdateRequest,
    ProviderProfileResponse,
    ProviderProfileUpdateRequest,
)
from app.schemas.common import StandardResponse
from app.services.user_service import (
    get_user_by_id,
    get_customer_profile,
    update_customer_profile,
    get_provider_profile,
    update_provider_profile,
)

router = APIRouter(prefix="/users")


@router.get(
    "/customer/profile",
    response_model=StandardResponse[CustomerProfileResponse],
    summary="Get customer profile details",
    description="Returns domain profile attributes for the authenticated customer.",
)
def read_customer_profile(
    current_user: User = Depends(require_customer),
    db: Session = Depends(get_db),
):
    profile = get_customer_profile(db, current_user.id)
    return StandardResponse(
        success=True,
        message="Customer profile retrieved successfully.",
        data=CustomerProfileResponse.model_validate(profile),
    )


@router.put(
    "/customer/profile",
    response_model=StandardResponse[UserResponse],
    summary="Update customer profile details",
    description="Updates personal details, preferred language, default address, and coordinates.",
)
def update_customer_profile_endpoint(
    payload: CustomerProfileUpdateRequest,
    current_user: User = Depends(require_customer),
    db: Session = Depends(get_db),
):
    updated_user = update_customer_profile(db, current_user, payload)
    return StandardResponse(
        success=True,
        message="Customer profile updated successfully.",
        data=UserResponse.model_validate(updated_user),
    )


@router.get(
    "/provider/profile",
    response_model=StandardResponse[ProviderProfileResponse],
    summary="Get service provider operational profile",
    description="Returns credentials, online availability, coverage radius, and rating for the provider.",
)
def read_provider_profile(
    current_user: User = Depends(require_provider),
    db: Session = Depends(get_db),
):
    profile = get_provider_profile(db, current_user.id)
    return StandardResponse(
        success=True,
        message="Provider profile retrieved successfully.",
        data=ProviderProfileResponse.model_validate(profile),
    )


@router.put(
    "/provider/profile",
    response_model=StandardResponse[UserResponse],
    summary="Update service provider profile details",
    description="Updates operational radius, city, trade license, online/offline status, or current coordinates.",
)
def update_provider_profile_endpoint(
    payload: ProviderProfileUpdateRequest,
    current_user: User = Depends(require_provider),
    db: Session = Depends(get_db),
):
    updated_user = update_provider_profile(db, current_user, payload)
    return StandardResponse(
        success=True,
        message="Provider profile updated successfully.",
        data=UserResponse.model_validate(updated_user),
    )


@router.get(
    "/me",
    response_model=StandardResponse[UserResponse],
    summary="Get current user details",
    description="Returns current authenticated user details and domain profiles.",
)
def read_current_user_profile(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    user = get_user_by_id(db, current_user.id)
    return StandardResponse(
        success=True,
        message="Current user profile retrieved successfully.",
        data=UserResponse.model_validate(user),
    )


@router.put(
    "/me",
    response_model=StandardResponse[UserResponse],
    summary="Update current authenticated user details",
    description="Updates user profile based on active role (customer or provider).",
)
def update_current_user_profile(
    payload: CustomerProfileUpdateRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if current_user.role in ("service_provider", "provider"):
        prov_payload = ProviderProfileUpdateRequest(
            full_name=payload.full_name,
            phone_number=payload.phone_number,
        )
        updated_user = update_provider_profile(db, current_user, prov_payload)
    else:
        updated_user = update_customer_profile(db, current_user, payload)
    return StandardResponse(
        success=True,
        message="Current user profile updated successfully.",
        data=UserResponse.model_validate(updated_user),
    )


@router.get(
    "/{user_id}",
    response_model=StandardResponse[UserResponse],
    summary="Get user details by ID",
    description="Access user details; users can view their own profile, administrators can view any profile.",
)
def read_user_by_id(
    user_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if current_user.id != user_id and current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Access forbidden: You can only access your own profile details.",
        )
    user = get_user_by_id(db, user_id)
    return StandardResponse(
        success=True,
        message="User details retrieved successfully.",
        data=UserResponse.model_validate(user),
    )
