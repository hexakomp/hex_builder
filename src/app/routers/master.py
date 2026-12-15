"""Hexadmin Master Control Plane endpoints (/api/v1/master/...)."""

from pathlib import Path

from fastapi import APIRouter, Depends, status
from hex_fastapi_core import (
    AlreadyExistsError,
    Base,
    NotFoundError,
    UnauthorizedError,
    create_access_token,
    hash_secret,
    verify_secret,
)
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.core.config import get_settings
from app.core.database import (
    get_company_engine,
    get_company_session_factory,
    get_master_db,
)
from app.core.security import get_current_master_user
from app.models.company import AppUser, SysEntity, SysField, SysView
from app.models.master import (
    Company,
    CompanyModule,
    MasterUser,
    ModuleTemplate,
    SystemConfig,
)
from app.schemas.master import (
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
    MasterModuleToggleResponse,
    MasterTokenResponse,
    ModuleTemplateRead,
    ModuleTemplateUpdate,
)
from app.services.schema_manager import SchemaManagerService

router = APIRouter(prefix="/api/v1/master", tags=["master"])


async def _get_company_or_404(master_db: AsyncSession, company_id: str) -> Company:
    stmt = (
        select(Company)
        .options(selectinload(Company.modules))
        .where(Company.id == company_id)
    )
    company = (await master_db.execute(stmt)).scalar_one_or_none()
    if company is None:
        raise NotFoundError(f"Company '{company_id}' not found")
    return company


@router.post("/auth/login", response_model=MasterTokenResponse)
async def master_login(
    payload: MasterLoginRequest,
    master_db: AsyncSession = Depends(get_master_db),
) -> MasterTokenResponse:
    """Authenticate hexadmin and return a Master JWT with role='hexadmin'."""
    stmt = select(MasterUser).where(MasterUser.user_id == payload.user_id)
    user = (await master_db.execute(stmt)).scalar_one_or_none()
    if user is None or not user.is_active or not verify_secret(payload.password, user.password_hash):
        raise UnauthorizedError("Invalid master credentials")

    settings = get_settings()
    token = create_access_token(
        user.user_id,
        settings.to_auth_config(),
        extra_claims={"role": "hexadmin"},
    )
    return MasterTokenResponse(access_token=token)


