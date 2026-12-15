"""Metadata endpoints: bootstrap navigation and entity view configurations."""

from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_company_db, get_master_db, resolve_company
from app.core.security import get_current_user
from app.features.company.auth.models import AppUser
from app.features.company.metadata.schemas import BootstrapResponse, ViewConfigResponse
from app.features.company.metadata.service import get_bootstrap_data, get_view_config
from app.features.master.models import Company

router = APIRouter(prefix="/api/v1", tags=["metadata"])


@router.get("/bootstrap", response_model=BootstrapResponse)
async def bootstrap(
    company: Company = Depends(resolve_company),
    master_db: AsyncSession = Depends(get_master_db),
    company_db: AsyncSession = Depends(get_company_db),
    _: AppUser = Depends(get_current_user),
) -> BootstrapResponse:
    """Return unlocked modules and their SysEntity navigation items."""
    return await get_bootstrap_data(master_db, company_db, company)


@router.get("/views/{entity_code}/{view_type}", response_model=ViewConfigResponse)
async def get_view(
    entity_code: str,
    view_type: str,
    company: Company = Depends(resolve_company),
    master_db: AsyncSession = Depends(get_master_db),
    company_db: AsyncSession = Depends(get_company_db),
    _: AppUser = Depends(get_current_user),
) -> ViewConfigResponse:
    """Return SysView config and ordered SysField definitions for an entity."""
    return await get_view_config(master_db, company_db, company, entity_code, view_type)
