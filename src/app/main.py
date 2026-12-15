"""FastAPI application entry point."""

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.core.config import get_settings
from app.core.database import dispose_all_engines
from app.core.exceptions import register_exception_handlers
from app.features.company.ai.router import router as ai_router
from app.features.company.auth.router import auth_router, users_router
from app.features.company.data.router import router as data_router
from app.features.company.metadata.router import router as metadata_router
from app.features.master.router import router as master_router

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

app.include_router(master_router)
app.include_router(auth_router)
app.include_router(users_router)
app.include_router(metadata_router)
app.include_router(data_router)
app.include_router(ai_router)


@app.get("/health", tags=["health"])
async def health() -> dict[str, str]:
    """Simple liveness probe."""
    return {"status": "ok"}
