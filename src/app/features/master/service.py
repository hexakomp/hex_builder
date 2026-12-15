"""Master control plane business logic (onboarding, module toggling, templates, AI config)."""

from pathlib import Path

from hex_fastapi_core import (
    create_access_token,
    hash_secret,
    verify_secret,
)
from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.core.config import get_settings
from app.core.database import get_company_session_factory
from app.core.exceptions import (
    AlreadyExistsError,
    NotFoundError,
    UnauthorizedError,
    ValidationError,
)
from app.core.migrations import run_company_migrations
from app.features.company.auth.models import AppUser
from app.features.company.metadata.cache import invalidate_entity_cache
from app.features.company.metadata.models import SysEntity, SysField, SysView
from app.features.company.metadata.schema_manager import SchemaManagerService
from app.features.master.models import (
    Company,
    CompanyModule,
    MasterUser,
    ModuleTemplate,
    SystemConfig,
)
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


async def get_company_or_404(master_db: AsyncSession, company_id: str) -> Company:
    """Return a Company with its modules loaded, or raise NotFoundError."""
    stmt = select(Company).options(selectinload(Company.modules)).where(Company.id == company_id)
    company = (await master_db.execute(stmt)).scalar_one_or_none()
    if company is None:
        raise NotFoundError(f"Company '{company_id}' not found")
    return company


async def authenticate_master(
    master_db: AsyncSession,
    payload: MasterLoginRequest,
) -> MasterTokenResponse:
    """Authenticate hexadmin and return a Master JWT with role='hexadmin'."""
    stmt = select(MasterUser).where(MasterUser.user_id == payload.user_id)
    user = (await master_db.execute(stmt)).scalar_one_or_none()
    if (
        user is None
        or not user.is_active
        or not verify_secret(payload.password, user.password_hash)
    ):
        raise UnauthorizedError("Invalid master credentials")

    settings = get_settings()
    token = create_access_token(
        user.user_id,
        settings.to_auth_config(),
        extra_claims={"role": "hexadmin"},
    )
    return MasterTokenResponse(access_token=token)


async def list_companies(master_db: AsyncSession) -> list[CompanyRead]:
    """List all registered companies and their module entitlements."""
    stmt = select(Company).options(selectinload(Company.modules)).order_by(Company.id.asc())
    companies = list((await master_db.execute(stmt)).scalars().all())
    return [CompanyRead.model_validate(c) for c in companies]


async def create_company(
    master_db: AsyncSession,
    payload: CompanyCreateRequest,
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
                template_version=tmpl.version,
            )
        )

    await master_db.commit()

    # Initialize isolated company_db metadata tables via Alembic and create initial admin user
    await run_company_migrations(db_url)

    session_factory = await get_company_session_factory(db_url)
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

    refreshed = await get_company_or_404(master_db, company.id)
    return CompanyRead.model_validate(refreshed)


async def update_company_context(
    master_db: AsyncSession,
    company_id: str,
    payload: CompanyContextUpdate,
) -> CompanyRead:
    """Update company_context (company-specific AI instructions and business details)."""
    company = await get_company_or_404(master_db, company_id)
    company.company_context = payload.company_context
    await master_db.commit()
    refreshed = await get_company_or_404(master_db, company_id)
    return CompanyRead.model_validate(refreshed)


async def get_master_ai_instruction(master_db: AsyncSession) -> AIInstructionResponse:
    """Read the global master_ai_instruction from SystemConfig."""
    cfg = (
        await master_db.execute(
            select(SystemConfig).where(SystemConfig.key == "master_ai_instruction")
        )
    ).scalar_one_or_none()
    return AIInstructionResponse(value=cfg.value if cfg else "")


