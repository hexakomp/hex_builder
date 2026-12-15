"""Dynamic entity record query, creation, and partial update service using physical SQL tables."""

from datetime import date, datetime, timezone
from typing import Any

from hex_fastapi_core import NotFoundError, PaginatedResponse, ValidationError as CoreValidationError
from pydantic import ValidationError as PydanticValidationError
from sqlalchemy import MetaData, String, Table, cast, func, insert, inspect, or_, select, update
from sqlalchemy.engine import RowMapping
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import Session

from app.models.company import SysField
from app.schemas.data import RecordQueryRequest, RecordResponse
from app.services.metadata_service import build_dynamic_model
from app.services.schema_manager import validate_identifier

_SYSTEM_COLUMNS = {"id", "created_at", "updated_at"}


def _reflect_table_sync(sync_session: Session, entity_code: str) -> Table:
    sync_conn = sync_session.connection()
    validate_identifier(entity_code, "entity_code")
    if not inspect(sync_conn).has_table(entity_code):
        raise NotFoundError(f"Physical table for entity '{entity_code}' not found")
    return Table(entity_code, MetaData(), autoload_with=sync_conn)


async def _reflect_table(company_db: AsyncSession, entity_code: str) -> Table:
    return await company_db.run_sync(_reflect_table_sync, entity_code)


def _row_to_response(entity_code: str, row: RowMapping) -> RecordResponse:
    """Convert a SQLAlchemy RowMapping from a physical table into RecordResponse."""
    data: dict[str, Any] = {}
    for key, value in row.items():
        if key in _SYSTEM_COLUMNS:
            continue
        if isinstance(value, (date, datetime)):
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
) -> PaginatedResponse[RecordResponse]:
    """Query rows from the physical SQL table with search, filters, and pagination."""
    table = await _reflect_table(company_db, entity_code)

    conditions = []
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
        search_cols = [col for col in table.columns if col.name not in _SYSTEM_COLUMNS]
        if search_cols:
            conditions.append(or_(*[cast(col, String).ilike(needle) for col in search_cols]))

    count_stmt = select(func.count()).select_from(table)
    data_stmt = select(table).order_by(table.c.id.desc())
    if conditions:
        count_stmt = count_stmt.where(*conditions)
        data_stmt = data_stmt.where(*conditions)

    total = int((await company_db.execute(count_stmt)).scalar_one() or 0)
    rows = (
        await company_db.execute(data_stmt.offset(query.skip).limit(query.limit))
    ).mappings().all()

    return PaginatedResponse[RecordResponse](
        items=[_row_to_response(entity_code, row) for row in rows],
        total=total,
        skip=query.skip,
        limit=query.limit,
    )


async def create_record(
    company_db: AsyncSession,
    entity_code: str,
    fields: list[SysField],
    payload: dict[str, Any],
) -> RecordResponse:
    """Validate payload against dynamic SysField model and insert into physical SQL table."""
    dynamic_model = build_dynamic_model(entity_code, fields, partial=False)
    try:
        validated = dynamic_model.model_validate(payload)
    except PydanticValidationError as exc:
        raise CoreValidationError(str(exc)) from exc

    table = await _reflect_table(company_db, entity_code)
    now = datetime.now(timezone.utc)
    clean_values = validated.model_dump(exclude_none=True)
    clean_values["created_at"] = now
    clean_values["updated_at"] = now

    result = await company_db.execute(insert(table).values(**clean_values))
    inserted_id = result.inserted_primary_key[0]
    await company_db.commit()

    row = (
        await company_db.execute(select(table).where(table.c.id == inserted_id))
    ).mappings().one()
    return _row_to_response(entity_code, row)


async def patch_record(
    company_db: AsyncSession,
    entity_code: str,
    record_id: int,
    fields: list[SysField],
    payload: dict[str, Any],
) -> RecordResponse:
    """Partially validate and update columns in the physical SQL table."""
    table = await _reflect_table(company_db, entity_code)
    existing = (
        await company_db.execute(select(table).where(table.c.id == record_id))
    ).mappings().one_or_none()
    if existing is None:
        raise NotFoundError(f"Record {record_id} not found for entity '{entity_code}'")

    dynamic_model = build_dynamic_model(entity_code, fields, partial=True)
    try:
        validated = dynamic_model.model_validate(payload)
    except PydanticValidationError as exc:
        raise CoreValidationError(str(exc)) from exc

    updates = validated.model_dump(exclude_unset=True)
    updates["updated_at"] = datetime.now(timezone.utc)
    await company_db.execute(
        update(table).where(table.c.id == record_id).values(**updates)
    )
    await company_db.commit()

    row = (
        await company_db.execute(select(table).where(table.c.id == record_id))
    ).mappings().one()
    return _row_to_response(entity_code, row)
