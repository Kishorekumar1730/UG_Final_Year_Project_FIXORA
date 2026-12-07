import os
import time
import math
from typing import List, Optional, Tuple, Dict, Any
from decimal import Decimal
from datetime import datetime, timezone
from fastapi import HTTPException, status
from sqlalchemy.orm import Session, joinedload
from sqlalchemy import func

import joblib
import numpy as np
import pandas as pd

from app.core.config import settings
from app.core.logging import logger
from app.models.user import User, ProviderProfile
from app.models.service import ServiceItem, ServiceCategory
from app.models.booking import Booking, BookingStatusHistory
from app.models.provider import ProviderCapability, ProviderAssignment
from app.models.matching import MatchingRequest, MatchingResult
from app.schemas.matching import (
    MatchingRequestCreate,
    MatchFactorBreakdown,
    MatchedCandidateResponse,
    MatchingResponse,
    DispatchMatchRequest,
    DispatchMatchResponse,
)
from app.services.provider_fulfillment_service import calculate_haversine_distance


class MatchingEngineService:
    """
    Intelligent Provider Matching Engine implementing two-stage hybrid dispatch:
    Stage 1: Hard Geofence & Trade Qualification Filtering (SQL & Spatial Haversine)
    Stage 2: Machine Learning Multi-Factor Ranking & Explainable Scoring (Scikit-Learn Random Forest)
    """

    _model = None
    _model_version = "RandomForest-v1.0.0-academic"

    @classmethod
    def get_model(cls):
        """Loads and caches the trained Scikit-Learn pipeline from disk."""
        if cls._model is None:
            model_path = settings.ML_MODEL_PATH
            if os.path.exists(model_path):
                try:
                    cls._model = joblib.load(model_path)
                    logger.info(f"Loaded AI/ML matching model from: {model_path}")
                except Exception as e:
                    logger.error(f"Failed to load ML model from {model_path}: {e}")
                    cls._model = None
            else:
                logger.warning(f"ML model artifact not found at {model_path}. Using calibrated analytical fallback.")
        return cls._model

    @staticmethod
    def extract_candidate_features(
        provider: ProviderProfile,
        distance_km: float,
        capability: Optional[ProviderCapability],
        active_jobs_count: int,
    ) -> Dict[str, Any]:
        """
        Extracts and normalizes multi-factor feature inputs required by ML model.
        Features: distance_km, rating, experience_years, completed_jobs, skill_tier_score, is_certified, active_jobs
        """
        tier_str = (capability.experience_tier if capability else "standard").lower()
        tier_score_map = {"apprentice": 0.5, "standard": 0.8, "master": 1.0}
        skill_tier_score = tier_score_map.get(tier_str, 0.8)

        is_certified = 1 if (capability and capability.is_certified) else 0
        rating = float(provider.average_rating or 4.8)
        experience_years = float(provider.experience_years or 3.0)
        completed_jobs = int(provider.completed_jobs_count or 0)

        return {
            "distance_km": round(distance_km, 2),
            "rating": round(rating, 2),
            "experience_years": round(experience_years, 1),
            "completed_jobs": completed_jobs,
            "skill_tier_score": skill_tier_score,
            "is_certified": is_certified,
            "active_jobs": active_jobs_count,
            "raw_tier_str": tier_str,
        }

    @staticmethod
    def compute_match_factors(
        distance_km: float,
        rating: float,
        experience_years: float,
        skill_tier_score: float,
        active_jobs: int,
    ) -> MatchFactorBreakdown:
        """Decomposes match score into transparent, explainable factor components."""
        distance_factor = max(0.0, min(1.0, 1.0 - (distance_km / 35.0)))
        rating_factor = max(0.0, min(1.0, (rating - 3.0) / 2.0))
        skill_factor = max(0.0, min(1.0, skill_tier_score))
        experience_factor = max(0.0, min(1.0, min(experience_years, 15.0) / 15.0))
        workload_factor = max(0.0, min(1.0, 1.0 - (active_jobs * 0.25)))

        return MatchFactorBreakdown(
            distance_factor=round(distance_factor, 3),
            rating_factor=round(rating_factor, 3),
            skill_factor=round(skill_factor, 3),
            experience_factor=round(experience_factor, 3),
            workload_factor=round(workload_factor, 3),
        )

    @classmethod
    def generate_explanation(
        cls,
        business_name: str,
        distance_km: float,
        rating: float,
        tier_str: str,
        is_certified: bool,
        active_jobs: int,
    ) -> str:
        """Generates natural, transparent match reasoning for customer UI."""
        tier_title = tier_str.capitalize()
        cert_text = "Certified " if is_certified else ""
        avail_text = "immediate arrival" if active_jobs == 0 else f"{active_jobs} active job in progress"
        return (
            f"Recommended Match: {cert_text}{tier_title} specialist located {distance_km:.1f} km away. "
            f"High customer rating ({rating:.1f}★) and {avail_text}."
        )


