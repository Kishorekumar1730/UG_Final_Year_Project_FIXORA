from typing import Optional, List, TYPE_CHECKING
from datetime import datetime
from sqlalchemy import Boolean, Integer, String, Float, DateTime, ForeignKey, func
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.models.base import Base

if TYPE_CHECKING:
    from app.models.booking import Booking
    from app.models.service import ServiceItem
    from app.models.user import ProviderProfile


class MatchingRequest(Base):
    """
    AI/ML Matching Audit Record for Module 4 (Provider Matching).
    Persists feature input vectors, target coordinates, model version, and inference latency.
    """
    __tablename__ = "matching_requests"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True, autoincrement=True)
    booking_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("bookings.id", ondelete="CASCADE"), index=True, nullable=False
    )
    requested_service_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("service_items.id", ondelete="RESTRICT"), index=True, nullable=False
    )
    target_latitude: Mapped[float] = mapped_column(Float, nullable=False)
    target_longitude: Mapped[float] = mapped_column(Float, nullable=False)
    candidate_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    model_version: Mapped[str] = mapped_column(String(64), default="random_forest_v1.0", nullable=False)
    execution_time_ms: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    # Relationships
    booking: Mapped["Booking"] = relationship("Booking", back_populates="matching_requests")
    requested_service: Mapped["ServiceItem"] = relationship("ServiceItem", back_populates="matching_requests")
    results: Mapped[List["MatchingResult"]] = relationship(
        "MatchingResult", back_populates="matching_request", cascade="all, delete-orphan", order_by="MatchingResult.rank_position"
    )

    def __repr__(self) -> str:
        return f"<MatchingRequest id={self.id} booking={self.booking_id} candidates={self.candidate_count}>"


class MatchingResult(Base):
    """
    AI/ML Ranked Candidate Result for Module 4.
    Records feature snapshots (geodesic distance, historical rating, job volume) and predicted ranking scores.
    """
    __tablename__ = "matching_results"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True, autoincrement=True)
    matching_request_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("matching_requests.id", ondelete="CASCADE"), index=True, nullable=False
    )
    provider_profile_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("provider_profiles.id", ondelete="CASCADE"), index=True, nullable=False
    )
    rank_score: Mapped[float] = mapped_column(Float, nullable=False)  # Regression score: higher = better match
    rank_position: Mapped[int] = mapped_column(Integer, nullable=False)  # 1, 2, 3...
    distance_km: Mapped[float] = mapped_column(Float, nullable=False)
    rating_snapshot: Mapped[float] = mapped_column(Float, nullable=False)
    jobs_completed_snapshot: Mapped[int] = mapped_column(Integer, nullable=False)
    selected_for_dispatch: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    # Relationships
    matching_request: Mapped["MatchingRequest"] = relationship("MatchingRequest", back_populates="results")
    provider_profile: Mapped["ProviderProfile"] = relationship("ProviderProfile", back_populates="matching_results")

    def __repr__(self) -> str:
        return f"<MatchingResult req={self.matching_request_id} provider={self.provider_profile_id} rank={self.rank_position} score={self.rank_score:.3f}>"
