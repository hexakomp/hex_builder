"""Company auth and user router wiring via hex_fastapi_core."""

from hex_fastapi_core import build_auth_router, build_user_router

from app.core.config import get_settings
from app.core.database import get_company_db
from app.core.security import get_current_user, user_service
from app.features.company.auth.schemas import AppUserCreate, AppUserRead, AppUserUpdate

_settings = get_settings()

auth_router = build_auth_router(
    auth_config=_settings.to_auth_config(),
    get_db=get_company_db,
    user_service=user_service,
    prefix="/api/v1/auth",
    create_schema=AppUserCreate,
    read_schema=AppUserRead,
)

users_router = build_user_router(
    service=user_service,
    get_db=get_company_db,
    get_current_user=get_current_user,
    create_schema=AppUserCreate,
    update_schema=AppUserUpdate,
    read_schema=AppUserRead,
    prefix="/api/v1/users",
)
