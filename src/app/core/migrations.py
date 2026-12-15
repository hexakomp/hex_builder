"""Programmatic Alembic migration helpers for master_db and company_db."""

from pathlib import Path

from alembic.config import Config
from sqlalchemy.engine import Connection

from alembic import command
from app.core.database import get_company_engine, master_engine

_PROJECT_ROOT = Path(__file__).resolve().parents[3]
_ALEMBIC_INI = _PROJECT_ROOT / "alembic.ini"


def _build_alembic_config(section: str, sync_conn: Connection) -> Config:
    """Create an Alembic Config bound to an existing synchronous Connection."""
    cfg = Config(str(_ALEMBIC_INI), ini_section=section)
    cfg.set_main_option("script_location", str(_PROJECT_ROOT / "alembic" / section))
    cfg.attributes["connection"] = sync_conn
    cfg.attributes["configure_logger"] = False
    return cfg


async def run_company_migrations(db_url: str) -> None:
    """Run Alembic migrations for an isolated company_db up to head."""
    company_engine = await get_company_engine(db_url)
    async with company_engine.begin() as conn:
        await conn.run_sync(
            lambda sync_conn: command.upgrade(
                _build_alembic_config("company", sync_conn),
                "head",
            )
        )


async def run_master_migrations() -> None:
    """Run Alembic migrations for master_db up to head."""
    async with master_engine.begin() as conn:
        await conn.run_sync(
            lambda sync_conn: command.upgrade(
                _build_alembic_config("master", sync_conn),
                "head",
            )
        )
