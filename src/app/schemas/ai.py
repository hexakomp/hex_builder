"""Schemas for unified AI coworker and text-to-form endpoint."""

from typing import Any, Literal

from pydantic import BaseModel, Field


class AIAssistRequest(BaseModel):
    """Request payload for POST /api/v1/ai/assist."""

    text: str = Field(..., min_length=1)
    active_entity: str | None = None
    current_data: dict[str, Any] = Field(default_factory=dict)


class AIAssistResponse(BaseModel):
    """Structured output returned by POST /api/v1/ai/assist."""

    action: Literal["chat_reply", "open_and_fill", "patch_form", "module_locked"]
    reply: str
    target_entity: str | None = None
    patch_data: dict[str, Any] = Field(default_factory=dict)