def execute_matching_workflow(
    db: Session,
    request_data: MatchingRequestCreate,
    current_user: Optional[User] = None,
) -> MatchingResponse:
    """
    Executes end-to-end AI/ML provider matching:
    1. Resolves target coordinates and service item from booking or payload
    2. Gathers eligible online candidate providers within geofence radius
    3. Runs Scikit-Learn regression inference to compute match score
    4. Ranks candidates descending and generates explainable breakdown
    5. Persists MatchingRequest and MatchingResult audit entries
    """
    start_time = time.time()

    # 1. Resolve Target Service Item & Location
    booking: Optional[Booking] = None
    service_item: Optional[ServiceItem] = None
    target_lat: float = 13.0827
    target_lon: float = 80.2107

    if request_data.booking_id or request_data.booking_reference:
        booking_query = db.query(Booking).options(
            joinedload(Booking.service_item).joinedload(ServiceItem.category),
            joinedload(Booking.customer),
        )
        if request_data.booking_id:
            booking = booking_query.filter(Booking.id == request_data.booking_id).first()
        else:
            booking = booking_query.filter(Booking.booking_reference == request_data.booking_reference.strip()).first()

        if not booking:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Target booking for matching not found.",
            )

        if booking.status in ("completed", "cancelled", "rejected"):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Cannot run matching on a booking with status '{booking.status}'.",
            )

        service_item = booking.service_item
        target_lat = booking.service_latitude
        target_lon = booking.service_longitude
    elif request_data.service_item_id or request_data.service_slug:
        if request_data.service_item_id:
            service_item = db.query(ServiceItem).filter(ServiceItem.id == request_data.service_item_id).first()
        else:
            service_item = db.query(ServiceItem).filter(ServiceItem.slug == request_data.service_slug.strip().lower()).first()

        if not service_item:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Requested service item not found.",
            )

        if request_data.customer_latitude is not None and request_data.customer_longitude is not None:
            target_lat = request_data.customer_latitude
            target_lon = request_data.customer_longitude
    else:
        # Fallback to general first service item
        service_item = db.query(ServiceItem).first()
        if request_data.customer_latitude is not None and request_data.customer_longitude is not None:
            target_lat = request_data.customer_latitude
            target_lon = request_data.customer_longitude

    if not service_item:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Cannot execute matching without a valid service item.",
        )

    # 2. Stage 1: Hard Eligibility, Online Status, Skill & Geofence Filtering
    providers_query = (
        db.query(ProviderProfile)
        .join(User, User.id == ProviderProfile.user_id)
        .options(
            joinedload(ProviderProfile.user),
            joinedload(ProviderProfile.capabilities).joinedload(ProviderCapability.service_item),
            joinedload(ProviderProfile.assignments).joinedload(ProviderAssignment.booking),
        )
        .filter(
            User.is_active == True,
            ProviderProfile.is_online == True,
            ProviderProfile.verification_status.in_(["verified", "approved"]),
        )
    )

    candidates_pool = providers_query.all()

    max_radius = request_data.max_distance_km or 35.0
    eligible_candidates: List[Tuple[ProviderProfile, float, Optional[ProviderCapability], int]] = []

    # Track providers who already declined this booking so we don't re-recommend them
    declined_provider_ids = set()
    if booking and booking.assignments:
        declined_provider_ids = {
            a.provider_profile_id
            for a in booking.assignments
            if a.status in ("rejected", "declined")
        }

    for prov in candidates_pool:
        if prov.id in declined_provider_ids:
            continue

        # Require valid GPS coordinates for location-based geofence matching
        if prov.current_latitude is None or prov.current_longitude is None:
            continue

        dist = calculate_haversine_distance(
            target_lat, target_lon, prov.current_latitude, prov.current_longitude
        )

        # Strict geofence check
        allowed_radius = max(prov.service_radius_km or 15.0, 5.0)
        if dist > max_radius or dist > allowed_radius:
            continue

        # Strict skill/category eligibility matching:
        # 1) Exact requested service capability, or
        # 2) Same service category capability (no cross-category leakage)
        exact_cap = next(
            (c for c in prov.capabilities if c.service_item_id == service_item.id),
            None,
        )
        cat_cap = None
        if exact_cap is None:
            cat_cap = next(
                (
                    c
                    for c in prov.capabilities
                    if c.service_item is not None
                    and c.service_item.category_id == service_item.category_id
                ),
                None,
            )
        matching_cap = exact_cap or cat_cap
        if matching_cap is None:
            continue

        # Calculate active workload ignoring cancelled/completed/rejected bookings
        active_jobs = sum(
            1
            for a in prov.assignments
            if a.status in ["accepted", "on_the_way", "arrived", "in_progress"]
            and (
                a.booking is None
                or a.booking.status in ["accepted", "on_the_way", "arrived", "in_progress"]
            )
        )

        eligible_candidates.append((prov, dist, matching_cap, active_jobs))

    # 3. Stage 2: Feature Construction & ML Inference
    model = MatchingEngineService.get_model()
    ranked_candidates: List[MatchedCandidateResponse] = []

    if eligible_candidates:
        feature_rows = []
        metadata_list = []

        for prov, dist, cap, active_jobs in eligible_candidates:
            feats = MatchingEngineService.extract_candidate_features(prov, dist, cap, active_jobs)
            feature_rows.append([
                feats["distance_km"],
                feats["rating"],
                feats["experience_years"],
                feats["completed_jobs"],
                feats["skill_tier_score"],
                feats["is_certified"],
                feats["active_jobs"],
            ])
            metadata_list.append((prov, dist, cap, feats, active_jobs))

        # Run model inference or calibrated analytical scoring
        if model is not None:
            try:
                feature_df = pd.DataFrame(feature_rows, columns=[
                    "distance_km", "rating", "experience_years", "completed_jobs",
                    "skill_tier_score", "is_certified", "active_jobs"
                ])
                predicted_scores = model.predict(feature_df)
            except Exception as e:
                logger.error(f"Inference error with loaded model: {e}. Falling back to analytical formula.")
                predicted_scores = [
                    round(95.0 - (row[0] * 1.2) + (row[1] * 4.0) + (row[4] * 8.0) - (row[6] * 6.0), 2)
                    for row in feature_rows
                ]
        else:
            # Calibrated analytical fallback
            predicted_scores = [
                round(95.0 - (row[0] * 1.2) + (row[1] * 4.0) + (row[4] * 8.0) - (row[6] * 6.0), 2)
                for row in feature_rows
            ]

        # Combine predictions with candidates
        candidate_entries = []
        for i, (prov, dist, cap, feats, active_jobs) in enumerate(metadata_list):
            raw_score = float(predicted_scores[i])
            score = round(max(20.0, min(99.0, raw_score)), 1)

            factors = MatchingEngineService.compute_match_factors(
                distance_km=dist,
                rating=feats["rating"],
                experience_years=feats["experience_years"],
                skill_tier_score=feats["skill_tier_score"],
                active_jobs=active_jobs,
            )

            explanation = MatchingEngineService.generate_explanation(
                business_name=prov.business_name or prov.user.full_name,
                distance_km=dist,
                rating=feats["rating"],
                tier_str=feats["raw_tier_str"],
                is_certified=bool(feats["is_certified"]),
                active_jobs=active_jobs,
            )

            # ETA based on 25 km/h urban travel speed
            eta_minutes = max(4, round((dist / 25.0) * 60) + 3)

            candidate_entries.append({
                "score": score,
                "provider_profile_id": prov.id,
                "provider_user_id": prov.user_id,
                "business_name": prov.business_name or "Fixora Expert",
                "full_name": prov.user.full_name,
                "phone_number": prov.user.phone_number,
                "average_rating": float(prov.average_rating or 4.9),
                "completed_jobs_count": int(prov.completed_jobs_count or 0),
                "experience_years": float(prov.experience_years or 3.0),
                "experience_tier": feats["raw_tier_str"].capitalize(),
                "is_certified": bool(feats["is_certified"]),
                "distance_km": dist,
                "estimated_arrival_minutes": eta_minutes,
                "is_online": prov.is_online,
                "match_factors": factors,
                "match_explanation": explanation,
            })

        # Sort candidates descending by match score
        candidate_entries.sort(key=lambda x: x["score"], reverse=True)

        limit_val = request_data.limit or 5
        top_candidates = candidate_entries[:limit_val]

        for rank, item in enumerate(top_candidates, start=1):
            ranked_candidates.append(
                MatchedCandidateResponse(
                    rank_position=rank,
                    match_score=item["score"],
                    match_percentage=f"{int(round(item['score']))}%",
                    provider_profile_id=item["provider_profile_id"],
                    provider_user_id=item["provider_user_id"],
                    business_name=item["business_name"],
                    full_name=item["full_name"],
                    phone_number=item["phone_number"],
                    average_rating=item["average_rating"],
                    completed_jobs_count=item["completed_jobs_count"],
                    experience_years=item["experience_years"],
                    experience_tier=item["experience_tier"],
                    is_certified=item["is_certified"],
                    distance_km=item["distance_km"],
                    estimated_arrival_minutes=item["estimated_arrival_minutes"],
                    is_online=item["is_online"],
                    match_factors=item["match_factors"],
                    match_explanation=item["match_explanation"],
                )
            )

    execution_time_ms = round((time.time() - start_time) * 1000.0, 2)

    # 4. Stage 3: Audit Trail Persistence (MatchingRequest & MatchingResult)
    matching_req_id = 0
    if booking:
        prev_status = booking.status
        # Update booking status to matching
        booking.status = "matching"

        matching_record = MatchingRequest(
            booking_id=booking.id,
            requested_service_id=service_item.id,
            target_latitude=target_lat,
            target_longitude=target_lon,
            candidate_count=len(ranked_candidates),
            model_version=MatchingEngineService._model_version,
            execution_time_ms=execution_time_ms,
        )
        db.add(matching_record)
        db.flush()  # Acquire matching_record.id
        matching_req_id = matching_record.id

        # Insert results (selected_for_dispatch stays False until explicit dispatch)
        for cand in ranked_candidates:
            res_entry = MatchingResult(
                matching_request_id=matching_record.id,
                provider_profile_id=cand.provider_profile_id,
                rank_score=cand.match_score,
                rank_position=cand.rank_position,
                distance_km=cand.distance_km,
                rating_snapshot=cand.average_rating,
                jobs_completed_snapshot=cand.completed_jobs_count,
                selected_for_dispatch=False,
            )
            db.add(res_entry)

        # Append to booking status history
        history_entry = BookingStatusHistory(
            booking_id=booking.id,
            from_status=prev_status,
            to_status="matching",
            changed_by_user_id=current_user.id if current_user else None,
            notes=f"AI/ML Provider matching executed: {len(ranked_candidates)} candidates ranked ({execution_time_ms} ms).",
        )
        db.add(history_entry)
        db.commit()

    return MatchingResponse(
        matching_request_id=matching_req_id,
        booking_id=booking.id if booking else None,
        booking_reference=booking.booking_reference if booking else None,
        service_name=service_item.name,
        target_latitude=target_lat,
        target_longitude=target_lon,
        candidate_count=len(ranked_candidates),
        model_version=MatchingEngineService._model_version,
        execution_time_ms=execution_time_ms,
        candidates=ranked_candidates,
    )


