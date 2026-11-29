from fastapi import APIRouter, Depends, status
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User
from app.schemas.auth import (
    CustomerRegisterRequest,
    ProviderRegisterRequest,
    LoginRequest,
    TokenResponse,
)
from app.schemas.user import UserResponse
from app.schemas.common import StandardResponse
from app.services.auth_service import (
    register_customer,
    register_provider,
    authenticate_user,
)

router = APIRouter(prefix="/auth")


@router.post(
    "/customer/register",
    response_model=StandardResponse[TokenResponse],
    status_code=status.HTTP_201_CREATED,
    summary="Register a new customer account",
    description="Provisions a unified User record and linked CustomerProfile with Bcrypt password hashing.",
)
def customer_register(
    payload: CustomerRegisterRequest,
    db: Session = Depends(get_db),
):
    user, token_resp = register_customer(db, payload)
    return StandardResponse(
        success=True,
        message="Customer registration successful.",
        data=token_resp,
    )


@router.post(
    "/customer/login",
    response_model=StandardResponse[TokenResponse],
    summary="Authenticate a customer account",
    description="Verifies customer credentials against Bcrypt hash and issues a signed JWT token.",
)
def customer_login(
    payload: LoginRequest,
    db: Session = Depends(get_db),
):
    user, token_resp = authenticate_user(db, payload, expected_role="customer")
    return StandardResponse(
        success=True,
        message="Customer authentication successful.",
        data=token_resp,
    )


@router.post(
    "/provider/register",
    response_model=StandardResponse[TokenResponse],
    status_code=status.HTTP_201_CREATED,
    summary="Register a new service provider account",
    description="Provisions a unified User record and linked ProviderProfile with operational parameters.",
)
def provider_register(
    payload: ProviderRegisterRequest,
    db: Session = Depends(get_db),
):
    user, token_resp = register_provider(db, payload)
    return StandardResponse(
        success=True,
        message="Service provider registration successful.",
        data=token_resp,
    )


@router.post(
    "/provider/login",
    response_model=StandardResponse[TokenResponse],
    summary="Authenticate a service provider account",
    description="Verifies provider credentials against Bcrypt hash and issues a signed JWT token.",
)
def provider_login(
    payload: LoginRequest,
    db: Session = Depends(get_db),
):
    user, token_resp = authenticate_user(db, payload, expected_role="service_provider")
    return StandardResponse(
        success=True,
        message="Service provider authentication successful.",
        data=token_resp,
    )


@router.post(
    "/login",
    response_model=StandardResponse[TokenResponse],
    summary="Unified cross-role authentication",
    description="Authenticates any active user (Customer, Provider, or Admin) and returns role-scoped JWT.",
)
def unified_login(
    payload: LoginRequest,
    db: Session = Depends(get_db),
):
    user, token_resp = authenticate_user(db, payload, expected_role=None)
    return StandardResponse(
        success=True,
        message=f"Authentication successful for role '{user.role}'.",
        data=token_resp,
    )


@router.post(
    "/token",
    response_model=TokenResponse,
    summary="OAuth2 compatible token login for Swagger UI",
    description="Complies with RFC 6749 OAuth2 Password flow for automated interactive documentation.",
)
def swagger_oauth2_token(
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: Session = Depends(get_db),
):
    login_req = LoginRequest(username=form_data.username, password=form_data.password)
    user, token_resp = authenticate_user(db, login_req, expected_role=None)
    return token_resp


@router.get(
    "/me",
    response_model=StandardResponse[UserResponse],
    summary="Retrieve current authenticated user context",
    description="Resolves active identity and linked domain profile (Customer or Provider) from JWT claims.",
)
def get_current_user_profile(
    current_user: User = Depends(get_current_user),
):
    return StandardResponse(
        success=True,
        message="Current user identity retrieved successfully.",
        data=UserResponse.model_validate(current_user),
    )
