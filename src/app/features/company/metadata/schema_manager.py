"""Dynamic physical SQL table and column DDL management service."""

import re
from collections.abc import Iterable

from sqlalchemy import (
    Boolean,
    Column,
    Date,
    DateTime,
    Float,
    Integer,
    MetaData,
    Numeric,
    String,
    Table,
    Text,
    func,
    inspect,
    text,
)
from sqlalchemy.engine import Connection
from sqlalchemy.ext.asyncio import AsyncEngine, AsyncSession
from sqlalchemy.orm import Session
from sqlalchemy.types import TypeEngine

from app.core.exceptions import ValidationError
from app.features.company.metadata.cache import invalidate_entity_cache
from app.features.company.metadata.models import SysField

_IDENTIFIER_RE = re.compile(r"^[a-z][a-z0-9_]{0,62}$")
_RESERVED_COLUMNS = {"id", "created_at", "updated_at", "is_deleted"}


def validate_identifier(name: str, kind: str = "identifier") -> str:
    """Validate SQL table or column identifier to prevent injection and collisions."""
    if not _IDENTIFIER_RE.match(name):
        raise ValidationError(f"Invalid {kind} '{name}': must match ^[a-z][a-z0-9_]{{0,62}}$")
    return name


def sa_column_type(field_type: str) -> TypeEngine[object]:
    """Map SysField.field_type to a SQLAlchemy column type."""
    ftype = field_type.lower().strip()
    if ftype == "currency":
        return Numeric(14, 2)
    if ftype in ("number", "float"):
        return Float()
    if ftype == "integer":
        return Integer()
    if ftype == "boolean":
        return Boolean()
    if ftype == "date":
        return Date()
    if ftype == "textarea":
        return Text()
    return String(255)


class SchemaManagerService:
    """Manages real physical SQL tables and columns in company_db via SQLAlchemy DDL."""

    @staticmethod
    def _sync_ensure_table(
        sync_target: Connection | Session,
        entity_code: str,
        fields: Iterable[SysField],
    ) -> None:
        sync_conn = sync_target.connection() if isinstance(sync_target, Session) else sync_target
        validate_identifier(entity_code, "entity_code")
        field_list = list(fields)
        for field in field_list:
            validate_identifier(field.key, "field key")
            if field.key in _RESERVED_COLUMNS:
                raise ValidationError(f"Field key '{field.key}' is reserved")

        inspector = inspect(sync_conn)
        if not inspector.has_table(entity_code):
            metadata = MetaData()
            columns: list[Column[object]] = [
                Column("id", Integer, primary_key=True, autoincrement=True),
                Column(
                    "created_at",
                    DateTime(timezone=True),
                    server_default=func.now(),
                    nullable=False,
                ),
                Column(
                    "updated_at",
                    DateTime(timezone=True),
                    server_default=func.now(),
                    onupdate=func.now(),
                    nullable=False,
                ),
                Column(
                    "is_deleted",
                    Boolean,
                    server_default=text("0"),
                    default=False,
                    nullable=False,
                ),
            ]
            seen_keys: set[str] = set()
            for field in field_list:
                if field.key not in seen_keys:
                    columns.append(
                        Column(
                            field.key,
                            sa_column_type(field.field_type),
                            nullable=True,
                            index=bool(field.is_searchable),
                        )
                    )
                    seen_keys.add(field.key)

            table = Table(entity_code, metadata, *columns)
            table.create(sync_conn, checkfirst=True)
            return

        existing_cols = {col["name"] for col in inspector.get_columns(entity_code)}
        for field in field_list:
            if field.key not in existing_cols:
                col_type_sql = sync_conn.dialect.type_compiler.process(
                    sa_column_type(field.field_type)
                )
                sync_conn.execute(
                    text(f'ALTER TABLE "{entity_code}" ADD COLUMN "{field.key}" {col_type_sql}')
                )
                if field.is_searchable:
                    sync_conn.execute(
                        text(
                            f'CREATE INDEX IF NOT EXISTS "ix_{entity_code}_{field.key}" '
                            f'ON "{entity_code}" ("{field.key}")'
                        )
                    )
                existing_cols.add(field.key)

    @classmethod
    async def ensure_entity_table(
        cls,
        session_or_engine: AsyncSession | AsyncEngine,
        entity_code: str,
        fields: Iterable[SysField],
        *,
        company_id: str | None = None,
    ) -> None:
        """Create the physical table if missing, or add any missing SysField columns."""
        field_list = list(fields)
        if isinstance(session_or_engine, AsyncEngine):
            async with session_or_engine.begin() as conn:
                await conn.run_sync(cls._sync_ensure_table, entity_code, field_list)
        else:
            await session_or_engine.run_sync(cls._sync_ensure_table, entity_code, field_list)
        invalidate_entity_cache(company_id, entity_code)

    @classmethod
    async def add_field_column(
        cls,
        session_or_engine: AsyncSession | AsyncEngine,
        entity_code: str,
        field: SysField,
        *,
        company_id: str | None = None,
    ) -> None:
        """Ensure the physical table exists and has the column for the given SysField."""
        await cls.ensure_entity_table(
            session_or_engine,
            entity_code,
            [field],
            company_id=company_id,
        )