def dispatch_matched_provider_to_booking(
    db: Session,
    booking_identifier: str,
    dispatch_data: DispatchMatchRequest,
    current_user: User,
) -> DispatchMatchResponse:
    """
    Dispatches a selected matched provider to a booking:
    1. Locks booking atomically
    2. Updates status to 'assigned'
    3. Provisions ProviderAssignment record
    4. Marks MatchingResult as selected_for_dispatch
    5. Appends transition to audit history ledger
    """
    query = db.query(Booking).options(
        joinedload(Booking.assignments),
        joinedload(Booking.status_history),
    )

    if booking_identifier.isdigit():
        booking = query.filter(Booking.id == int(booking_identifier)).with_for_update().first()
    else:
        booking = query.filter(Booking.booking_reference == booking_identifier.strip()).with_for_update().first()

    if not booking:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Booking '{booking_identifier}' was not found.",
        )

    # Authorization Check: customer ownership or admin
    if current_user.role != "admin" and booking.customer_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Forbidden: You are not authorized to dispatch providers for this booking.",
        )

    # Booking lifecycle guard
    if booking.status not in ("requested", "matching", "assigned"):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Cannot dispatch provider to booking with status '{booking.status}'.",
        )

    # Provider verification and eligibility checks
    provider = (
        db.query(ProviderProfile)
        .options(joinedload(ProviderProfile.user))
        .filter(ProviderProfile.id == dispatch_data.provider_profile_id)
        .first()
    )
    if not provider:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Provider profile #{dispatch_data.provider_profile_id} was not found.",
        )

    if not provider.user or not provider.user.is_active:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Cannot dispatch to an inactive provider account.",
        )

    if not provider.is_online:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Cannot dispatch to an offline service provider.",
        )

    if provider.verification_status not in ("verified", "approved"):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Cannot dispatch unverified provider (status: '{provider.verification_status}').",
        )

    prev_status = booking.status
    booking.status = "assigned"

    # Expire prior open offered assignments before assigning new provider
    now = datetime.now(timezone.utc)
    assignment = None
    for existing_a in booking.assignments:
        if existing_a.provider_profile_id == provider.id:
            assignment = existing_a
        elif existing_a.status == "offered":
            existing_a.status = "expired"
            existing_a.responded_at = now

    if assignment:
        assignment.status = "offered"
        assignment.offered_at = now
    else:
        assignment = ProviderAssignment(
            booking_id=booking.id,
            provider_profile_id=provider.id,
            status="offered",
            dispatch_order=1,
            offered_at=now,
        )
        db.add(assignment)

    # Clear prior dispatch flags on this booking and mark selected provider
    booking_match_req_ids = [
        r.id for r in db.query(MatchingRequest.id).filter(MatchingRequest.booking_id == booking.id).all()
    ]
    if booking_match_req_ids:
        db.query(MatchingResult).filter(
            MatchingResult.matching_request_id.in_(booking_match_req_ids)
        ).update({"selected_for_dispatch": False}, synchronize_session=False)

    matching_result = (
        db.query(MatchingResult)
        .join(MatchingRequest, MatchingRequest.id == MatchingResult.matching_request_id)
        .filter(
            MatchingRequest.booking_id == booking.id,
            MatchingResult.provider_profile_id == provider.id,
        )
        .order_by(MatchingResult.id.desc())
        .first()
    )
    if matching_result:
        matching_result.selected_for_dispatch = True

    # Audit history record
    prov_name = provider.business_name or provider.user.full_name if provider.user else f"Provider #{provider.id}"
    history = BookingStatusHistory(
        booking_id=booking.id,
        from_status=prev_status,
        to_status="assigned",
        changed_by_user_id=current_user.id,
        notes=f"Dispatched top AI/ML matched provider: {prov_name}",
    )
    db.add(history)

    db.commit()
    db.refresh(booking)

    return DispatchMatchResponse(
        booking_reference=booking.booking_reference,
        status="assigned",
        assigned_provider_id=provider.id,
        assigned_provider_name=prov_name,
        message=f"Provider {prov_name} successfully dispatched to booking {booking.booking_reference}.",
    )
