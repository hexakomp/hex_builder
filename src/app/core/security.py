"""Authentication and authorization dependencies for company and master control plane."""

from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from hex_fastapi_core import UserService, decode_access_token
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.database import get_company_db, get_master_db, resolve_company
from app.core.exceptions import ForbiddenError, UnauthorizedError
from app.features.company.auth.models import AppUser
from app.features.master.models import Company, MasterUser

_settings = get_settings()
_bearer_scheme = HTTPBearer(auto_error=False)

user_service: UserService[AppUser, object, object] = UserService(AppUser)


async def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer_scheme),
    company: Company = Depends(resolve_company),
    db: AsyncSession = Depends(get_company_db),
) -> AppUser:
    """Authenticate a company-scoped Bearer JWT and enforce strict company_id matching."""
    if credentials is None or not credentials.credentials:
        raise UnauthorizedError("Missing bearer token")

    payload = decode_access_token(credentials.credentials, _settings.to_auth_config())
    token_company_id = payload.get("company_id")
    if not token_company_id or str(token_company_id) != company.id:
        raise ForbiddenError("Token is not valid for this company")

    subject = str(payload["sub"])
    user = await user_service.get_by_user_id(db, subject)
    if user is None:
        raise UnauthorizedError("User no longer exists")
    if not user.is_active:
        raise UnauthorizedError("User account is inactive")
    if payload.get("token_version") != user.token_version:
        raise UnauthorizedError("Token has been revoked")
    return user


async def require_admin_user(
    current_user: AppUser = Depends(get_current_user),
) -> AppUser:
    """Require an authenticated company user with admin role or superuser flag."""
    if current_user.role != "admin" and not current_user.is_superuser:
        raise ForbiddenError("Admin privileges required")
    return current_user


async def get_current_master_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer_scheme),
    master_db: AsyncSession = Depends(get_master_db),
) -> MasterUser:
    """Authenticate a Hexadmin Master Control Plane JWT (role == 'hexadmin')."""
    if credentials is None or not credentials.credentials:
        raise UnauthorizedError("Master authentication required")

    try:
        payload = decode_access_token(credentials.credentials, _settings.to_auth_config())
    except Exception as exc:
        raise UnauthorizedError("Invalid or expired master token") from exc

    if payload.get("role") != "hexadmin":
        raise ForbiddenError("Hexadmin master privileges required")

    subject = payload.get("sub")
    if not subject:
        raise UnauthorizedError("Invalid master token subject")

    stmt = select(MasterUser).where(MasterUser.user_id == str(subject))
    master_user = (await master_db.execute(stmt)).scalar_one_or_none()
    if master_user is None or not master_user.is_active:
        raise UnauthorizedError("Master user not found or inactive")
    return master_user
