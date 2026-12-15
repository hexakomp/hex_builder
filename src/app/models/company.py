"""Company database models (users and metadata schema)."""

from typing import Any

from hex_fastapi_core import Base, BaseUser, IDMixin, TimestampMixin
from sqlalchemy import JSON, Boolean, Integer, String, UniqueConstraint
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

_JSON_VARIANT = JSON().with_variant(JSONB(), "postgresql")


class AppUser(BaseUser):
    """Company-scoped application user extending hex_fastapi_core BaseUser."""

    __tablename__ = "users"

    full_name: Mapped[str] = mapped_column(String(200), nullable=False, default="")
    role: Mapped[str] = mapped_column(String(32), nullable=False, default="staff")


class SysEntity(IDMixin, TimestampMixin, Base):
    """Metadata definition for a business entity (e.g., invoices, tickets)."""

    __tablename__ = "sys_entities"

    module_code: Mapped[str] = mapped_column(String(64), index=True, nullable=False)
    code: Mapped[str] = mapped_column(String(64), unique=True, index=True, nullable=False)
    label: Mapped[str] = mapped_column(String(120), nullable=False)
    icon: Mapped[str] = mapped_column(String(64), nullable=False, default="file-text")


class SysView(IDMixin, TimestampMixin, Base):
    """UI view configuration (list, form, kanban) for an entity."""

    __tablename__ = "sys_views"
    __table_args__ = (
        UniqueConstraint("entity_code", "view_type", name="uq_sys_view_entity_type"),
    )

    entity_code: Mapped[str] = mapped_column(String(64), index=True, nullable=False)
    view_type: Mapped[str] = mapped_column(String(32), nullable=False)
    config_json: Mapped[dict[str, Any]] = mapped_column(_JSON_VARIANT, nullable=False, default=dict)


class SysField(IDMixin, TimestampMixin, Base):
    """Dynamic field definition for an entity."""

    __tablename__ = "sys_fields"
    __table_args__ = (
        UniqueConstraint("entity_code", "key", name="uq_sys_field_entity_key"),
    )

    entity_code: Mapped[str] = mapped_column(String(64), index=True, nullable=False)
    key: Mapped[str] = mapped_column(String(64), nullable=False)
    label: Mapped[str] = mapped_column(String(120), nullable=False)
    field_type: Mapped[str] = mapped_column(String(32), nullable=False)
    options_json: Mapped[list[str] | None] = mapped_column(_JSON_VARIANT, nullable=True, default=None)
    required: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    sort_order: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
