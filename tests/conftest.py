"""Pytest configuration and isolated database/HTTP client fixtures."""

from collections.abc import AsyncIterator, Awaitable, Callable
from pathlib import Path
from typing import Any

import pytest
from hex_fastapi_core import hash_secret
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

import app.core.database as db_module
import app.core.migrations as migrations_module
from app.core.config import get_settings
from app.features.company.metadata.cache import clear_metadata_cache
from app.features.master.models import MasterBase, MasterUser, SystemConfig
from app.main import app


@pytest.fixture(autouse=True)
async def isolated_db(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> AsyncIterator[Path]:
    """Provide isolated per-test master.db and companies/*.db in tmp_path."""
    master_db_path = tmp_path / "master.db"
    companies_dir = tmp_path / "companies"
    companies_dir.mkdir(parents=True, exist_ok=True)
    master_url = f"sqlite+aiosqlite:///{master_db_path.as_posix()}"

    monkeypatch.setenv("MASTER_DATABASE_URL", master_url)
    monkeypatch.setenv("COMPANY_DB_DIR", companies_dir.as_posix())
    get_settings.cache_clear()
    clear_metadata_cache()

    # Dispose any pre-existing engines before rebinding
    await db_module.dispose_all_engines()

    test_master_engine = create_async_engine(
        master_url,
        echo=False,
        pool_pre_ping=True,
        connect_args={"check_same_thread": False},
    )
    test_master_session_factory = async_sessionmaker(
        bind=test_master_engine,
        class_=AsyncSession,
        expire_on_commit=False,
    )

    monkeypatch.setattr(db_module, "master_engine", test_master_engine)
    monkeypatch.setattr(db_module, "master_session_factory", test_master_session_factory)
    monkeypatch.setattr(migrations_module, "master_engine", test_master_engine)

    async with test_master_engine.begin() as conn:
        await conn.run_sync(MasterBase.metadata.create_all)

    async with test_master_session_factory() as session:
        session.add(
            MasterUser(
                user_id="hexadmin",
                password_hash=hash_secret("hexadmin123"),
                is_active=True,
            )
        )
        session.add(
            SystemConfig(
                key="master_ai_instruction",
                value="You are Hex Builder ERP AI Assistant.",
            )
        )
        await session.commit()

    try:
        yield tmp_path
    finally:
        clear_metadata_cache()
        await db_module.dispose_all_engines()
        get_settings.cache_clear()


@pytest.fixture
async def async_client() -> AsyncIterator[AsyncClient]:
    """Return an httpx AsyncClient wired to the FastAPI ASGI app."""
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://testserver") as client:
        yield client


@pytest.fixture
async def hexadmin_headers(async_client: AsyncClient) -> dict[str, str]:
    """Log in as hexadmin and return Authorization headers."""
    resp = await async_client.post(
        "/api/v1/master/auth/login",
        json={"user_id": "hexadmin", "password": "hexadmin123"},
    )
    assert resp.status_code == 200, resp.text
    token = resp.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def create_test_company(
    async_client: AsyncClient,
    hexadmin_headers: dict[str, str],
) -> Callable[..., Awaitable[dict[str, Any]]]:
    """Factory fixture to onboard an isolated test company."""

    async def _create(
        *,
        company_id: str = "acme",
        name: str = "Acme Corp",
        subdomain: str = "acme",
        company_context: str | None = "Acme sells industrial widgets.",
        admin_user_id: str = "admin",
        admin_password: str = "admin123",
        admin_pin: str = "1234",
    ) -> dict[str, Any]:
        resp = await async_client.post(
            "/api/v1/master/companies",
            headers=hexadmin_headers,
            json={
                "id": company_id,
                "name": name,
                "subdomain": subdomain,
                "company_context": company_context,
                "admin_user_id": admin_user_id,
                "admin_password": admin_password,
                "admin_pin": admin_pin,
            },
        )
        assert resp.status_code == 201, resp.text
        return resp.json()

    return _create


@pytest.fixture
def company_auth_headers(
    async_client: AsyncClient,
) -> Callable[..., Awaitable[dict[str, str]]]:
    """Factory fixture to authenticate a company user and return Bearer + X-Company-ID headers."""

    async def _login(
        *,
        company_id: str = "acme",
        user_id: str = "admin",
        password: str = "admin123",
    ) -> dict[str, str]:
        resp = await async_client.post(
            "/api/v1/auth/login",
            headers={"X-Company-ID": company_id},
            json={"user_id": user_id, "password": password},
        )
        assert resp.status_code == 200, resp.text
        token = resp.json()["access_token"]
        return {
            "Authorization": f"Bearer {token}",
            "X-Company-ID": company_id,
        }

    return _login
