"""Company-scoped user model."""

from hex_fastapi_core import BaseUser
from sqlalchemy import String
from sqlalchemy.orm import Mapped, mapped_column


class AppUser(BaseUser):
    """Company-scoped application user extending hex_fastapi_core BaseUser."""

    __tablename__ = "users"

    full_name: Mapped[str] = mapped_column(String(200), nullable=False, default="")
    role: Mapped[str] = mapped_column(String(32), nullable=False, default="staff")