@router.get("/companies", response_model=list[CompanyRead])
async def list_companies(
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> list[CompanyRead]:
    """List all registered companies and their module entitlements."""
    stmt = select(Company).options(selectinload(Company.modules)).order_by(Company.id.asc())
    companies = list((await master_db.execute(stmt)).scalars().all())
    return [CompanyRead.model_validate(c) for c in companies]


@router.post("/companies", response_model=CompanyRead, status_code=status.HTTP_201_CREATED)
async def create_company(
    payload: CompanyCreateRequest,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> CompanyRead:
    """Onboard a new company, initialize its company_db, admin user, and default modules."""
    existing = (
        await master_db.execute(
            select(Company).where(
                (Company.id == payload.id) | (Company.subdomain == payload.subdomain)
            )
        )
    ).scalar_one_or_none()
    if existing is not None:
        raise AlreadyExistsError(
            f"Company with id '{payload.id}' or subdomain '{payload.subdomain}' already exists"
        )

    settings = get_settings()
    db_url = payload.db_url or (
        f"sqlite+aiosqlite:///{Path(settings.COMPANY_DB_DIR).as_posix()}/{payload.id}.db"
    )

    company = Company(
        id=payload.id,
        name=payload.name,
        subdomain=payload.subdomain,
        db_url=db_url,
        company_context=payload.company_context,
    )
    master_db.add(company)
    await master_db.flush()

    templates = list(
        (await master_db.execute(select(ModuleTemplate).order_by(ModuleTemplate.module_code.asc())))
        .scalars()
        .all()
    )
    for tmpl in templates:
        master_db.add(
            CompanyModule(
                company_id=company.id,
                module_code=tmpl.module_code,
                is_active=False,
            )
        )

    await master_db.commit()

    # Initialize isolated company_db metadata tables and initial admin user
    company_engine = get_company_engine(db_url)
    async with company_engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    session_factory = get_company_session_factory(db_url)
    async with session_factory() as company_db:
        company_db.add(
            AppUser(
                user_id=payload.admin_user_id,
                full_name=payload.admin_full_name,
                role="admin",
                hashed_password=hash_secret(payload.admin_password),
                hashed_pin=hash_secret(payload.admin_pin),
                is_active=True,
                is_superuser=True,
            )
        )
        await company_db.commit()

    refreshed = await _get_company_or_404(master_db, company.id)
    return CompanyRead.model_validate(refreshed)


@router.patch("/companies/{company_id}/context", response_model=CompanyRead)
async def update_company_context(
    company_id: str,
    payload: CompanyContextUpdate,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> CompanyRead:
    """Update company_context (company-specific AI instructions and business details)."""
    company = await _get_company_or_404(master_db, company_id)
    company.company_context = payload.company_context
    await master_db.commit()
    refreshed = await _get_company_or_404(master_db, company_id)
    return CompanyRead.model_validate(refreshed)


@router.get("/ai-instruction", response_model=AIInstructionResponse)
async def get_master_ai_instruction(
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> AIInstructionResponse:
    """Read the global master_ai_instruction from SystemConfig."""
    cfg = (
        await master_db.execute(
            select(SystemConfig).where(SystemConfig.key == "master_ai_instruction")
        )
    ).scalar_one_or_none()
    return AIInstructionResponse(value=cfg.value if cfg else "")


@router.put("/ai-instruction", response_model=AIInstructionResponse)
async def update_master_ai_instruction(
    payload: AIInstructionUpdate,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> AIInstructionResponse:
    """Update the global master_ai_instruction in SystemConfig."""
    cfg = (
        await master_db.execute(
            select(SystemConfig).where(SystemConfig.key == "master_ai_instruction")
        )
    ).scalar_one_or_none()
    if cfg is None:
        cfg = SystemConfig(key="master_ai_instruction", value=payload.value)
        master_db.add(cfg)
    else:
        cfg.value = payload.value
    await master_db.commit()
    return AIInstructionResponse(value=cfg.value)


@router.get("/module-templates", response_model=list[ModuleTemplateRead])
async def list_module_templates(
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> list[ModuleTemplateRead]:
    """List all reusable ModuleTemplate blueprints in master_db."""
    stmt = select(ModuleTemplate).order_by(ModuleTemplate.module_code.asc())
    templates = list((await master_db.execute(stmt)).scalars().all())
    return [ModuleTemplateRead.model_validate(t) for t in templates]


@router.put("/module-templates/{module_code}", response_model=ModuleTemplateRead)
async def update_module_template(
    module_code: str,
    payload: ModuleTemplateUpdate,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> ModuleTemplateRead:
    """Create or update a ModuleTemplate blueprint in master_db."""
    tmpl = (
        await master_db.execute(
            select(ModuleTemplate).where(ModuleTemplate.module_code == module_code)
        )
    ).scalar_one_or_none()
    if tmpl is None:
        tmpl = ModuleTemplate(
            module_code=module_code,
            name=payload.name,
            description=payload.description,
            blueprint_json=payload.blueprint_json,
        )
        master_db.add(tmpl)
    else:
        tmpl.name = payload.name
        tmpl.description = payload.description
        tmpl.blueprint_json = payload.blueprint_json
    await master_db.commit()
    await master_db.refresh(tmpl)
    return ModuleTemplateRead.model_validate(tmpl)


async def _provision_module_from_template(
    master_db: AsyncSession,
    company: Company,
    module_code: str,
) -> None:
    """Provision SysEntity, SysView, SysField, and physical SQL tables from ModuleTemplate."""
    session_factory = get_company_session_factory(company.db_url)
    async with session_factory() as company_db:
        existing_entity = (
            await company_db.execute(
                select(SysEntity).where(SysEntity.module_code == module_code).limit(1)
            )
        ).scalar_one_or_none()
        if existing_entity is not None:
            return

        tmpl = (
            await master_db.execute(
                select(ModuleTemplate).where(ModuleTemplate.module_code == module_code)
            )
        ).scalar_one_or_none()
        if tmpl is None:
            raise NotFoundError(f"ModuleTemplate '{module_code}' not found in master_db")

        entities_bp = tmpl.blueprint_json.get("entities", [])
        for ent_bp in entities_bp:
            entity_code = str(ent_bp["code"])
            company_db.add(
                SysEntity(
                    module_code=module_code,
                    code=entity_code,
                    label=str(ent_bp.get("label", entity_code)),
                    icon=str(ent_bp.get("icon", "file-text")),
                )
            )

            for v in ent_bp.get("views", []):
                company_db.add(
                    SysView(
                        entity_code=entity_code,
                        view_type=str(v["view_type"]),
                        config_json=dict(v.get("config_json", {})),
                    )
                )

            created_fields: list[SysField] = []
            for idx, f in enumerate(ent_bp.get("fields", [])):
                field = SysField(
                    entity_code=entity_code,
                    key=str(f["key"]),
                    label=str(f.get("label", f["key"])),
                    field_type=str(f.get("field_type", "text")),
                    options_json=f.get("options_json"),
                    required=bool(f.get("required", False)),
                    sort_order=int(f.get("sort_order", idx + 1)),
                )
                company_db.add(field)
                created_fields.append(field)

            await SchemaManagerService.ensure_entity_table(
                company_db,
                entity_code,
                created_fields,
            )

        await company_db.commit()


@router.post(
    "/companies/{company_id}/modules/{module_code}/toggle",
    response_model=MasterModuleToggleResponse,
)
async def toggle_company_module(
    company_id: str,
    module_code: str,
    master_db: AsyncSession = Depends(get_master_db),
    _: MasterUser = Depends(get_current_master_user),
) -> MasterModuleToggleResponse:
    """Toggle is_active for a company module and auto-provision tables when enabled."""
    company = await _get_company_or_404(master_db, company_id)
    stmt = select(CompanyModule).where(
        CompanyModule.company_id == company_id,
        CompanyModule.module_code == module_code,
    )
    module = (await master_db.execute(stmt)).scalar_one_or_none()
    if module is None:
        raise NotFoundError(f"Module '{module_code}' not found for company '{company_id}'")

    new_state = not module.is_active
    if new_state:
        await _provision_module_from_template(master_db, company, module_code)

    module.is_active = new_state
    await master_db.commit()
    await master_db.refresh(module)
    return MasterModuleToggleResponse(
        company_id=company_id,
        module_code=module.module_code,
        is_active=module.is_active,
    )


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
    company = await _get_company_or_404(master_db, company_id)
    session_factory = get_company_session_factory(company.db_url)

    async with session_factory() as company_db:
        existing = (
            await company_db.execute(select(SysEntity).where(SysEntity.code == payload.code))
        ).scalar_one_or_none()
        if existing is not None:
            raise AlreadyExistsError(f"Entity '{payload.code}' already exists for company '{company_id}'")

        entity = SysEntity(
            module_code=payload.module_code,
            code=payload.code,
            label=payload.label,
            icon=payload.icon,
        )
        company_db.add(entity)

        created_fields: list[SysField] = []
        for idx, f in enumerate(payload.fields):
            field = SysField(
                entity_code=payload.code,
                key=f.key,
                label=f.label,
                field_type=f.field_type,
                options_json=f.options_json,
                required=f.required,
                sort_order=f.sort_order or (idx + 1),
            )
            company_db.add(field)
            created_fields.append(field)

        for v in payload.views:
            company_db.add(
                SysView(
                    entity_code=payload.code,
                    view_type=v.view_type,
                    config_json=v.config_json,
                )
            )

        await SchemaManagerService.ensure_entity_table(company_db, payload.code, created_fields)
        await company_db.commit()

    return MasterEntityCreateResponse(
        company_id=company_id,
        module_code=payload.module_code,
        code=payload.code,
        label=payload.label,
        icon=payload.icon,
        fields_created=len(payload.fields),
        views_created=len(payload.views),
    )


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
    company = await _get_company_or_404(master_db, company_id)
    session_factory = get_company_session_factory(company.db_url)

    async with session_factory() as company_db:
        entity = (
            await company_db.execute(select(SysEntity).where(SysEntity.code == entity_code))
        ).scalar_one_or_none()
        if entity is None:
            raise NotFoundError(f"Entity '{entity_code}' not found for company '{company_id}'")

        existing_field = (
            await company_db.execute(
                select(SysField).where(
                    SysField.entity_code == entity_code,
                    SysField.key == payload.key,
                )
            )
        ).scalar_one_or_none()
        if existing_field is not None:
            raise AlreadyExistsError(
                f"Field '{payload.key}' already exists on entity '{entity_code}'"
            )

        field = SysField(
            entity_code=entity_code,
            key=payload.key,
            label=payload.label,
            field_type=payload.field_type,
            options_json=payload.options_json,
            required=payload.required,
            sort_order=payload.sort_order,
        )
        company_db.add(field)
        await SchemaManagerService.add_field_column(company_db, entity_code, field)
        await company_db.commit()

    return MasterFieldCreateResponse(
        company_id=company_id,
        entity_code=entity_code,
        key=payload.key,
        label=payload.label,
        field_type=payload.field_type,
        required=payload.required,
        sort_order=payload.sort_order,
    )
