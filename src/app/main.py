"""FastAPI application entry point."""

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from hex_fastapi_core import (
    build_auth_router,
    build_user_router,
    register_exception_handlers,
)

from app.core.config import get_settings
from app.core.database import dispose_all_engines, get_company_db
from app.core.security import get_current_user, user_service
from app.routers import ai, data, master, metadata
from app.schemas.user import AppUserCreate, AppUserRead, AppUserUpdate

settings = get_settings()


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    """Manage application startup and clean engine disposal on shutdown."""
    yield
    await dispose_all_engines()


app = FastAPI(
    title=settings.APP_NAME,
    version="0.1.0",
    lifespan=lifespan,
)

register_exception_handlers(app)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(master.router)
app.include_router(
    build_auth_router(
        auth_config=settings.to_auth_config(),
        get_db=get_company_db,
        user_service=user_service,
        prefix="/api/v1/auth",
        create_schema=AppUserCreate,
        read_schema=AppUserRead,
    )
)
app.include_router(
    build_user_router(
        service=user_service,
        get_db=get_company_db,
        get_current_user=get_current_user,
        create_schema=AppUserCreate,
        update_schema=AppUserUpdate,
        read_schema=AppUserRead,
        prefix="/api/v1/users",
    )
)
app.include_router(metadata.router)
app.include_router(data.router)
app.include_router(ai.router)


@app.get("/health", tags=["health"])
async def health() -> dict[str, str]:
    """Simple liveness probe."""
    return {"status": "ok"}
