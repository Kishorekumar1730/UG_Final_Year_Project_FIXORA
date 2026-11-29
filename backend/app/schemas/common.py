from typing import Any, Dict, Generic, List, Optional, TypeVar
from pydantic import BaseModel, Field

DataT = TypeVar("DataT")


class StandardResponse(BaseModel, Generic[DataT]):
    """Standardized top-level API response envelope."""
    success: bool = Field(default=True, description="Indicates request success or failure")
    message: str = Field(description="Human-readable status or informational message")
    data: Optional[DataT] = Field(default=None, description="Response payload")
    errors: Optional[List[Dict[str, Any]]] = Field(default=None, description="Validation or business errors")


class ErrorResponse(BaseModel):
    """Standardized API error response body."""
    error_code: str = Field(description="Unique machine-readable error token")
    message: str = Field(description="Human-readable error explanation")
    details: Optional[Any] = Field(default=None, description="Detailed error trace or parameter issues")
