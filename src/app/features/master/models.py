"""Master DB models for company registry, entitlements, templates, config, and hexadmin auth."""

from typing import Any

from sqlalchemy import JSON, Boolean, ForeignKey, Integer, String, Text, UniqueConstraint
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.ext.asyncio import AsyncAttrs
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, relationship

_JSON_VARIANT = JSON().with_variant(JSONB(), "postgresql")


class MasterBase(AsyncAttrs, DeclarativeBase):
    """Declarative base for the central master database."""


class Company(MasterBase):
    """Registered company with its isolated database connection string."""

    __tablename__ = "companies"

    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    name: Mapped[str] = mapped_column(String(200), nullable=False)
    subdomain: Mapped[str] = mapped_column(String(100), unique=True, index=True, nullable=False)
    db_url: Mapped[str] = mapped_column(String(500), nullable=False)
    company_context: Mapped[str | None] = mapped_column(Text, nullable=True, default=None)

    modules: Mapped[list["CompanyModule"]] = relationship(
        back_populates="company",
        cascade="all, delete-orphan",
    )


class CompanyModule(MasterBase):
    """Module entitlement flag per company."""

    __tablename__ = "company_modules"
    __table_args__ = (UniqueConstraint("company_id", "module_code", name="uq_company_module_code"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    company_id: Mapped[str] = mapped_column(
        String(64),
        ForeignKey("companies.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    module_code: Mapped[str] = mapped_column(String(64), nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    template_version: Mapped[int] = mapped_column(Integer, default=1, nullable=False)

    company: Mapped["Company"] = relationship(back_populates="modules")


class ModuleTemplate(MasterBase):
    """Reusable ERP module blueprint (entities, views, fields) in master_db."""

    __tablename__ = "module_templates"

    module_code: Mapped[str] = mapped_column(String(64), primary_key=True)
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False, default="")
    version: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    blueprint_json: Mapped[dict[str, Any]] = mapped_column(
        _JSON_VARIANT,
        nullable=False,
        default=dict,
    )


class SystemConfig(MasterBase):
    """Global master key-value configuration (e.g., master_ai_instruction)."""

    __tablename__ = "system_configs"

    key: Mapped[str] = mapped_column(String(120), primary_key=True)
    value: Mapped[str] = mapped_column(Text, nullable=False, default="")


class MasterUser(MasterBase):
    """Master control plane administrator (e.g., hexadmin)."""

    __tablename__ = "master_users"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[str] = mapped_column(String(64), unique=True, index=True, nullable=False)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
