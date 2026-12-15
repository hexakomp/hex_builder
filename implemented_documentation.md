# Hex Builder ERP — Implemented Documentation

## 1. Executive Summary

**Hex Builder ERP** (`hex-builder`) is a multi-company, metadata-driven Enterprise Resource Planning (ERP) platform consisting of an async **FastAPI** backend (`src/app/`) and a cross-platform **Flutter** frontend (`frontend/`).

Key architectural pillars:
- **Two-Tier Database Isolation:** A central **Master Database** (`master_db`, default `data/master.db`) stores company registries, module entitlements, reusable module blueprints (`ModuleTemplate`), global AI system instructions (`SystemConfig`), and `Hexadmin` credentials (`MasterUser`). Each onboarded company receives its own isolated **Company Database** (`company_db`, e.g. `data/companies/<company_id>.db` or PostgreSQL database) resolved per request via the `X-Company-ID` header or subdomain.
- **Physical SQL Tables per Entity (No EAV/JSON Blobs):** Every dynamic business entity is backed by a real physical SQL table in `company_db` managed by `SchemaManagerService` using SQLAlchemy DDL (`CREATE TABLE` and `ALTER TABLE ADD COLUMN`).
- **Clean-Slate On-Demand Provisioning:** `seed.py` initializes only `master.db` (`hexadmin` and `master_ai_instruction`, with zero hardcoded module blueprints). `Hexadmin` creates `ModuleTemplate` blueprints dynamically via API; when `Hexadmin` creates a company, its `company_db` starts with core system tables only, and physical entity tables plus `SysEntity` / `SysView` / `SysField` metadata are provisioned automatically when `Hexadmin` toggles a module ON.
- **Hexadmin Master Control Plane (`/api/v1/master/...`):** Dedicated Master JWT (`role: "hexadmin"`) endpoints to onboard companies, toggle modules, edit `ModuleTemplate` blueprints, configure global and per-company AI instructions, and add custom entities or fields.
- **Unified AI Coworker & Text-to-Form Copilot (`POST /api/v1/ai/assist`):** Powered by an OpenAI-compatible `AsyncOpenAI` client, injecting `master_ai_instruction`, `company_context`, and unlocked `SysEntity`/`SysField` schemas to return structured actions (`chat_reply`, `open_and_fill`, `patch_form`, or `module_locked`).
- **Cross-Platform Flutter UI (`hex_erp`):** Built with Riverpod, GoRouter, and `ApiClient`, featuring dynamic sidebar navigation from `/bootstrap`, metadata-driven `DynamicListScreen`, `DynamicKanbanScreen` (drag-and-drop), `DynamicFormScreen`, a persistent right-hand AI Chat side panel synced via `activeFormContextProvider`, and a `/master` Hexadmin Portal.

---

## 2. `.agents` Specification History & Evolution

The `.agents/` directory documents the phased specification and refactoring of the project:

