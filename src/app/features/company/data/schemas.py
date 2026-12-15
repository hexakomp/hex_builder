"""Schemas for dynamic entity record querying and responses."""

from datetime import datetime
from typing import Any

from hex_fastapi_core import BaseSchema
from pydantic import BaseModel, Field


class RecordQueryRequest(BaseModel):
    """Request body for POST /api/v1/data/{entity_code}/query."""

    search: str | None = None
    filters: dict[str, Any] = Field(default_factory=dict)
    skip: int = Field(default=0, ge=0)
    limit: int = Field(default=50, ge=1, le=200)


class RecordResponse(BaseSchema):
    """Serialized physical SQL table record."""

    id: int
    entity_code: str
    data: dict[str, Any]
    created_at: datetime
    updated_at: datetime
