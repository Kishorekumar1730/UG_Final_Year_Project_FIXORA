from typing import Optional
from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from app.models.user import User, CustomerProfile, ProviderProfile
from app.schemas.user import CustomerProfileUpdateRequest, ProviderProfileUpdateRequest


def get_user_by_id(db: Session, user_id: int) -> User:
    """Retrieves a user by primary key ID or raises 404."""
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"User with ID {user_id} was not found.",
        )
    return user


def get_customer_profile(db: Session, user_id: int) -> CustomerProfile:
    """Retrieves customer-specific profile for a given user anchor."""
    profile = db.query(CustomerProfile).filter(CustomerProfile.user_id == user_id).first()
    if not profile:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Customer profile not found for this account.",
        )
    return profile


def update_customer_profile(
    db: Session,
    user: User,
    data: CustomerProfileUpdateRequest,
) -> User:
    """Updates user information and linked customer profile."""
    # Update user-level attributes if provided
    if data.full_name is not None:
        user.full_name = data.full_name.strip()

    if data.phone_number is not None:
        cleaned_phone = data.phone_number.strip()
        if cleaned_phone != user.phone_number:
            existing = db.query(User).filter(User.phone_number == cleaned_phone).first()
            if existing:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Phone number is already associated with another account.",
                )
            user.phone_number = cleaned_phone

    # Ensure profile exists or provision one
    profile = user.customer_profile
    if not profile:
        profile = CustomerProfile(user_id=user.id)
        db.add(profile)
        db.flush()

    # Update profile fields
    if data.preferred_language is not None:
        profile.preferred_language = data.preferred_language
    if data.default_address is not None:
        profile.default_address = data.default_address
    if data.latitude is not None:
        profile.latitude = data.latitude
    if data.longitude is not None:
        profile.longitude = data.longitude
    if data.emergency_contact is not None:
        profile.emergency_contact = data.emergency_contact

    db.commit()
    db.refresh(user)
    return user


def get_provider_profile(db: Session, user_id: int) -> ProviderProfile:
    """Retrieves provider-specific profile for a given user anchor."""
    profile = db.query(ProviderProfile).filter(ProviderProfile.user_id == user_id).first()
    if not profile:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Provider profile not found for this account.",
        )
    return profile


def update_provider_profile(
    db: Session,
    user: User,
    data: ProviderProfileUpdateRequest,
) -> User:
    """Updates provider operational details, online status, and location coordinates."""
    # Update user-level attributes if provided
    if data.full_name is not None:
        user.full_name = data.full_name.strip()

    if data.phone_number is not None:
        cleaned_phone = data.phone_number.strip()
        if cleaned_phone != user.phone_number:
            existing = db.query(User).filter(User.phone_number == cleaned_phone).first()
            if existing:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Phone number is already associated with another account.",
                )
            user.phone_number = cleaned_phone

    # Ensure provider profile exists
    profile = user.provider_profile
    if not profile:
        profile = ProviderProfile(user_id=user.id)
        db.add(profile)
        db.flush()

    # Update provider fields
    if data.business_name is not None:
        profile.business_name = data.business_name
    if data.trade_license_number is not None:
        profile.trade_license_number = data.trade_license_number
    if data.experience_years is not None:
        profile.experience_years = data.experience_years
    if data.operating_city is not None:
        profile.operating_city = data.operating_city
    if data.service_radius_km is not None:
        profile.service_radius_km = data.service_radius_km
    if data.current_latitude is not None:
        profile.current_latitude = data.current_latitude
    if data.current_longitude is not None:
        profile.current_longitude = data.current_longitude
    if data.is_online is not None:
        profile.is_online = data.is_online

    db.commit()
    db.refresh(user)
    return user