async def update_master_ai_instruction(
    master_db: AsyncSession,
    payload: AIInstructionUpdate,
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


async def list_module_templates(master_db: AsyncSession) -> list[ModuleTemplateRead]:
    """List all reusable ModuleTemplate blueprints in master_db."""
    stmt = select(ModuleTemplate).order_by(ModuleTemplate.module_code.asc())
    templates = list((await master_db.execute(stmt)).scalars().all())
    return [ModuleTemplateRead.model_validate(t) for t in templates]


async def create_module_template(
    master_db: AsyncSession,
    payload: ModuleTemplateCreate,
) -> ModuleTemplateRead:
    """Create a new ModuleTemplate blueprint in master_db (409 if module_code exists)."""
    existing = (
        await master_db.execute(
            select(ModuleTemplate).where(ModuleTemplate.module_code == payload.module_code)
        )
    ).scalar_one_or_none()
    if existing is not None:
        raise AlreadyExistsError(f"ModuleTemplate '{payload.module_code}' already exists")

    tmpl = ModuleTemplate(
        module_code=payload.module_code,
        name=payload.name,
        description=payload.description,
        blueprint_json=payload.blueprint_json,
    )
    master_db.add(tmpl)
    await master_db.commit()
    await master_db.refresh(tmpl)
    return ModuleTemplateRead.model_validate(tmpl)


async def delete_module_template(
    master_db: AsyncSession,
    module_code: str,
) -> None:
    """Delete a ModuleTemplate from master_db without touching existing company databases."""
    tmpl = (
        await master_db.execute(
            select(ModuleTemplate).where(ModuleTemplate.module_code == module_code)
        )
    ).scalar_one_or_none()
    if tmpl is None:
        raise NotFoundError(f"ModuleTemplate '{module_code}' not found")

    await master_db.execute(
        delete(CompanyModule).where(
            CompanyModule.module_code == module_code,
            CompanyModule.is_active.is_(False),
        )
    )
    await master_db.delete(tmpl)
    await master_db.commit()


async def update_module_template(
    master_db: AsyncSession,
    module_code: str,
    payload: ModuleTemplateUpdate,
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
        tmpl.version += 1
    await master_db.commit()
    await master_db.refresh(tmpl)
    return ModuleTemplateRead.model_validate(tmpl)


async def _provision_module_from_template(
    master_db: AsyncSession,
    company: Company,
    module_code: str,
) -> None:
    """Provision SysEntity, SysView, SysField, and physical SQL tables from ModuleTemplate."""
    session_factory = await get_company_session_factory(company.db_url)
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
                    is_searchable=bool(f.get("is_searchable", False)),
                    sort_order=int(f.get("sort_order", idx + 1)),
                )
                company_db.add(field)
                created_fields.append(field)

            await SchemaManagerService.ensure_entity_table(
                company_db,
                entity_code,
                created_fields,
                company_id=company.id,
            )

        await company_db.commit()


async def set_company_module_status(
    master_db: AsyncSession,
    company_id: str,
    module_code: str,
    payload: MasterModuleStatusUpdate,
) -> MasterModuleToggleResponse:
    """Idempotently set is_active for a company module and provision tables when enabled."""
    company = await get_company_or_404(master_db, company_id)
    stmt = select(CompanyModule).where(
        CompanyModule.company_id == company_id,
        CompanyModule.module_code == module_code,
    )
    module = (await master_db.execute(stmt)).scalar_one_or_none()
    if module is None:
        tmpl = (
            await master_db.execute(
                select(ModuleTemplate).where(ModuleTemplate.module_code == module_code)
            )
        ).scalar_one_or_none()
        if tmpl is None:
            raise NotFoundError(f"Module '{module_code}' not found for company '{company_id}'")
        module = CompanyModule(
            company_id=company_id,
            module_code=module_code,
            is_active=False,
            template_version=tmpl.version,
        )
        master_db.add(module)
        await master_db.flush()

    if payload.is_active:
        await _provision_module_from_template(master_db, company, module_code)
        tmpl_version = (
            await master_db.execute(
                select(ModuleTemplate.version).where(ModuleTemplate.module_code == module_code)
            )
        ).scalar_one_or_none()
        if tmpl_version is not None:
            module.template_version = tmpl_version

    module.is_active = payload.is_active
    await master_db.commit()
    await master_db.refresh(module)
    return MasterModuleToggleResponse(
        company_id=company_id,
        module_code=module.module_code,
        is_active=module.is_active,
        template_version=module.template_version,
    )


async def sync_company_module(
    master_db: AsyncSession,
    company_id: str,
    module_code: str,
) -> ModuleSyncResponse:
    """Non-destructively sync missing entities, views, and fields from ModuleTemplate."""
    company = await get_company_or_404(master_db, company_id)
    module = (
        await master_db.execute(
            select(CompanyModule).where(
                CompanyModule.company_id == company_id,
                CompanyModule.module_code == module_code,
            )
        )
    ).scalar_one_or_none()
    if module is None:
        raise NotFoundError(f"Module '{module_code}' not found for company '{company_id}'")
    if not module.is_active:
        raise ValidationError(f"Module '{module_code}' is not active for company '{company_id}'")

    tmpl = (
        await master_db.execute(
            select(ModuleTemplate).where(ModuleTemplate.module_code == module_code)
        )
    ).scalar_one_or_none()
    if tmpl is None:
        raise NotFoundError(f"ModuleTemplate '{module_code}' not found in master_db")

    entities_added = 0
    fields_added = 0
    views_added = 0

    session_factory = await get_company_session_factory(company.db_url)
    async with session_factory() as company_db:
        entities_bp = tmpl.blueprint_json.get("entities", [])
        for ent_bp in entities_bp:
            entity_code = str(ent_bp["code"])
            existing_entity = (
                await company_db.execute(select(SysEntity).where(SysEntity.code == entity_code))
            ).scalar_one_or_none()
            is_new_entity = existing_entity is None
            if is_new_entity:
                company_db.add(
                    SysEntity(
                        module_code=module_code,
                        code=entity_code,
                        label=str(ent_bp.get("label", entity_code)),
                        icon=str(ent_bp.get("icon", "file-text")),
                    )
                )
                entities_added += 1

            existing_views = set(
                (
                    await company_db.execute(
                        select(SysView.view_type).where(SysView.entity_code == entity_code)
                    )
                )
                .scalars()
                .all()
            )
            for v in ent_bp.get("views", []):
                vtype = str(v["view_type"])
                if vtype not in existing_views:
                    company_db.add(
                        SysView(
                            entity_code=entity_code,
                            view_type=vtype,
                            config_json=dict(v.get("config_json", {})),
                        )
                    )
                    existing_views.add(vtype)
                    views_added += 1

            existing_field_keys = set(
                (
                    await company_db.execute(
                        select(SysField.key).where(SysField.entity_code == entity_code)
                    )
                )
                .scalars()
                .all()
            )
            new_fields: list[SysField] = []
            for idx, f in enumerate(ent_bp.get("fields", [])):
                fkey = str(f["key"])
                if fkey not in existing_field_keys:
                    field = SysField(
                        entity_code=entity_code,
                        key=fkey,
                        label=str(f.get("label", fkey)),
                        field_type=str(f.get("field_type", "text")),
                        options_json=f.get("options_json"),
                        required=bool(f.get("required", False)),
                        is_searchable=bool(f.get("is_searchable", False)),
                        sort_order=int(f.get("sort_order", idx + 1)),
                    )
                    company_db.add(field)
                    new_fields.append(field)
                    existing_field_keys.add(fkey)
                    fields_added += 1

            if is_new_entity or new_fields:
                await SchemaManagerService.ensure_entity_table(
                    company_db,
                    entity_code,
                    new_fields,
                    company_id=company_id,
                )

        await company_db.commit()

    module.template_version = tmpl.version
    await master_db.commit()
    return ModuleSyncResponse(
        company_id=company_id,
        module_code=module_code,
        entities_added=entities_added,
        fields_added=fields_added,
        views_added=views_added,
        synced_version=tmpl.version,
    )


async def create_company_entity(
    master_db: AsyncSession,
    company_id: str,
    payload: MasterEntityCreateRequest,
) -> MasterEntityCreateResponse:
    """Create SysEntity, SysView, SysField metadata and the physical SQL table in company_db."""
    company = await get_company_or_404(master_db, company_id)
    session_factory = await get_company_session_factory(company.db_url)

    async with session_factory() as company_db:
        existing = (
            await company_db.execute(select(SysEntity).where(SysEntity.code == payload.code))
        ).scalar_one_or_none()
        if existing is not None:
            raise AlreadyExistsError(
                f"Entity '{payload.code}' already exists for company '{company_id}'"
            )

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
                is_searchable=f.is_searchable,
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

        await SchemaManagerService.ensure_entity_table(
            company_db,
            payload.code,
            created_fields,
            company_id=company_id,
        )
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


async def delete_company_entity(
    master_db: AsyncSession,
    company_id: str,
    entity_code: str,
) -> None:
    """Delete entity metadata from company_db without dropping the physical table."""
    company = await get_company_or_404(master_db, company_id)
    session_factory = await get_company_session_factory(company.db_url)

    async with session_factory() as company_db:
        entity = (
            await company_db.execute(select(SysEntity).where(SysEntity.code == entity_code))
        ).scalar_one_or_none()
        if entity is None:
            raise NotFoundError(f"Entity '{entity_code}' not found for company '{company_id}'")

        await company_db.execute(delete(SysField).where(SysField.entity_code == entity_code))
        await company_db.execute(delete(SysView).where(SysView.entity_code == entity_code))
        await company_db.delete(entity)
        await company_db.commit()
    invalidate_entity_cache(company_id, entity_code)


async def add_company_entity_field(
    master_db: AsyncSession,
    company_id: str,
    entity_code: str,
    payload: MasterFieldCreate,
) -> MasterFieldCreateResponse:
    """Add a SysField to an entity and ALTER TABLE ADD COLUMN in company_db."""
    company = await get_company_or_404(master_db, company_id)
    session_factory = await get_company_session_factory(company.db_url)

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
            is_searchable=payload.is_searchable,
            sort_order=payload.sort_order,
        )
        company_db.add(field)
        await SchemaManagerService.add_field_column(
            company_db,
            entity_code,
            field,
            company_id=company_id,
        )
        await company_db.commit()

    return MasterFieldCreateResponse(
        company_id=company_id,
        entity_code=entity_code,
        key=payload.key,
        label=payload.label,
        field_type=payload.field_type,
        required=payload.required,
        is_searchable=payload.is_searchable,
        sort_order=payload.sort_order,
    )
