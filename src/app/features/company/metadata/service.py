"""Metadata, module entitlement, and dynamic Pydantic schema services."""

from datetime import date
from decimal import ROUND_HALF_UP, Decimal, InvalidOperation
from typing import Annotated, Any, Literal

from pydantic import BaseModel, BeforeValidator, ConfigDict, Field, PlainSerializer, create_model
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import ForbiddenError, NotFoundError
from app.features.company.metadata.cache import get_cached_model, set_cached_model
from app.features.company.metadata.models import SysEntity, SysField, SysView
from app.features.company.metadata.schemas import (
    BootstrapResponse,
    EntityNavItem,
    FieldSchema,
    ModuleSchema,
    ViewConfigResponse,
)
from app.features.master.models import Company, CompanyModule


async def get_active_module_codes(master_db: AsyncSession, company_id: str) -> set[str]:
    """Return the set of active module codes for a company."""
    stmt = select(CompanyModule.module_code).where(
        CompanyModule.company_id == company_id,
        CompanyModule.is_active.is_(True),
    )
    result = await master_db.execute(stmt)
    return set(result.scalars().all())


async def ensure_entity_unlocked(
    master_db: AsyncSession,
    company_db: AsyncSession,
    company_id: str,
    entity_code: str,
) -> SysEntity:
    """Verify the entity exists and its parent module is active for the company."""
    stmt = select(SysEntity).where(SysEntity.code == entity_code)
    entity = (await company_db.execute(stmt)).scalar_one_or_none()
    if entity is None:
        raise NotFoundError(f"Entity '{entity_code}' not found")

    active_modules = await get_active_module_codes(master_db, company_id)
    if entity.module_code not in active_modules:
        raise ForbiddenError(f"Module '{entity.module_code}' is locked for this company")
    return entity


async def get_entity_fields(company_db: AsyncSession, entity_code: str) -> list[SysField]:
    """Return ordered SysField definitions for an entity."""
    stmt = (
        select(SysField)
        .where(SysField.entity_code == entity_code)
        .order_by(SysField.sort_order.asc(), SysField.id.asc())
    )
    return list((await company_db.execute(stmt)).scalars().all())


async def get_bootstrap_data(
    master_db: AsyncSession,
    company_db: AsyncSession,
    company: Company,
) -> BootstrapResponse:
    """Return unlocked modules and their SysEntity navigation items."""
    active_modules = await get_active_module_codes(master_db, company.id)
    if not active_modules:
        return BootstrapResponse(
            company_id=company.id,
            company_name=company.name,
            modules=[],
            entities=[],
        )

    stmt = (
        select(SysEntity)
        .where(SysEntity.module_code.in_(active_modules))
        .order_by(SysEntity.id.asc())
    )
    entities = list((await company_db.execute(stmt)).scalars().all())

    grouped: dict[str, list[EntityNavItem]] = {code: [] for code in sorted(active_modules)}
    nav_items: list[EntityNavItem] = []
    for entity in entities:
        item = EntityNavItem.model_validate(entity)
        nav_items.append(item)
        grouped.setdefault(entity.module_code, []).append(item)

    modules = [ModuleSchema(module_code=code, entities=items) for code, items in grouped.items()]
    return BootstrapResponse(
        company_id=company.id,
        company_name=company.name,
        modules=modules,
        entities=nav_items,
    )


async def get_view_config(
    master_db: AsyncSession,
    company_db: AsyncSession,
    company: Company,
    entity_code: str,
    view_type: str,
) -> ViewConfigResponse:
    """Return SysView config and ordered SysField definitions for an unlocked entity."""
    await ensure_entity_unlocked(master_db, company_db, company.id, entity_code)

    view_stmt = select(SysView).where(
        SysView.entity_code == entity_code,
        SysView.view_type == view_type,
    )
    view = (await company_db.execute(view_stmt)).scalar_one_or_none()
    if view is None:
        raise NotFoundError(f"View '{view_type}' not found for entity '{entity_code}'")

    fields = await get_entity_fields(company_db, entity_code)
    return ViewConfigResponse(
        entity_code=entity_code,
        view_type=view_type,
        config_json=view.config_json,
        fields=[FieldSchema.model_validate(f) for f in fields],
    )


def _quantize_currency(value: Any) -> Decimal:
    """Parse numeric or string input into a 2-decimal-place Decimal."""
    if isinstance(value, bool):
        raise ValueError("Currency value cannot be a boolean")
    try:
        dec = value if isinstance(value, Decimal) else Decimal(str(value).strip())
    except (InvalidOperation, ValueError) as exc:
        raise ValueError(f"Invalid currency value: {value!r}") from exc
    if not dec.is_finite():
        raise ValueError(f"Currency value must be finite: {value!r}")
    return dec.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)


CurrencyDecimal = Annotated[
    Decimal,
    BeforeValidator(_quantize_currency),
    PlainSerializer(lambda v: f"{v:.2f}", return_type=str),
]


def _field_python_type(field: SysField) -> Any:
    """Map SysField.field_type to a Python/Pydantic validation type."""
    ftype = field.field_type.lower().strip()
    if ftype == "currency":
        return CurrencyDecimal
    if ftype in ("number", "float"):
        return float
    if ftype == "integer":
        return int
    if ftype == "boolean":
        return bool
    if ftype == "date":
        return date
    if ftype == "dropdown" and field.options_json:
        return Literal[tuple(field.options_json)]  # type: ignore[valid-type]
    return str


def build_dynamic_model(
    entity_code: str,
    fields: list[SysField],
    *,
    partial: bool = False,
    company_id: str | None = None,
) -> type[BaseModel]:
    """Dynamically construct (or return cached) Pydantic model from SysField definitions."""
    if company_id is not None:
        cached = get_cached_model(company_id, entity_code, partial=partial)
        if cached is not None:
            return cached

    model_fields: dict[str, tuple[Any, Any]] = {}
    for field in fields:
        py_type = _field_python_type(field)
        if not partial and field.required:
            model_fields[field.key] = (py_type, Field(..., title=field.label))
        else:
            model_fields[field.key] = (
                py_type | None,
                Field(default=None, title=field.label),
            )

    model_name = f"Dynamic_{entity_code}_{'Patch' if partial else 'Create'}"
    model = create_model(
        model_name,
        __config__=ConfigDict(extra="forbid"),
        **model_fields,  # type: ignore[call-overload]
    )
    if company_id is not None:
        set_cached_model(company_id, entity_code, model, partial=partial)
    return model
