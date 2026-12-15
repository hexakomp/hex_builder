"""Company auth and user router wiring with strict company_id JWT binding."""

from typing import Any

from fastapi import APIRouter, Depends, status
from hex_fastapi_core import (
    PasswordLoginRequest,
    PinLoginRequest,
    RefreshTokenRequest,
    SignUpResponse,
    Token,
    build_user_router,
    create_access_token,
    create_refresh_token,
    decode_refresh_token,
)
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.database import get_company_db, resolve_company
from app.core.exceptions import ForbiddenError, UnauthorizedError
from app.core.security import get_current_user, user_service
from app.features.company.auth.models import AppUser
from app.features.company.auth.schemas import AppUserCreate, AppUserRead, AppUserUpdate
from app.features.master.models import Company

_settings = get_settings()
_auth_config = _settings.to_auth_config()

auth_router = APIRouter(prefix="/api/v1/auth", tags=["auth"])


def _issue_company_token_pair(
    *,
    subject: str,
    company_id: str,
    auth_method: str,
    token_version: int,
) -> Token:
    """Create a company-scoped access and refresh token pair embedding company_id."""
    claims: dict[str, Any] = {
        "auth_method": auth_method,
        "token_version": token_version,
        "company_id": company_id,
    }
    return Token(
        access_token=create_access_token(
            subject=subject,
            auth_config=_auth_config,
            extra_claims=claims,
        ),
        refresh_token=create_refresh_token(
            subject=subject,
            auth_config=_auth_config,
            extra_claims=claims,
        ),
        auth_method=auth_method,
    )


async def _resolve_company_refresh_user(
    *,
    refresh_token: str,
    company: Company,
    db: AsyncSession,
) -> tuple[AppUser, dict[str, Any]]:
    """Decode a refresh token, verify company_id match, and validate user state."""
    claims = decode_refresh_token(refresh_token, _auth_config)
    token_company_id = claims.get("company_id")
    if not token_company_id or str(token_company_id) != company.id:
        raise ForbiddenError("Token is not valid for this company")

    user = await user_service.get_by_user_id(db, str(claims["sub"]))
    if user is None:
        raise UnauthorizedError("User no longer exists")
    if not user.is_active:
        raise UnauthorizedError("User account is inactive")
    if claims.get("token_version") != user.token_version:
        raise UnauthorizedError("Token has been revoked")
    return user, claims


@auth_router.post(
    "/signup",
    response_model=SignUpResponse[AppUserRead],
    status_code=status.HTTP_201_CREATED,
)
async def signup(
    payload: AppUserCreate,
    company: Company = Depends(resolve_company),
    db: AsyncSession = Depends(get_company_db),
) -> SignUpResponse[AppUserRead]:
    """Register a new company user and issue company-bound tokens."""
    user = await user_service.create(
        db,
        payload,
        is_superuser=False,
        is_active=True,
    )
    token = _issue_company_token_pair(
        subject=user.user_id,
        company_id=company.id,
        auth_method="password",
        token_version=user.token_version,
    )
    return SignUpResponse[AppUserRead](
        user=AppUserRead.model_validate(user),
        token=token,
    )


@auth_router.post("/login", response_model=Token)
async def login_with_password(
    payload: PasswordLoginRequest,
    company: Company = Depends(resolve_company),
    db: AsyncSession = Depends(get_company_db),
) -> Token:
    """Authenticate a company user with password and issue company-bound tokens."""
    user = await user_service.authenticate_password(
        db,
        user_id=payload.user_id,
        password=payload.password,
    )
    return _issue_company_token_pair(
        subject=user.user_id,
        company_id=company.id,
        auth_method="password",
        token_version=user.token_version,
    )


@auth_router.post("/login/pin", response_model=Token)
async def login_with_pin(
    payload: PinLoginRequest,
    company: Company = Depends(resolve_company),
    db: AsyncSession = Depends(get_company_db),
) -> Token:
    """Authenticate a company user with PIN and issue company-bound tokens."""
    user = await user_service.authenticate_pin(
        db,
        user_id=payload.user_id,
        pin=payload.pin,
    )
    return _issue_company_token_pair(
        subject=user.user_id,
        company_id=company.id,
        auth_method="pin",
        token_version=user.token_version,
    )


@auth_router.post("/refresh", response_model=Token)
async def refresh_access_token(
    payload: RefreshTokenRequest,
    company: Company = Depends(resolve_company),
    db: AsyncSession = Depends(get_company_db),
) -> Token:
    """Refresh a company-bound token pair after verifying company_id match."""
    user, claims = await _resolve_company_refresh_user(
        refresh_token=payload.refresh_token,
        company=company,
        db=db,
    )
    auth_method = str(claims.get("auth_method") or "refresh")
    return _issue_company_token_pair(
        subject=user.user_id,
        company_id=company.id,
        auth_method=auth_method,
        token_version=user.token_version,
    )


@auth_router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(
    payload: RefreshTokenRequest,
    company: Company = Depends(resolve_company),
    db: AsyncSession = Depends(get_company_db),
) -> None:
    """Revoke company user tokens after verifying the refresh token belongs to this company."""
    user, _ = await _resolve_company_refresh_user(
        refresh_token=payload.refresh_token,
        company=company,
        db=db,
    )
    await user_service.revoke_tokens(db, user)


users_router = build_user_router(
    service=user_service,
    get_db=get_company_db,
    get_current_user=get_current_user,
    create_schema=AppUserCreate,
    update_schema=AppUserUpdate,
    read_schema=AppUserRead,
    prefix="/api/v1/users",
)