1. **[python_fastapi.md](file:///.agents/python_fastapi.md) — Initial Multi-Tenant Backend:**
   - Defined the initial two-tier `uv` + `hex-fastapi-core` FastAPI architecture (`MasterBase`, `AppUser`, `SysEntity`, `SysView`, `SysField`), dynamic Pydantic validation (`pydantic.create_model`), `/api/v1/bootstrap`, `/api/v1/views/...`, `/api/v1/data/...`, and `/api/v1/ai/assist`.
   - Originally used `tenant_id` / `X-Tenant-ID`, `slug` naming, and a single `EntityRecord` JSON table.
2. **[implement_change1.md](file:///.agents/implement_change1.md) — Terminology Refactor, Physical SQL Tables & Hexadmin:**
   - Replaced `tenant` / `X-Tenant-ID` / `*_slug` with `company` / `X-Company-ID` / `*_code`.
   - Replaced the `EntityRecord` JSON table with real physical SQL tables per entity via `SchemaManagerService` (`src/app/services/schema_manager.py`) and table reflection in `data_service.py`.
   - Introduced `MasterUser` (`hexadmin`), `SystemConfig` (`master_ai_instruction`), `Company.company_context`, and `/api/v1/master/...` endpoints; moved module toggling strictly under `Hexadmin`.
3. **[implement_change2.md](file:///.agents/implement_change2.md) — Smart AI Coworker & Q&A:**
   - Upgraded `POST /api/v1/ai/assist` and `ai_service.py` to inject `master_ai_instruction` + `company.company_context` + unlocked schemas.
   - Added `chat_reply` action and mandatory `reply` field in `AIAssistResponse` so the AI handles both general business/ERP Q&A and form creation/patching.
4. **[implement_change3.md](file:///.agents/implement_change3.md) — Clean-Slate Seeding & On-Demand Module Blueprints:**
   - Added `ModuleTemplate` in `master_db` (`models/master.py`) plus `GET /api/v1/master/module-templates` and `PUT /api/v1/master/module-templates/{module_code}`.
   - Updated `seed.py` to initialize `master.db` only (no hardcoded `demo-company`), and updated `POST /api/v1/master/companies` and `toggle_company_module` to provision `SysEntity`/`SysView`/`SysField` and physical SQL tables on demand when a module is enabled.
5. **[implement_flutter.md](file:///.agents/implement_flutter.md) — Initial Flutter Template Customization:**
   - Customized `hex-flutter-template` into `hex_erp` (`frontend/pubspec.yaml`), configured `AppConfig`, `ApiClient`, `bootstrapProvider`, `DynamicListScreen`, `DynamicKanbanScreen`, `DynamicFormScreen`, and `ModulesScreen`.
6. **[implement_change4.md](file:///.agents/implement_change4.md) — Flutter AI Side Panel, `Company ID` & Master Portal:**
   - Refactored `tenant_id` / `X-Tenant-ID` to `company_id` / `X-Company-ID` in `StorageService`, `ApiClient`, and Login UI.
   - Moved AI Copilot into the right-hand `ai_chat` side panel wired to `activeFormContextProvider` (`open_and_fill`, `patch_form`, `chat_reply`, `module_locked`).
   - Made `/modules` read-only for company users and built `/master/login` and `/master` (`MasterDashboardScreen`) for `Hexadmin`.
7. **[implement_change5.md](file:///.agents/implement_change5.md) — Repo Hygiene & Feature-First Backend Refactor:**
   - Added `*.db` / `*.sqlite*` to `.gitignore`, configured `ruff` linting & formatting in `pyproject.toml`, enabled strict analyzer modes (`strict-casts`, `strict-inference`, `strict-raw-types`) and lint rules (`always_declare_return_types`, `unawaited_futures`) in `frontend/analysis_options.yaml`, and renamed `implemented_documention.md` to `implemented_documentation.md`.
   - Reorganized `src/app/` from layer-based folders (`models/`, `routers/`, `schemas/`, `services/`) into `core/` (including `exceptions.py`) and feature-first modules under `features/master/` and `features/company/` (`auth/`, `metadata/`, `data/`, `ai/`), extracting master business logic into `features/master/service.py`.
8. **[implement_change6.md](file:///.agents/implement_change6.md) — 100% Dynamic Entities (Zero Hardcoding):**
   - Stripped hardcoded `accounting` (`invoices`) and `tickets` (`tickets`) blueprints from `seed.py`; `seed.py` now initializes only `hexadmin` and `master_ai_instruction`.
   - Added `POST /api/v1/master/module-templates` (with `blueprint_json` entity/field/view validation and `409 Conflict` on duplicate `module_code`), `DELETE /api/v1/master/module-templates/{module_code}`, and `DELETE /api/v1/master/companies/{company_id}/entities/{entity_code}` (non-destructive to physical SQL tables), and updated `toggle_company_module` to auto-create `CompanyModule` rows on demand for any `ModuleTemplate`.
   - Removed all hardcoded `invoices`, `tickets`, `accounting`, and `demo-company` references from `src/app/` and `frontend/lib/` (default `COMPANY_ID = ''`, generic icon mapping in `AppSidebar`, dynamic `ModulesScreen` backed by `bootstrap.modules` with clean empty states).
9. **[implement_change7.md](file:///.agents/implement_change7.md) — Security & Auth Hardening:**
   - Embedded `"company_id": company.id` into every company-scoped `access_token` and `refresh_token` issued by `/api/v1/auth/signup`, `/api/v1/auth/login`, `/api/v1/auth/login/pin`, and `/api/v1/auth/refresh`, and enforced strict `company_id == resolved_company.id` verification (`403 Forbidden` on missing or mismatched `company_id`) in `get_current_user`, `/api/v1/auth/refresh`, and `/api/v1/auth/logout` while keeping `get_current_master_user` unaffected.
   - Migrated Flutter token persistence (`auth_token`, `refresh_token`, `master_auth_token`) in `StorageService` from plaintext `SharedPreferences` to `flutter_secure_storage` with automatic legacy key migration on startup and in-memory token cache hydration for synchronous callers.

10. **[implement_change8.md](file:///.agents/implement_change8.md) — Data Integrity & API Completeness:**
    - Updated `SchemaManagerService` (`sa_column_type`) to map `currency` fields to `sqlalchemy.Numeric(14, 2)` (keeping `number` / `float` on `Float`), updated `build_dynamic_model` to validate `currency` fields as quantized `Decimal` (`CurrencyDecimal`), and formatted `Decimal` values in `RecordResponse.data` as fixed 2-decimal strings (`"123.45"`).
    - Added the `is_deleted` system column (`Boolean`, `server_default=text("0")`, `nullable=False`) to newly created physical entity tables, added `GET /api/v1/data/{entity_code}/{record_id}` and soft-delete `DELETE /api/v1/data/{entity_code}/{record_id}` (`204 No Content`), filtered out soft-deleted rows in `query_records` and `patch_record`, and added delete actions with confirmation dialogs in Flutter `DynamicListScreen` and `DynamicFormScreen`.
    - Replaced `POST /api/v1/master/companies/{company_id}/modules/{module_code}/toggle` with idempotent `PATCH /api/v1/master/companies/{company_id}/modules/{module_code}` (`MasterModuleStatusUpdate`: `{"is_active": bool}`), and updated `MasterRepository` and `MasterDashboardScreen` accordingly.
11. **[implement_change9.md](file:///.agents/implement_change9.md) — Performance, Migrations & Template Sync:**
    - Added [cache.py](file:///src/app/features/company/metadata/cache.py) to cache reflected SQLAlchemy `Table` objects and runtime Pydantic models (`build_dynamic_model`) per `(company_id, entity_code)` with automatic invalidation on `SchemaManagerService` DDL (`CREATE TABLE`, `ALTER TABLE ADD COLUMN`) and entity creation/deletion.
    - Bounded `_company_engines` and `_company_session_factories` in [database.py](file:///src/app/core/database.py) with an `OrderedDict`-based LRU cache (`MAX_COMPANY_ENGINES`, default `50`) that asynchronously disposes evicted engines (`await engine.dispose()`).
    - Added `is_searchable: Mapped[bool]` (default `False`) to `SysField` and its Pydantic schemas, created SQL indexes (`ix_<entity_code>_<key>`) on `is_searchable=True` columns in `SchemaManagerService`, and updated `query_records` to run `ilike` only against `is_searchable=True` columns (skipping `ilike` when none are marked searchable).
    - Added **Alembic** (`alembic.ini`, `alembic/master/`, `alembic/company/`) with baseline revisions for `MasterBase` and `company_db` core `Base` tables (ignoring dynamic physical entity tables via `include_object`), plus [migrations.py](file:///src/app/core/migrations.py) (`run_company_migrations`) used during company onboarding.
    - Added `ModuleTemplate.version` (default `1`, auto-incremented on `PUT /api/v1/master/module-templates/{module_code}`) and `CompanyModule.template_version` (default `1`), plus `POST /api/v1/master/companies/{company_id}/modules/{module_code}/sync` for non-destructive template-to-company sync.
12. **[implement_change10.md](file:///.agents/implement_change10.md) — Automated Python Backend API Testing (`tests/`):**
    - Configured `pytest`, `pytest-asyncio` (`asyncio_mode = "auto"`, `asyncio_default_fixture_loop_scope = "function"`), and `httpx` in [pyproject.toml](file:///pyproject.toml).
    - Built [conftest.py](file:///tests/conftest.py) with `isolated_db` (per-test `tmp_path` `master.db` and `companies/*.db`, metadata cache clearing, and engine disposal on teardown), `async_client` (`ASGITransport(app=app)`), `hexadmin_headers`, `create_test_company`, and `company_auth_headers`.
    - Added 10 API tests across [test_master_api.py](file:///tests/master/test_master_api.py), [test_auth_isolation.py](file:///tests/company/test_auth_isolation.py), [test_metadata_and_data.py](file:///tests/company/test_metadata_and_data.py), and [test_ai_assist.py](file:///tests/company/test_ai_assist.py) (with `AsyncOpenAI` mocked).
    - Fixed `delete_module_template` in [service.py](file:///src/app/features/master/service.py) to delete inactive `CompanyModule` rows (`is_active == False`) for the deleted `module_code` while preserving active `CompanyModule` rows.
13. **[implement_change11.md](file:///.agents/implement_change11.md) — Phase 2 Relational Field Types Specification (Design Only):**
    - Authored [phase2_relationships_spec.md](file:///.agents/phase2_relationships_spec.md) defining the Phase 2 design for `relation` (many-to-one FK lookup) and `subform` (one-to-many master-detail child tables) without modifying runtime source code.
    - Specified `SysField.config_json` (keeping `options_json` strictly for `dropdown` lists) and `SysEntity.is_child_only` (to hide child tables from `/api/v1/bootstrap` navigation), physical SQL FK/index DDL in `SchemaManagerService`, soft-delete `on_delete` (`RESTRICT` / `SET NULL`) enforcement, batched `_display` label hydration, atomic parent+child CRUD transactions, Flutter `SearchableDropdown` / `SubformTableField` rendering, `/api/v1/ai/assist` `_lookup` resolution, and a 4-milestone implementation plan.

---

## 3. Codebase Architecture (Point-Wise)

### 3.1 Backend (`src/app/`)

- **Configuration & App Entry:**
  - [config.py](file:///src/app/core/config.py): `Settings` (`pydantic-settings`) loading `.env` for `APP_NAME`, `DEBUG`, `MASTER_DATABASE_URL`, `COMPANY_DB_DIR`, `MAX_COMPANY_ENGINES` (default `50`), `JWT_SECRET_KEY`, `JWT_ALGORITHM`, `ACCESS_TOKEN_EXPIRE_MINUTES`, `REFRESH_TOKEN_EXPIRE_DAYS`, `LLM_BASE_URL`, `LLM_API_KEY`, `LLM_MODEL`, and `CORS_ORIGINS`.
  - [main.py](file:///src/app/main.py): Initializes `FastAPI`, calls `register_exception_handlers(app)` and adds CORS middleware, mounts `master_router`, `auth_router` (`/api/v1/auth`), `users_router` (`/api/v1/users`), `metadata_router`, `data_router`, `ai_router`, and `GET /health`. Disposes all SQLAlchemy engines on shutdown.
- **Core (`src/app/core/`):**
  - [database.py](file:///src/app/core/database.py): Manages `master_engine` / `master_session_factory` and maintains a bounded `OrderedDict` LRU cache (`MAX_COMPANY_ENGINES`) of per-company `AsyncEngine` and `async_sessionmaker` instances in `_company_engines` / `_company_session_factories` (disposing evicted engines via `await engine.dispose()`). `resolve_company` resolves `Company` from `X-Company-ID` header (or host subdomain), and `get_company_db` yields an `AsyncSession` for that company's DB.
  - [migrations.py](file:///src/app/core/migrations.py): Programmatic Alembic helpers (`run_company_migrations`, `run_master_migrations`) bound to `alembic.ini` (`alembic/master/` and `alembic/company/`).
  - [security.py](file:///src/app/core/security.py): Configures `user_service = UserService(AppUser)`, `get_current_user` (decodes company-scoped JWT and enforces strict `company_id == resolved_company.id`, raising `403 Forbidden` on mismatch), `require_admin_user`, and `get_current_master_user` (validates Master JWT with `role == "hexadmin"` against `master_db.MasterUser`).
  - [exceptions.py](file:///src/app/core/exceptions.py): Centralizes and re-exports `hex_fastapi_core` exception classes (`AlreadyExistsError`, `ForbiddenError`, `NotFoundError`, `UnauthorizedError`, `ValidationError`) and `register_exception_handlers`.
- **Master Feature (`src/app/features/master/`):**
  - [models.py](file:///src/app/features/master/models.py): `MasterBase` with `Company` (`companies`), `CompanyModule` (`company_modules`), `ModuleTemplate` (`module_templates`), `SystemConfig` (`system_configs`), and `MasterUser` (`master_users`).
  - [schemas.py](file:///src/app/features/master/schemas.py): Pydantic request/response schemas for master auth, companies, module templates, AI instructions, module toggling, and custom entity/field creation.
  - [service.py](file:///src/app/features/master/service.py): Master business logic (`authenticate_master`, `list_companies`, `create_company`, `update_company_context`, `get_master_ai_instruction`, `update_master_ai_instruction`, `list_module_templates`, `update_module_template`, `set_company_module_status`, `create_company_entity`, `add_company_entity_field`).
  - [router.py](file:///src/app/features/master/router.py): Thin `/api/v1/master/...` FastAPI routes delegating to `service.py`.
- **Company Features (`src/app/features/company/`):**
  - `auth/` ([models.py](file:///src/app/features/company/auth/models.py), [schemas.py](file:///src/app/features/company/auth/schemas.py), [router.py](file:///src/app/features/company/auth/router.py)): `AppUser` (`users`, extending `BaseUser` with `full_name` and `role`), `AppUserCreate`/`AppUserUpdate`/`AppUserRead`, company-bound `auth_router` (`/api/v1/auth/signup`, `/login`, `/login/pin`, `/refresh`, `/logout` embedding and verifying `company_id`), and `hex_fastapi_core` `users_router` wiring.
  - `metadata/` ([models.py](file:///src/app/features/company/metadata/models.py), [schemas.py](file:///src/app/features/company/metadata/schemas.py), [cache.py](file:///src/app/features/company/metadata/cache.py), [schema_manager.py](file:///src/app/features/company/metadata/schema_manager.py), [service.py](file:///src/app/features/company/metadata/service.py), [router.py](file:///src/app/features/company/metadata/router.py)): `SysEntity`, `SysView`, `SysField` (with `is_searchable`) models; in-memory `Table` & dynamic Pydantic model cache with DDL/metadata invalidation; `SchemaManagerService` (SQL identifier validation, `CREATE TABLE` / `ALTER TABLE ADD COLUMN`, and `is_searchable` index creation); `metadata_service` (`get_bootstrap_data`, `get_view_config`, `build_dynamic_model`); and `/api/v1/bootstrap` & `/api/v1/views/{entity_code}/{view_type}` routes.
  - `data/` ([schemas.py](file:///src/app/features/company/data/schemas.py), [service.py](file:///src/app/features/company/data/service.py), [router.py](file:///src/app/features/company/data/router.py)): Physical SQL table reflection (`Table(..., autoload_with=sync_conn)`), `query_records`, `get_record`, `create_record`, `patch_record`, `delete_record` (soft delete via `is_deleted`), `Decimal` currency formatting, and `/api/v1/data/...` routes.
  - `ai/` ([schemas.py](file:///src/app/features/company/ai/schemas.py), [service.py](file:///src/app/features/company/ai/service.py), [router.py](file:///src/app/features/company/ai/router.py)): `AIAssistRequest` / `AIAssistResponse`, `run_ai_assist` (`AsyncOpenAI` JSON mode with `master_ai_instruction`, `company_context`, and unlocked/locked schemas), and `POST /api/v1/ai/assist`.
- **Seed Script, Testing & Tooling:**
  - [seed.py](file:///src/app/seed.py): Idempotently initializes `master_db` with `hexadmin` (`hexadmin` / `hexadmin123`) and `master_ai_instruction` in `SystemConfig` (no hardcoded module templates).
  - [pyproject.toml](file:///pyproject.toml): Manages dependencies via `uv`, includes `ruff` (`E`, `F`, `I`, `UP`, `B`, `SIM`, line length `100`, target `py312`) and `pytest` / `pytest-asyncio` / `httpx` (`asyncio_mode = "auto"`, `testpaths = ["tests"]`).
  - `tests/`: Automated backend API suite ([conftest.py](file:///tests/conftest.py), [test_master_api.py](file:///tests/master/test_master_api.py), [test_auth_isolation.py](file:///tests/company/test_auth_isolation.py), [test_metadata_and_data.py](file:///tests/company/test_metadata_and_data.py), [test_ai_assist.py](file:///tests/company/test_ai_assist.py)) running against isolated per-test `tmp_path` SQLite databases.

### 3.2 Frontend (`frontend/lib/`)

- **Core Layer (`frontend/lib/core/`):**
  - `config/`: [app_config.dart](file:///frontend/lib/core/config/app_config.dart) (`API_BASE_URL`, `COMPANY_ID` default `''`, `apiTimeout: 15s`), [api_endpoints.dart](file:///frontend/lib/core/config/api_endpoints.dart), [app_strings.dart](file:///frontend/lib/core/config/app_strings.dart).
  - `network/`: [api_client.dart](file:///frontend/lib/core/network/api_client.dart) automatically injects `X-Company-ID` and `Authorization: Bearer <token>` from `StorageService`, handles timeouts/errors via `ApiException`.
  - `services/`: [storage_service.dart](file:///frontend/lib/core/services/storage_service.dart) persists sensitive tokens (`auth_token`, `refresh_token`, `master_auth_token`) in `FlutterSecureStorage` (with startup migration from legacy `SharedPreferences` keys and an in-memory token cache) and non-sensitive settings (`auth_user_json`, `company_id`, `is_dark_mode`) in `SharedPreferences`.
  - `widgets/`: [app_shell.dart](file:///frontend/lib/core/widgets/app_shell.dart) renders the persistent desktop sidebar, top bar, mobile drawers, and collapsible right-hand `AiChatSidebar`.
- **Routing (`frontend/lib/app.dart`):**
  - [app.dart](file:///frontend/lib/app.dart): `GoRouter` with separate auth guards for `/master/*` (`masterAuthProvider`) and company routes (`authProvider`). Routes: `/login`, `/register`, `/master/login`, `/master`, and `ShellRoute` children `/dashboard`, `/modules`, `/app/:entity`, `/app/:entity/kanban`, `/app/:entity/new`, `/app/:entity/:id`, `/entities`.
- **Feature Modules (`frontend/lib/features/`):**
  - `auth/`: Company login (password & PIN) + Company ID input, backed by `/auth/login`, `/auth/login/pin`, `/auth/signup`, and `/users/me`.
  - `metadata/`: `bootstrapProvider` and `viewConfigProvider` fetching `/bootstrap` and `/views/:entity/:viewType`.
  - `entity/`: `DynamicListScreen` (`DataTable` on `>= 800px`, `AppListView` on `< 800px`, row/card delete with confirmation), `DynamicKanbanScreen` (`LongPressDraggable` + `DragTarget` firing `PATCH /data/:entity/:id`), and `DynamicFormScreen` (dynamic field widgets synced with `activeFormContextProvider` and edit-mode delete with confirmation).
  - `ai_chat/`: `AiChatSidebar`, `aiChatMessagesProvider`, `activeFormContextProvider`, and `AiAssistService` calling `POST /api/v1/ai/assist` and dispatching `open_and_fill` navigation or `patch_form` state updates.
  - `master/`: `MasterLoginScreen`, `MasterDashboardScreen`, `MasterRepository`, and `MasterAuthProvider` for `Hexadmin` operations.
  - `modules/`: Read-only `ModulesScreen` showing active/locked status badges and directing users to `Hexadmin`.

---

## 4. Workflows

### 4.1 Clean-Slate Seeding & Company Provisioning Workflow

```mermaid
flowchart TD
    A["Run uv run python -m app.seed"] --> B["Initialize master.db: hexadmin, master_ai_instruction, ModuleTemplates"]
    B --> C["Hexadmin logs in: POST /api/v1/master/auth/login"]
    C --> D["Create Company: POST /api/v1/master/companies"]
    D --> E["master.db: Company + CompanyModules (is_active=false)"]
    D --> F["company_db: Core tables (users, sys_entities, sys_views, sys_fields) + admin AppUser"]
    E --> G["Hexadmin sets module status: PATCH /api/v1/master/companies/{id}/modules/{code}"]
    G --> H["Read ModuleTemplate.blueprint_json"]
    H --> I["Insert SysEntity, SysView, SysField into company_db"]
    I --> J["SchemaManagerService: CREATE TABLE in company_db"]
```

1. **Seed (`seed.py`):** Creates `master_db` tables, seeds `hexadmin`, `master_ai_instruction`, and `accounting` / `tickets` `ModuleTemplate` blueprints. No company databases are created.
2. **Company Onboarding (`POST /api/v1/master/companies`):** Creates `Company` and `CompanyModule` rows (`is_active=False` for every `ModuleTemplate`), initializes the company's isolated DB (`Base.metadata.create_all`), and inserts the initial `admin` `AppUser`.
3. **Module Activation (`PATCH /api/v1/master/companies/{company_id}/modules/{module_code}`):** Idempotent status update accepting `{"is_active": bool}`. When `is_active` is `True`, `_provision_module_from_template` checks if `SysEntity` rows for `module_code` already exist; if not, it reads `ModuleTemplate.blueprint_json`, inserts `SysEntity`, `SysView`, and `SysField` rows, and runs `SchemaManagerService.ensure_entity_table` to create the physical SQL tables. When `is_active` is `False`, it locks API access while preserving existing tables and data.

### 4.2 Company User & Metadata-Driven UI Workflow

1. **Authentication:** User enters `Company ID`, `User ID`, and `Password` (or `PIN`) on `/login`. `ApiClient` sends `X-Company-ID` on `POST /api/v1/auth/login` (or `/auth/login/pin`), stores `access_token`, `refresh_token`, and `company_id`, then fetches `/api/v1/users/me`.
2. **Bootstrap:** `bootstrapProvider` calls `GET /api/v1/bootstrap`. Backend checks `master_db.company_modules` (`is_active == True`) and returns unlocked modules and `SysEntity` navigation items for `AppSidebar`.
3. **View & Data Rendering:**
   - Navigating to `/app/:entity` fetches `GET /api/v1/views/:entity/list` and `POST /api/v1/data/:entity/query`.
   - Switching to `/app/:entity/kanban` fetches `GET /api/v1/views/:entity/kanban`; dragging a card between columns fires `PATCH /api/v1/data/:entity/:id` with the updated `group_by` field (e.g. `{"status": "Resolved"}`).
   - Opening `/app/:entity/new` or `/app/:entity/:id` fetches `GET /api/v1/views/:entity/form`, builds form controls from `fields`, and saves via `POST /api/v1/data/:entity` or `PATCH /api/v1/data/:entity/:id`.

### 4.3 Unified AI Coworker & Text-to-Form Workflow

```mermaid
sequenceDiagram
    participant U as User (Flutter UI)
    participant P as activeFormContextProvider
    participant B as FastAPI (/api/v1/ai/assist)
    participant L as OpenAI-Compatible LLM

    U->>P: Read {activeEntity, currentData}
    U->>B: POST /ai/assist {text, active_entity, current_data}
    B->>B: Load master_ai_instruction + company_context + unlocked schemas
    B->>L: System prompt + user text (json_object)
    L-->>B: {action, reply, target_entity, patch_data}
    B-->>U: AIAssistResponse
    alt action == "open_and_fill"
        U->>U: GoRouter -> /app/{target_entity}/new (extra: patch_data)
    else action == "patch_form"
        U->>P: applyPatch(patch_data) (updates only patched fields)
    else action == "chat_reply" or "module_locked"
        U->>U: Render reply in AI Chat sidebar
    end
```

---

## 5. API Endpoints, Inputs & Outputs (JSON Schemas)

All endpoints are served under `http://localhost:8000` (default).
- **Company-scoped endpoints** require `X-Company-ID: <company_id>` (or matching host subdomain) and `Authorization: Bearer <company_access_token>` (except `/auth/signup`, `/auth/login`, `/auth/login/pin`, `/auth/refresh`).
- **Master endpoints** (`/api/v1/master/...`) require `Authorization: Bearer <master_access_token>` with `role: "hexadmin"` (except `/master/auth/login`).

### 5.1 Health

#### `GET /health`
- **Auth:** None
- **Output (`200 OK`):**
```json
{
  "type": "object",
  "properties": {
    "status": { "type": "string", "example": "ok" }
  },
  "required": ["status"]
}
```

---

### 5.2 Hexadmin Master Control Plane (`/api/v1/master`)

#### `POST /api/v1/master/auth/login`
- **Auth:** None
- **Input (`MasterLoginRequest`):**
```json
{
  "type": "object",
  "properties": {
    "user_id": { "type": "string", "minLength": 1, "maxLength": 64 },
    "password": { "type": "string", "minLength": 1 }
  },
  "required": ["user_id", "password"]
}
```
- **Output (`200 OK`, `MasterTokenResponse`):**
```json
{
  "type": "object",
  "properties": {
    "access_token": { "type": "string" },
    "token_type": { "type": "string", "default": "bearer" },
    "role": { "type": "string", "default": "hexadmin" }
  },
  "required": ["access_token"]
}
```

#### `GET /api/v1/master/companies`
- **Auth:** Master JWT (`hexadmin`)
- **Output (`200 OK`, `array[CompanyRead]`):**
```json
{
  "type": "array",
  "items": {
    "type": "object",
    "properties": {
      "id": { "type": "string" },
      "name": { "type": "string" },
      "subdomain": { "type": "string" },
      "db_url": { "type": "string" },
      "company_context": { "type": ["string", "null"] },
      "modules": {
        "type": "array",
        "items": {
          "type": "object",
          "properties": {
            "module_code": { "type": "string" },
            "is_active": { "type": "boolean" },
            "template_version": { "type": "integer", "default": 1 }
          },
          "required": ["module_code", "is_active"]
        }
      }
    },
    "required": ["id", "name", "subdomain", "db_url", "modules"]
  }
}
```

#### `POST /api/v1/master/companies`
- **Auth:** Master JWT (`hexadmin`)
- **Input (`CompanyCreateRequest`):**
```json
{
  "type": "object",
  "properties": {
    "id": { "type": "string", "minLength": 2, "maxLength": 64, "pattern": "^[a-z0-9][a-z0-9_-]*$" },
    "name": { "type": "string", "minLength": 1, "maxLength": 200 },
    "subdomain": { "type": "string", "minLength": 2, "maxLength": 100, "pattern": "^[a-z0-9][a-z0-9-]*$" },
    "db_url": { "type": ["string", "null"], "maxLength": 500 },
    "company_context": { "type": ["string", "null"] },
    "admin_user_id": { "type": "string", "minLength": 2, "maxLength": 64, "default": "admin" },
    "admin_password": { "type": "string", "minLength": 4, "default": "admin123" },
    "admin_full_name": { "type": "string", "maxLength": 200, "default": "Company Admin" },
    "admin_pin": { "type": "string", "minLength": 4, "maxLength": 12, "default": "1234" }
  },
  "required": ["id", "name", "subdomain"]
}
```
- **Output (`201 Created`, `CompanyRead`):** Same object schema as items in `GET /api/v1/master/companies`.

#### `PATCH /api/v1/master/companies/{company_id}/context`
- **Auth:** Master JWT (`hexadmin`)
- **Input (`CompanyContextUpdate`):**
```json
{
  "type": "object",
  "properties": {
    "company_context": { "type": ["string", "null"] }
  }
}
```
- **Output (`200 OK`, `CompanyRead`):** Updated `CompanyRead` object.

#### `GET /api/v1/master/ai-instruction`
- **Auth:** Master JWT (`hexadmin`)
- **Output (`200 OK`, `AIInstructionResponse`):**
```json
{
  "type": "object",
  "properties": {
    "key": { "type": "string", "default": "master_ai_instruction" },
    "value": { "type": "string" }
  },
  "required": ["value"]
}
```

#### `PUT /api/v1/master/ai-instruction`
- **Auth:** Master JWT (`hexadmin`)
- **Input (`AIInstructionUpdate`):**
```json
{
  "type": "object",
  "properties": {
    "value": { "type": "string" }
  },
  "required": ["value"]
}
```
- **Output (`200 OK`, `AIInstructionResponse`):** Same as `GET /api/v1/master/ai-instruction`.

#### `GET /api/v1/master/module-templates`
- **Auth:** Master JWT (`hexadmin`)
- **Output (`200 OK`, `array[ModuleTemplateRead]`):**
```json
{
  "type": "array",
  "items": {
    "type": "object",
    "properties": {
      "module_code": { "type": "string" },
      "name": { "type": "string" },
      "description": { "type": "string" },
      "version": { "type": "integer", "default": 1 },
      "blueprint_json": { "type": "object" }
    },
    "required": ["module_code", "name", "description", "blueprint_json"]
  }
}
```

#### `POST /api/v1/master/module-templates`
- **Auth:** Master JWT (`hexadmin`)
- **Input (`ModuleTemplateCreate`):** `module_code`, `name`, `description`, and optional `blueprint_json` (validated when `entities` is provided).
- **Output (`201 Created`, `ModuleTemplateRead`):** Created `ModuleTemplateRead` object (`409 Conflict` if `module_code` already exists).

#### `PUT /api/v1/master/module-templates/{module_code}`
- **Auth:** Master JWT (`hexadmin`)
- **Input (`ModuleTemplateUpdate`):**
```json
{
  "type": "object",
  "properties": {
    "name": { "type": "string", "minLength": 1, "maxLength": 120 },
    "description": { "type": "string", "default": "" },
    "blueprint_json": { "type": "object", "default": {} }
  },
  "required": ["name"]
}
```
- **Output (`200 OK`, `ModuleTemplateRead`):** Updated `ModuleTemplateRead` object.

#### `DELETE /api/v1/master/module-templates/{module_code}`
- **Auth:** Master JWT (`hexadmin`)
- **Output (`204 No Content`):** Deletes the `ModuleTemplate` from `master_db` (`404` if not found; non-destructive to existing company databases).

#### `PATCH /api/v1/master/companies/{company_id}/modules/{module_code}`
- **Auth:** Master JWT (`hexadmin`)
- **Input (`MasterModuleStatusUpdate`):**
```json
{
  "type": "object",
  "properties": {
    "is_active": { "type": "boolean" }
  },
  "required": ["is_active"]
}
```
- **Output (`200 OK`, `MasterModuleToggleResponse`):**
```json
{
  "type": "object",
  "properties": {
    "company_id": { "type": "string" },
    "module_code": { "type": "string" },
    "is_active": { "type": "boolean" },
    "template_version": { "type": "integer", "default": 1 }
  },
  "required": ["company_id", "module_code", "is_active"]
}
```

#### `POST /api/v1/master/companies/{company_id}/modules/{module_code}/sync`
- **Auth:** Master JWT (`hexadmin`)
- **Output (`200 OK`, `ModuleSyncResponse`):** Non-destructively adds missing `SysEntity`, `SysView`, and `SysField` rows and runs `SchemaManagerService` (`CREATE TABLE` / `ALTER TABLE ADD COLUMN`), then updates `CompanyModule.template_version` to `ModuleTemplate.version`. Returns `404` if the company/module/template is missing, or `422` if the module is not active.
```json
{
  "type": "object",
  "properties": {
    "company_id": { "type": "string" },
    "module_code": { "type": "string" },
    "entities_added": { "type": "integer" },
    "fields_added": { "type": "integer" },
    "views_added": { "type": "integer" },
    "synced_version": { "type": "integer" }
  },
  "required": ["company_id", "module_code", "entities_added", "fields_added", "views_added", "synced_version"]
}
```

#### `POST /api/v1/master/companies/{company_id}/entities`
- **Auth:** Master JWT (`hexadmin`)
- **Input (`MasterEntityCreateRequest`):**
```json
{
  "type": "object",
  "properties": {
    "module_code": { "type": "string", "minLength": 1, "maxLength": 64 },
    "code": { "type": "string", "minLength": 1, "maxLength": 64, "pattern": "^[a-z][a-z0-9_]*$" },
    "label": { "type": "string", "minLength": 1, "maxLength": 120 },
    "icon": { "type": "string", "maxLength": 64, "default": "file-text" },
    "fields": {
      "type": "array",
      "items": {
        "type": "object",
        "properties": {
          "key": { "type": "string", "minLength": 1, "maxLength": 64, "pattern": "^[a-z][a-z0-9_]*$" },
          "label": { "type": "string", "minLength": 1, "maxLength": 120 },
          "field_type": { "type": "string", "minLength": 1, "maxLength": 32 },
          "options_json": { "type": ["array", "null"], "items": { "type": "string" } },
          "required": { "type": "boolean", "default": false },
          "sort_order": { "type": "integer", "default": 0 }
        },
        "required": ["key", "label", "field_type"]
      }
    },
    "views": {
      "type": "array",
      "items": {
        "type": "object",
        "properties": {
          "view_type": { "type": "string", "minLength": 1, "maxLength": 32 },
          "config_json": { "type": "object", "default": {} }
        },
        "required": ["view_type"]
      }
    }
  },
  "required": ["module_code", "code", "label"]
}
```
- **Output (`201 Created`, `MasterEntityCreateResponse`):**
```json
{
  "type": "object",
  "properties": {
    "company_id": { "type": "string" },
    "module_code": { "type": "string" },
    "code": { "type": "string" },
    "label": { "type": "string" },
    "icon": { "type": "string" },
    "fields_created": { "type": "integer" },
    "views_created": { "type": "integer" }
  },
  "required": ["company_id", "module_code", "code", "label", "icon", "fields_created", "views_created"]
}
```

#### `DELETE /api/v1/master/companies/{company_id}/entities/{entity_code}`
- **Auth:** Master JWT (`hexadmin`)
- **Output (`204 No Content`):** Removes `SysEntity`, `SysView`, and `SysField` metadata rows from `company_db` (`404` if company or entity not found; preserves the physical SQL table).

#### `POST /api/v1/master/companies/{company_id}/entities/{entity_code}/fields`
- **Auth:** Master JWT (`hexadmin`)
- **Input (`MasterFieldCreate`):**
```json
{
  "type": "object",
  "properties": {
    "key": { "type": "string", "minLength": 1, "maxLength": 64, "pattern": "^[a-z][a-z0-9_]*$" },
    "label": { "type": "string", "minLength": 1, "maxLength": 120 },
    "field_type": { "type": "string", "minLength": 1, "maxLength": 32 },
    "options_json": { "type": ["array", "null"], "items": { "type": "string" } },
    "required": { "type": "boolean", "default": false },
    "sort_order": { "type": "integer", "default": 0 }
  },
  "required": ["key", "label", "field_type"]
}
```
- **Output (`201 Created`, `MasterFieldCreateResponse`):**
```json
{
  "type": "object",
  "properties": {
    "company_id": { "type": "string" },
    "entity_code": { "type": "string" },
    "key": { "type": "string" },
    "label": { "type": "string" },
    "field_type": { "type": "string" },
    "required": { "type": "boolean" },
    "sort_order": { "type": "integer" }
  },
  "required": ["company_id", "entity_code", "key", "label", "field_type", "required", "sort_order"]
}
```

---

### 5.3 Company Auth & User Endpoints (`/api/v1/auth`, `/api/v1/users`)

Provided by `hex_fastapi_core` bound to `get_company_db` (`X-Company-ID` required).

#### `POST /api/v1/auth/signup`
- **Input (`AppUserCreate`):**
```json
{
  "type": "object",
  "properties": {
    "user_id": { "type": "string", "minLength": 1, "maxLength": 100 },
    "password": { "type": "string", "minLength": 6, "maxLength": 1024 },
    "pin": { "type": ["string", "null"], "minLength": 4, "maxLength": 12 },
    "full_name": { "type": "string", "maxLength": 200, "default": "" },
    "role": { "type": "string", "enum": ["admin", "staff"], "default": "staff" },
    "is_active": { "type": "boolean", "default": true },
    "is_superuser": { "type": "boolean", "default": false }
  },
  "required": ["user_id", "password"]
}
```
- **Output (`SignUpResponse[AppUserRead]`):** `{ "user": AppUserRead, "token": Token }`.

#### `POST /api/v1/auth/login`
- **Input (`PasswordLoginRequest`):**
```json
{
  "type": "object",
  "properties": {
    "user_id": { "type": "string", "minLength": 1, "maxLength": 100 },
    "password": { "type": "string", "minLength": 1, "maxLength": 1024 }
  },
  "required": ["user_id", "password"]
}
```
- **Output (`200 OK`, `Token`):**
```json
{
  "type": "object",
  "properties": {
    "access_token": { "type": "string" },
    "refresh_token": { "type": "string" },
    "token_type": { "type": "string", "default": "bearer" },
    "auth_method": { "type": "string", "default": "password" }
  },
  "required": ["access_token", "refresh_token"]
}
```

#### `POST /api/v1/auth/login/pin`
- **Input (`PinLoginRequest`):** `{ "user_id": "string", "pin": "string (4-12 chars)" }`
- **Output (`200 OK`, `Token`):** Same `Token` schema as `/auth/login`.

#### `POST /api/v1/auth/refresh`
- **Input (`RefreshTokenRequest`):** `{ "refresh_token": "string" }`
- **Output (`200 OK`, `Token`):** New `Token` pair.

#### `POST /api/v1/auth/logout`
- **Auth:** Company JWT
- **Output (`200 OK`):** Logout confirmation.

#### `GET /api/v1/users/me` | `GET /api/v1/users` | `POST /api/v1/users` | `GET /api/v1/users/{user_id}` | `PATCH /api/v1/users/{user_id}` | `DELETE /api/v1/users/{user_id}`
- **Auth:** Company JWT (`X-Company-ID` + `Authorization: Bearer <token>`)
- **`AppUserRead` Output Schema:**
```json
{
  "type": "object",
  "properties": {
    "id": { "type": "integer" },
    "user_id": { "type": "string" },
    "full_name": { "type": "string" },
    "role": { "type": "string" },
    "is_active": { "type": "boolean" },
    "is_superuser": { "type": "boolean" },
    "created_at": { "type": "string", "format": "date-time" },
    "updated_at": { "type": "string", "format": "date-time" }
  },
  "required": ["id", "user_id", "full_name", "role", "created_at", "updated_at"]
}
```
- `GET /api/v1/users` returns `PaginatedResponse[AppUserRead]` (`{ "items": [...], "total": int, "skip": int, "limit": int }`).

---

### 5.4 Metadata & Views (`/api/v1`)

#### `GET /api/v1/bootstrap`
- **Auth:** Company JWT + `X-Company-ID`
- **Output (`200 OK`, `BootstrapResponse`):**
```json
{
  "type": "object",
  "properties": {
    "company_id": { "type": "string" },
    "company_name": { "type": "string" },
    "modules": {
      "type": "array",
      "items": {
        "type": "object",
        "properties": {
          "module_code": { "type": "string" },
          "entities": {
            "type": "array",
            "items": { "$ref": "#/$defs/EntityNavItem" }
          }
        },
        "required": ["module_code", "entities"]
      }
    },
    "entities": {
      "type": "array",
      "items": { "$ref": "#/$defs/EntityNavItem" }
    }
  },
  "required": ["company_id", "company_name", "modules", "entities"],
  "$defs": {
    "EntityNavItem": {
      "type": "object",
      "properties": {
        "module_code": { "type": "string" },
        "code": { "type": "string" },
        "label": { "type": "string" },
        "icon": { "type": "string" }
      },
      "required": ["module_code", "code", "label", "icon"]
    }
  }
}
```

#### `GET /api/v1/views/{entity_code}/{view_type}`
- **Auth:** Company JWT + `X-Company-ID` (returns `403` if module is locked)
- **Output (`200 OK`, `ViewConfigResponse`):**
```json
{
  "type": "object",
  "properties": {
    "entity_code": { "type": "string" },
    "view_type": { "type": "string" },
    "config_json": { "type": "object" },
    "fields": {
      "type": "array",
      "items": {
        "type": "object",
        "properties": {
          "key": { "type": "string" },
          "label": { "type": "string" },
          "field_type": { "type": "string" },
          "options_json": { "type": ["array", "null"], "items": { "type": "string" } },
          "required": { "type": "boolean", "default": false },
          "sort_order": { "type": "integer", "default": 0 }
        },
        "required": ["key", "label", "field_type"]
      }
    }
  },
  "required": ["entity_code", "view_type", "config_json", "fields"]
}
```

---

### 5.5 Dynamic Entity Data CRUD (`/api/v1/data`)

#### `POST /api/v1/data/{entity_code}/query`
- **Auth:** Company JWT + `X-Company-ID`
- **Input (`RecordQueryRequest`):**
```json
{
  "type": "object",
  "properties": {
    "search": { "type": ["string", "null"] },
    "filters": { "type": "object", "default": {} },
    "skip": { "type": "integer", "minimum": 0, "default": 0 },
    "limit": { "type": "integer", "minimum": 1, "maximum": 200, "default": 50 }
  }
}
```
- **Output (`200 OK`, `PaginatedResponse[RecordResponse]`):**
```json
{
  "type": "object",
  "properties": {
    "items": {
      "type": "array",
      "items": { "$ref": "#/$defs/RecordResponse" }
    },
    "total": { "type": "integer" },
    "skip": { "type": "integer" },
    "limit": { "type": "integer" }
  },
  "required": ["items", "total", "skip", "limit"],
  "$defs": {
    "RecordResponse": {
      "type": "object",
      "properties": {
        "id": { "type": "integer" },
        "entity_code": { "type": "string" },
        "data": { "type": "object" },
        "created_at": { "type": "string", "format": "date-time" },
        "updated_at": { "type": "string", "format": "date-time" }
      },
      "required": ["id", "entity_code", "data", "created_at", "updated_at"]
    }
  }
}
```

#### `GET /api/v1/data/{entity_code}/{record_id}`
- **Auth:** Company JWT + `X-Company-ID`
- **Output (`200 OK`, `RecordResponse`):** Fetches a single non-deleted record by `id` (`403` if module locked; `404` if missing or soft-deleted).

#### `POST /api/v1/data/{entity_code}`
- **Auth:** Company JWT + `X-Company-ID`
- **Input:** Dynamic JSON object validated at runtime against the entity's `SysField` definitions (`extra="forbid"`). Currency fields are validated as quantized `Decimal` (`Numeric(14, 2)`).
- **Output (`201 Created`, `RecordResponse`):** Created physical row serialized as `RecordResponse` (with `currency` values serialized as fixed 2-decimal strings).

#### `PATCH /api/v1/data/{entity_code}/{record_id}`
- **Auth:** Company JWT + `X-Company-ID`
- **Input:** Partial JSON object of `SysField` keys to update (`extra="forbid"`).
- **Output (`200 OK`, `RecordResponse`):** Updated physical row serialized as `RecordResponse` (`404` if missing or soft-deleted).

#### `DELETE /api/v1/data/{entity_code}/{record_id}`
- **Auth:** Company JWT + `X-Company-ID`
- **Output (`204 No Content`):** Performs a soft delete (`is_deleted = True`, updates `updated_at`) without dropping data (`404` if missing or already deleted).

---

### 5.6 AI Coworker & Text-to-Form (`/api/v1/ai`)

#### `POST /api/v1/ai/assist`
- **Auth:** Company JWT + `X-Company-ID`
- **Input (`AIAssistRequest`):**
```json
{
  "type": "object",
  "properties": {
    "text": { "type": "string", "minLength": 1 },
    "active_entity": { "type": ["string", "null"] },
    "current_data": { "type": "object", "default": {} }
  },
  "required": ["text"]
}
```
- **Output (`200 OK`, `AIAssistResponse`):**
```json
{
  "type": "object",
  "properties": {
    "action": {
      "type": "string",
      "enum": ["chat_reply", "open_and_fill", "patch_form", "module_locked"]
    },
    "reply": { "type": "string" },
    "target_entity": { "type": ["string", "null"] },
    "patch_data": { "type": "object", "default": {} }
  },
  "required": ["action", "reply"]
}
```
