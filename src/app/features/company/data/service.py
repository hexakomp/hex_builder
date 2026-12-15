"""Dynamic entity record query, read, creation, partial update, and soft-delete service."""

from datetime import UTC, date, datetime
from decimal import ROUND_HALF_UP, Decimal
from typing import Any

from hex_fastapi_core import PaginatedResponse
from pydantic import ValidationError as PydanticValidationError
from sqlalchemy import MetaData, String, Table, cast, func, insert, inspect, or_, select, update
from sqlalchemy.engine import RowMapping
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import Session

from app.core.exceptions import NotFoundError
from app.core.exceptions import ValidationError as CoreValidationError
from app.features.company.data.schemas import RecordQueryRequest, RecordResponse
from app.features.company.metadata.cache import get_cached_table, set_cached_table
from app.features.company.metadata.models import SysField
from app.features.company.metadata.schema_manager import validate_identifier
from app.features.company.metadata.service import build_dynamic_model

_SYSTEM_COLUMNS = {"id", "created_at", "updated_at", "is_deleted"}


def _reflect_table_sync(sync_session: Session, entity_code: str) -> Table:
    sync_conn = sync_session.connection()
    validate_identifier(entity_code, "entity_code")
    if not inspect(sync_conn).has_table(entity_code):
        raise NotFoundError(f"Physical table for entity '{entity_code}' not found")
    return Table(entity_code, MetaData(), autoload_with=sync_conn)


async def _reflect_table(
    company_db: AsyncSession,
    entity_code: str,
    *,
    company_id: str | None = None,
) -> Table:
    if company_id is not None:
        cached = get_cached_table(company_id, entity_code)
        if cached is not None:
            return cached

    table = await company_db.run_sync(_reflect_table_sync, entity_code)
    if company_id is not None:
        set_cached_table(company_id, entity_code, table)
    return table


def _row_to_response(entity_code: str, row: RowMapping) -> RecordResponse:
    """Convert a SQLAlchemy RowMapping from a physical table into RecordResponse."""
    data: dict[str, Any] = {}
    for key, value in row.items():
        if key in _SYSTEM_COLUMNS:
            continue
        if isinstance(value, Decimal):
            data[key] = f"{value.quantize(Decimal('0.01'), rounding=ROUND_HALF_UP):.2f}"
        elif isinstance(value, (date, datetime)):
            data[key] = value.isoformat()
        else:
            data[key] = value

    return RecordResponse(
        id=int(row["id"]),
        entity_code=entity_code,
        data=data,
        created_at=row["created_at"],
        updated_at=row["updated_at"],
    )


async def query_records(
    company_db: AsyncSession,
    entity_code: str,
    query: RecordQueryRequest,
    *,
    company_id: str | None = None,
) -> PaginatedResponse[RecordResponse]:
    """Query rows from the physical SQL table with search, filters, and pagination."""
    table = await _reflect_table(company_db, entity_code, company_id=company_id)

    conditions = []
    if "is_deleted" in table.c:
        conditions.append(table.c.is_deleted.is_(False))
    for key, expected in query.filters.items():
        if expected is None or expected == "":
            continue
        if key not in table.c:
            continue
        col = table.c[key]
        if isinstance(expected, str):
            conditions.append(func.lower(cast(col, String)) == expected.lower())
        else:
            conditions.append(col == expected)

    if query.search and query.search.strip():
        needle = f"%{query.search.strip()}%"
        searchable_stmt = select(SysField.key).where(
            SysField.entity_code == entity_code,
            SysField.is_searchable.is_(True),
        )
        searchable_keys = list((await company_db.execute(searchable_stmt)).scalars().all())
        search_cols = [table.c[key] for key in searchable_keys if key in table.c]
        if search_cols:
            conditions.append(or_(*[cast(col, String).ilike(needle) for col in search_cols]))

    count_stmt = select(func.count()).select_from(table)
    data_stmt = select(table).order_by(table.c.id.desc())
    if conditions:
        count_stmt = count_stmt.where(*conditions)
        data_stmt = data_stmt.where(*conditions)

    total = int((await company_db.execute(count_stmt)).scalar_one() or 0)
    rows = (
        (await company_db.execute(data_stmt.offset(query.skip).limit(query.limit))).mappings().all()
    )

    return PaginatedResponse[RecordResponse](
        items=[_row_to_response(entity_code, row) for row in rows],
        total=total,
        skip=query.skip,
        limit=query.limit,
    )


