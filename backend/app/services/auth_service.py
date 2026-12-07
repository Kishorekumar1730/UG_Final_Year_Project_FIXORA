from typing import Optional, Tuple
from fastapi import HTTPException, status
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.logging import logger
from app.core.security import get_password_hash, verify_password, create_access_token
from app.models.user import User, CustomerProfile, ProviderProfile
from app.schemas.auth import (
    CustomerRegisterRequest,
    ProviderRegisterRequest,
    LoginRequest,
    TokenResponse,
)


def register_customer(db: Session, data: CustomerRegisterRequest) -> Tuple[User, TokenResponse]:
    """
    Atomically registers a new customer account, provisioning both the unified User
    record and the linked CustomerProfile within a single transaction.
    """
    # 1. Uniqueness check for email
    if db.query(User).filter(func.lower(User.email) == data.email.lower().strip()).first():
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"An account with email '{data.email}' already exists.",
        )

    # 2. Uniqueness check for phone number
    if db.query(User).filter(User.phone_number == data.phone_number.strip()).first():
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"An account with phone number '{data.phone_number}' already exists.",
        )

    # 3. Provision unified user anchor
    user = User(
        email=data.email.lower().strip(),
        phone_number=data.phone_number.strip(),
        hashed_password=get_password_hash(data.password),
        full_name=data.full_name.strip(),
        role="customer",
        is_active=True,
        is_verified=False,
    )
    db.add(user)
    db.flush()  # Acquire generated user.id

    # 4. Provision 1:1 customer domain profile
    customer_profile = CustomerProfile(
        user_id=user.id,
        preferred_language=data.preferred_language or "en",
        default_address=data.default_address,
        latitude=data.latitude,
        longitude=data.longitude,
        emergency_contact=data.emergency_contact,
    )
    db.add(customer_profile)
    db.commit()
    db.refresh(user)

    # 5. Mint initial JWT access token
    token = create_access_token(
        subject=user.id,
        role=user.role,
        extra_claims={"email": user.email, "full_name": user.full_name},
    )
    token_response = TokenResponse(
        access_token=token,
        token_type="bearer",
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
        role=user.role,
        user_id=user.id,
        email=user.email,
        full_name=user.full_name,
    )

    return user, token_response


def register_provider(db: Session, data: ProviderRegisterRequest) -> Tuple[User, TokenResponse]:
    """
    Atomically registers a new service provider account, provisioning the unified User
    record and the linked ProviderProfile within a single transaction.
    """
    # 1. Uniqueness checks
    if db.query(User).filter(func.lower(User.email) == data.email.lower().strip()).first():
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"An account with email '{data.email}' already exists.",
        )

    if db.query(User).filter(User.phone_number == data.phone_number.strip()).first():
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"An account with phone number '{data.phone_number}' already exists.",
        )

    # 2. Provision unified user anchor
    user = User(
        email=data.email.lower().strip(),
        phone_number=data.phone_number.strip(),
        hashed_password=get_password_hash(data.password),
        full_name=data.full_name.strip(),
        role="service_provider",
        is_active=True,
        is_verified=False,
    )
    db.add(user)
    db.flush()

    # 3. Provision 1:1 service provider operational profile
    provider_profile = ProviderProfile(
        user_id=user.id,
        business_name=data.business_name,
        trade_license_number=data.trade_license_number,
        id_proof_type=data.id_proof_type or "aadhaar",
        id_proof_url=data.id_proof_url,
        experience_years=data.experience_years or 0.0,
        operating_city=data.operating_city or "Chennai",
        service_radius_km=data.service_radius_km or 15.0,
        current_latitude=data.current_latitude,
        current_longitude=data.current_longitude,
        is_online=False,
        verification_status="pending",
        average_rating=5.0,
        completed_jobs_count=0,
    )
    db.add(provider_profile)
    db.commit()
    db.refresh(user)

    # 4. Mint initial JWT access token
    token = create_access_token(
        subject=user.id,
        role=user.role,
        extra_claims={"email": user.email, "full_name": user.full_name},
    )
    token_response = TokenResponse(
        access_token=token,
        token_type="bearer",
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
        role=user.role,
        user_id=user.id,
        email=user.email,
        full_name=user.full_name,
    )

    return user, token_response


def authenticate_user(
    db: Session,
    login_data: LoginRequest,
    expected_role: Optional[str] = None
) -> Tuple[User, TokenResponse]:
    """
    Authenticates a user by email or phone number with Bcrypt verification,
    enforcing portal-specific role checks when expected_role is designated.
    """
    identifier = login_data.username.strip()
    
    # Query by case-insensitive email or direct phone number match
    user = db.query(User).filter(
        (func.lower(User.email) == identifier.lower()) | (User.phone_number == identifier)
    ).first()

    if not user:
        logger.warning(
            f"Authentication failed (401): no user found for identifier='{identifier}'"
        )
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect email/phone number or password.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    if not verify_password(login_data.password, user.hashed_password):
        logger.warning(
            f"Authentication failed (401): password mismatch for user_id={user.id} role='{user.role}'"
        )
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect email/phone number or password.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Account has been suspended or deactivated. Contact support.",
        )

    # Enforce role consistency for app-specific logins
    if expected_role and user.role != expected_role:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"This account is registered as '{user.role}' and cannot log in via the '{expected_role}' portal.",
        )

    # Mint JWT access token
    token = create_access_token(
        subject=user.id,
        role=user.role,
        extra_claims={"email": user.email, "full_name": user.full_name},
    )
    token_response = TokenResponse(
        access_token=token,
        token_type="bearer",
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
        role=user.role,
        user_id=user.id,
        email=user.email,
        full_name=user.full_name,
    )

    return user, token_response
