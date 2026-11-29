from typing import Optional, List, Any
from pydantic import BaseModel, ConfigDict, Field, model_validator


class MatchingRequestCreate(BaseModel):
    """Payload schema for triggering AI/ML provider matching."""
    booking_id: Optional[int] = Field(
        default=None, description="Target booking identifier to find matches for"
    )
    booking_reference: Optional[str] = Field(
        default=None, description="Booking reference code (e.g. FXR-BK-...)"
    )
    service_item_id: Optional[int] = Field(
        default=None, description="Service item requested if booking not yet finalized"
    )
    service_slug: Optional[str] = Field(
        default=None, description="Service slug requested if booking not yet finalized"
    )
    customer_latitude: Optional[float] = Field(
        default=None, ge=-90.0, le=90.0, description="Override service latitude"
    )
    customer_longitude: Optional[float] = Field(
        default=None, ge=-180.0, le=180.0, description="Override service longitude"
    )
    max_distance_km: Optional[float] = Field(
        default=25.0, gt=0, le=100.0, description="Maximum geofence search radius in km"
    )
    limit: Optional[int] = Field(
        default=5, ge=1, le=20, description="Maximum number of ranked providers to return"
    )

    @model_validator(mode="before")
    @classmethod
    def alias_matching_inputs(cls, data: Any) -> Any:
        if isinstance(data, dict):
            d = dict(data)
            if (d.get("customer_latitude") is None) and ("customer_lat" in d):
                d["customer_latitude"] = d["customer_lat"]
            if (d.get("customer_longitude") is None) and ("customer_lon" in d):
                d["customer_longitude"] = d["customer_lon"]
            if (d.get("service_item_id") is None) and ("service_id" in d):
                d["service_item_id"] = d["service_id"]
            if (d.get("max_distance_km") is None) and ("max_radius_km" in d):
                d["max_distance_km"] = d["max_radius_km"]
            if (d.get("limit") is None) and ("top_k" in d):
                d["limit"] = d["top_k"]
            return d
        return data


class MatchFactorBreakdown(BaseModel):
    """Explainable decomposed scoring metrics according to academic transparency standards."""
    distance_factor: float = Field(..., description="Proximity score [0.0 - 1.0], closer yields higher score")
    rating_factor: float = Field(..., description="Customer satisfaction normalized score [0.0 - 1.0]")
    skill_factor: float = Field(..., description="Domain trade qualification competence [0.0 - 1.0]")
    experience_factor: float = Field(..., description="Tenure and completed job volume bonus [0.0 - 1.0]")
    workload_factor: float = Field(..., description="Real-time availability and concurrent load factor [0.0 - 1.0]")

    model_config = ConfigDict(from_attributes=True)


class MatchedCandidateResponse(BaseModel):
    """Ranked provider candidate with regression match score and transparent explanation."""
    rank_position: int = Field(..., description="Ranking position: 1 is top recommended provider")
    match_score: float = Field(..., description="Calculated/predicted match score out of 100.0")
    match_percentage: str = Field(..., description="Formatted compatibility percentage (e.g. '96%')")
    provider_profile_id: int
    provider_user_id: int
    business_name: str
    full_name: str
    phone_number: str
    average_rating: float
    completed_jobs_count: int
    experience_years: float
    experience_tier: str
    is_certified: bool
    distance_km: float
    estimated_arrival_minutes: int
    is_online: bool
    match_factors: MatchFactorBreakdown
    match_explanation: str

    model_config = ConfigDict(from_attributes=True)


class MatchingResponse(BaseModel):
    """Complete response returned by the AI/ML matching engine."""
    matching_request_id: int
    booking_id: Optional[int] = None
    booking_reference: Optional[str] = None
    service_name: str
    target_latitude: float
    target_longitude: float
    candidate_count: int
    model_version: str
    execution_time_ms: float
    candidates: List[MatchedCandidateResponse]

    model_config = ConfigDict(from_attributes=True)


class DispatchMatchRequest(BaseModel):
    """Payload to dispatch a specific matched provider to a booking."""
    provider_profile_id: int = Field(..., description="Target provider profile to assign and dispatch")

    @model_validator(mode="before")
    @classmethod
    def alias_provider_id(cls, data: Any) -> Any:
        if isinstance(data, dict):
            d = dict(data)
            if (d.get("provider_profile_id") is None) and ("provider_id" in d):
                d["provider_profile_id"] = d["provider_id"]
            return d
        return data


class DispatchMatchResponse(BaseModel):
    """Response confirming atomic dispatch assignment."""
    booking_reference: str
    status: str
    assigned_provider_id: int
    assigned_provider_name: str
    message: str

    model_config = ConfigDict(from_attributes=True)