async def get_record(
    company_db: AsyncSession,
    entity_code: str,
    record_id: int,
    *,
    company_id: str | None = None,
) -> RecordResponse:
    """Fetch a single non-deleted record by primary key from the physical SQL table."""
    table = await _reflect_table(company_db, entity_code, company_id=company_id)
    stmt = select(table).where(table.c.id == record_id)
    if "is_deleted" in table.c:
        stmt = stmt.where(table.c.is_deleted.is_(False))
    row = (await company_db.execute(stmt)).mappings().one_or_none()
    if row is None:
        raise NotFoundError(f"Record {record_id} not found for entity '{entity_code}'")
    return _row_to_response(entity_code, row)


async def create_record(
    company_db: AsyncSession,
    entity_code: str,
    fields: list[SysField],
    payload: dict[str, Any],
    *,
    company_id: str | None = None,
) -> RecordResponse:
    """Validate payload against dynamic SysField model and insert into physical SQL table."""
    dynamic_model = build_dynamic_model(
        entity_code,
        fields,
        partial=False,
        company_id=company_id,
    )
    try:
        validated = dynamic_model.model_validate(payload)
    except PydanticValidationError as exc:
        raise CoreValidationError(str(exc)) from exc

    table = await _reflect_table(company_db, entity_code, company_id=company_id)
    now = datetime.now(UTC)
    clean_values = validated.model_dump(exclude_none=True)
    clean_values["created_at"] = now
    clean_values["updated_at"] = now
    if "is_deleted" in table.c:
        clean_values["is_deleted"] = False

    result = await company_db.execute(insert(table).values(**clean_values))
    inserted_id = result.inserted_primary_key[0]
    await company_db.commit()

    row = (
        (await company_db.execute(select(table).where(table.c.id == inserted_id))).mappings().one()
    )
    return _row_to_response(entity_code, row)


async def patch_record(
    company_db: AsyncSession,
    entity_code: str,
    record_id: int,
    fields: list[SysField],
    payload: dict[str, Any],
    *,
    company_id: str | None = None,
) -> RecordResponse:
    """Partially validate and update columns in the physical SQL table."""
    table = await _reflect_table(company_db, entity_code, company_id=company_id)
    existing_stmt = select(table).where(table.c.id == record_id)
    if "is_deleted" in table.c:
        existing_stmt = existing_stmt.where(table.c.is_deleted.is_(False))
    existing = (await company_db.execute(existing_stmt)).mappings().one_or_none()
    if existing is None:
        raise NotFoundError(f"Record {record_id} not found for entity '{entity_code}'")

    dynamic_model = build_dynamic_model(
        entity_code,
        fields,
        partial=True,
        company_id=company_id,
    )
    try:
        validated = dynamic_model.model_validate(payload)
    except PydanticValidationError as exc:
        raise CoreValidationError(str(exc)) from exc

    updates = validated.model_dump(exclude_unset=True)
    updates["updated_at"] = datetime.now(UTC)
    await company_db.execute(update(table).where(table.c.id == record_id).values(**updates))
    await company_db.commit()

    row = (await company_db.execute(select(table).where(table.c.id == record_id))).mappings().one()
    return _row_to_response(entity_code, row)


async def delete_record(
    company_db: AsyncSession,
    entity_code: str,
    record_id: int,
    *,
    company_id: str | None = None,
) -> None:
    """Soft-delete a record by setting is_deleted=True and updating updated_at."""
    table = await _reflect_table(company_db, entity_code, company_id=company_id)
    existing_stmt = select(table).where(table.c.id == record_id)
    if "is_deleted" in table.c:
        existing_stmt = existing_stmt.where(table.c.is_deleted.is_(False))
    existing = (await company_db.execute(existing_stmt)).mappings().one_or_none()
    if existing is None:
        raise NotFoundError(f"Record {record_id} not found for entity '{entity_code}'")

    values: dict[str, Any] = {"updated_at": datetime.now(UTC)}
    if "is_deleted" in table.c:
        values["is_deleted"] = True
    await company_db.execute(update(table).where(table.c.id == record_id).values(**values))
    await company_db.commit()
