"""Two-tier async database engine and session management (Master + Company)."""

from collections import OrderedDict
from collections.abc import AsyncGenerator
from pathlib import Path

from fastapi import Depends, Header, Request
from sqlalchemy import select
from sqlalchemy.ext.asyncio import (
    AsyncEngine,
    AsyncSession,
    async_sessionmaker,
    create_async_engine,
)

from app.core.config import get_settings
from app.core.exceptions import NotFoundError, ValidationError
from app.features.master.models import Company

_settings = get_settings()


def _ensure_sqlite_dir(db_url: str) -> None:
    """Create parent directory for file-based SQLite URLs if it does not exist."""
    prefix = "sqlite+aiosqlite:///"
    if db_url.startswith(prefix):
        raw_path = db_url[len(prefix) :].split("?")[0]
        if raw_path and raw_path != ":memory:":
            Path(raw_path).parent.mkdir(parents=True, exist_ok=True)


def _create_engine(db_url: str) -> AsyncEngine:
    _ensure_sqlite_dir(db_url)
    kwargs: dict[str, object] = {"echo": _settings.DEBUG, "pool_pre_ping": True}
    if db_url.startswith("sqlite"):
        kwargs["connect_args"] = {"check_same_thread": False}
    return create_async_engine(db_url, **kwargs)


master_engine: AsyncEngine = _create_engine(_settings.MASTER_DATABASE_URL)
master_session_factory: async_sessionmaker[AsyncSession] = async_sessionmaker(
    bind=master_engine,
    class_=AsyncSession,
    expire_on_commit=False,
)

_company_engines: OrderedDict[str, AsyncEngine] = OrderedDict()
_company_session_factories: OrderedDict[str, async_sessionmaker[AsyncSession]] = OrderedDict()


async def get_company_session_factory(db_url: str) -> async_sessionmaker[AsyncSession]:
    """Return a cached async_sessionmaker for the given company database URL using LRU."""
    if db_url in _company_session_factories:
        _company_engines.move_to_end(db_url)
        _company_session_factories.move_to_end(db_url)
        return _company_session_factories[db_url]

    max_engines = max(1, get_settings().MAX_COMPANY_ENGINES)
    while len(_company_engines) >= max_engines:
        evicted_url, evicted_engine = _company_engines.popitem(last=False)
        _company_session_factories.pop(evicted_url, None)
        await evicted_engine.dispose()

    engine = _create_engine(db_url)
    session_factory = async_sessionmaker(
        bind=engine,
        class_=AsyncSession,
        expire_on_commit=False,
    )
    _company_engines[db_url] = engine
    _company_session_factories[db_url] = session_factory
    return session_factory


async def get_company_engine(db_url: str) -> AsyncEngine:
    """Return the cached AsyncEngine for the given company database URL."""
    await get_company_session_factory(db_url)
    return _company_engines[db_url]


async def dispose_all_engines() -> None:
    """Dispose master and all cached company engines on application shutdown."""
    await master_engine.dispose()
    for engine in _company_engines.values():
        await engine.dispose()
    _company_engines.clear()
    _company_session_factories.clear()


async def get_master_db() -> AsyncGenerator[AsyncSession, None]:
    """Yield an AsyncSession bound to the central master database."""
    async with master_session_factory() as session:
        yield session


async def resolve_company(
    request: Request,
    x_company_id: str | None = Header(default=None, alias="X-Company-ID"),
    master_db: AsyncSession = Depends(get_master_db),
) -> Company:
    """Resolve the active Company from the required X-Company-ID header (or subdomain)."""
    company_key = x_company_id.strip() if x_company_id else None
    if company_key:
        stmt = select(Company).where(Company.id == company_key)
    else:
        host = (request.headers.get("host") or "").split(":")[0]
        parts = host.split(".")
        if len(parts) >= 3 and parts[0] not in ("www", "localhost"):
            stmt = select(Company).where(Company.subdomain == parts[0])
        else:
            raise ValidationError("X-Company-ID header is required")

    result = await master_db.execute(stmt)
    company = result.scalar_one_or_none()
    if company is None:
        raise NotFoundError("Company not found")
    return company


async def get_company_db(
    company: Company = Depends(resolve_company),
) -> AsyncGenerator[AsyncSession, None]:
    """Yield an AsyncSession bound to the resolved company's isolated database."""
    session_factory = await get_company_session_factory(company.db_url)
    async with session_factory() as session:
        yield session
