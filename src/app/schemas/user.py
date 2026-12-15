"""User schemas extending hex_fastapi_core user schemas."""

from typing import Literal

from hex_fastapi_core import UserCreate, UserRead, UserUpdate
from pydantic import Field


class AppUserCreate(UserCreate):
    """Schema for creating a tenant user."""

    full_name: str = Field(default="", max_length=200)
    role: Literal["admin", "staff"] = "staff"


class AppUserUpdate(UserUpdate):
    """Schema for updating a tenant user."""

    full_name: str | None = Field(default=None, max_length=200)
    role: Literal["admin", "staff"] | None = None


class AppUserRead(UserRead):
    """Public user schema."""

    full_name: str
    role: str
