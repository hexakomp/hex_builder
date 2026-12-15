"""Hexadmin Master Control Plane endpoints (/api/v1/master/...)."""

from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_master_db
from app.core.security import get_current_master_user
from app.features.master import service as master_service
from app.features.master.models import MasterUser
from app.features.master.schemas import (
    AIInstructionResponse,
    AIInstructionUpdate,
    CompanyContextUpdate,
    CompanyCreateRequest,
    CompanyRead,
    MasterEntityCreateRequest,
    MasterEntityCreateResponse,
    MasterFieldCreate,
    MasterFieldCreateResponse,
    MasterLoginRequest,
    MasterModuleStatusUpdate,
    MasterModuleToggleResponse,
    MasterTokenResponse,
    ModuleSyncResponse,
    ModuleTemplateCreate,
    ModuleTemplateRead,
    ModuleTemplateUpdate,
)

router = APIRouter(prefix="/api/v1/master", tags=["master"])


@router.post("/auth/login", response_model=MasterTokenResponse)
async def master_login(
    payload: MasterLoginRequest,
    master_db: AsyncSession = Depends(get_master_db),
) -> MasterTokenResponse:
    """Authenticate hexadmin and return a Master JWT with role='hexadmin'."""
    return await master_service.authenticate_master(master_db, payload)


@router.get("/companies", response_model=list[CompanyRead])
async def list_companies(
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> list[CompanyRead]:
    """List all registered companies and their module entitlements."""
    return await master_service.list_companies(master_db)


@router.post("/companies", response_model=CompanyRead, status_code=status.HTTP_201_CREATED)
async def create_company(
    payload: CompanyCreateRequest,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> CompanyRead:
    """Onboard a new company, initialize its company_db, admin user, and default modules."""
    return await master_service.create_company(master_db, payload)


@router.patch("/companies/{company_id}/context", response_model=CompanyRead)
async def update_company_context(
    company_id: str,
    payload: CompanyContextUpdate,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> CompanyRead:
    """Update company_context (company-specific AI instructions and business details)."""
    return await master_service.update_company_context(master_db, company_id, payload)


@router.get("/ai-instruction", response_model=AIInstructionResponse)
async def get_master_ai_instruction(
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> AIInstructionResponse:
    """Read the global master_ai_instruction from SystemConfig."""
    return await master_service.get_master_ai_instruction(master_db)


@router.put("/ai-instruction", response_model=AIInstructionResponse)
async def update_master_ai_instruction(
    payload: AIInstructionUpdate,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> AIInstructionResponse:
    """Update the global master_ai_instruction in SystemConfig."""
    return await master_service.update_master_ai_instruction(master_db, payload)


@router.get("/module-templates", response_model=list[ModuleTemplateRead])
async def list_module_templates(
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> list[ModuleTemplateRead]:
    """List all reusable ModuleTemplate blueprints in master_db."""
    return await master_service.list_module_templates(master_db)


@router.post(
    "/module-templates",
    response_model=ModuleTemplateRead,
    status_code=status.HTTP_201_CREATED,
)
async def create_module_template(
    payload: ModuleTemplateCreate,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> ModuleTemplateRead:
    """Create a new ModuleTemplate blueprint in master_db (409 if module_code exists)."""
    return await master_service.create_module_template(master_db, payload)


@router.put("/module-templates/{module_code}", response_model=ModuleTemplateRead)
async def update_module_template(
    module_code: str,
    payload: ModuleTemplateUpdate,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> ModuleTemplateRead:
    """Create or update a ModuleTemplate blueprint in master_db."""
    return await master_service.update_module_template(master_db, module_code, payload)


@router.delete(
    "/module-templates/{module_code}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def delete_module_template(
    module_code: str,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> None:
    """Delete a ModuleTemplate from master_db (non-destructive to company databases)."""
    await master_service.delete_module_template(master_db, module_code)


@router.patch(
    "/companies/{company_id}/modules/{module_code}",
    response_model=MasterModuleToggleResponse,
)
async def set_company_module_status(
    company_id: str,
    module_code: str,
    payload: MasterModuleStatusUpdate,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> MasterModuleToggleResponse:
    """Idempotently set is_active for a company module and provision tables when enabled."""
    return await master_service.set_company_module_status(
        master_db, company_id, module_code, payload
    )


@router.post(
    "/companies/{company_id}/modules/{module_code}/sync",
    response_model=ModuleSyncResponse,
)
async def sync_company_module(
    company_id: str,
    module_code: str,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> ModuleSyncResponse:
    """Non-destructively sync missing entities, views, and fields from the latest template."""
    return await master_service.sync_company_module(master_db, company_id, module_code)


@router.post(
    "/companies/{company_id}/entities",
    response_model=MasterEntityCreateResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_company_entity(
    company_id: str,
    payload: MasterEntityCreateRequest,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> MasterEntityCreateResponse:
    """Create SysEntity, SysView, SysField metadata and the physical SQL table in company_db."""
    return await master_service.create_company_entity(master_db, company_id, payload)


@router.delete(
    "/companies/{company_id}/entities/{entity_code}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def delete_company_entity(
    company_id: str,
    entity_code: str,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> None:
    """Delete entity metadata from company_db (preserves physical SQL table)."""
    await master_service.delete_company_entity(master_db, company_id, entity_code)


@router.post(
    "/companies/{company_id}/entities/{entity_code}/fields",
    response_model=MasterFieldCreateResponse,
    status_code=status.HTTP_201_CREATED,
)
async def add_company_entity_field(
    company_id: str,
    entity_code: str,
    payload: MasterFieldCreate,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> MasterFieldCreateResponse:
    """Add a SysField to an entity and ALTER TABLE ADD COLUMN in company_db."""
    return await master_service.add_company_entity_field(
        master_db, company_id, entity_code, payload
    )
