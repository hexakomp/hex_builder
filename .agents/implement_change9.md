# Task: Performance, Migrations & Template Sync

## Scope & Constraints
- **ONLY** implement the five infrastructure/performance improvements listed below:
  1. In-memory cache for reflected SQLAlchemy `Table` objects and dynamic Pydantic models.
  2. Bounded LRU cache with idle disposal for `_company_engines`.
  3. `is_searchable` flag (and index support) on `SysField` for dynamic search.
  4. Alembic migrations setup for `master_db` and `company_db`.
  5. `ModuleTemplate.version` and Hexadmin template-to-company sync endpoint.
- **DO NOT** write the full `pytest` suite yet (that is the next task).

---

## Step 1: Create a New Git Branch
1. Ensure the working tree is clean (`git status`).
2. Create and switch to a new branch:
   ```bash
   git checkout -b feat/phase1-perf-migrations-sync
   ```

---

## Step 2: Cache Reflected Tables & Dynamic Pydantic Models
1. Create a lightweight in-memory cache (e.g. `src/app/features/company/metadata/cache.py`) keyed by `(company_id, entity_code, schema_version)` (or `(company_id, entity_code)` with explicit invalidation):
   - Cache reflected `sqlalchemy.Table` objects used in `data/service.py`.
   - Cache runtime Pydantic models built by `build_dynamic_model` in `metadata/service.py`.
2. Call cache invalidation automatically whenever `SchemaManagerService` runs `CREATE TABLE` or `ALTER TABLE ADD COLUMN`, or when an entity/field is created or deleted.

---

## Step 3: Bound `_company_engines` Cache (`src/app/core/database.py`)
1. Replace the unbounded `_company_engines` / `_company_session_factories` dicts with an `OrderedDict`-based LRU cache (configurable via `MAX_COMPANY_ENGINES` in `Settings`, default `50`).
2. When capacity is exceeded, evict the least-recently-used company engine and asynchronously `await engine.dispose()` so database connections are released cleanly.

---

## Step 4: Optimise Dynamic Search (`is_searchable`)
1. Add `is_searchable: Mapped[bool]` (default `False`, or `True` for short text fields if preferred) to `SysField` in `src/app/features/company/metadata/models.py` and its Pydantic schemas.
2. In `SchemaManagerService`, create a SQL index on columns where `is_searchable=True` (for `CREATE TABLE` and `ALTER TABLE ADD COLUMN`).
3. Update `query_records` in `src/app/features/company/data/service.py` so `search` (`ilike`) only queries columns where `SysField.is_searchable == True` (if none are marked searchable, skip `ilike` or fall back cleanly without scanning `Text`/non-searchable columns).

---

## Step 5: Set Up Alembic Migrations (`alembic/`)
1. Add `alembic` to `pyproject.toml` dependencies (`uv sync`).
2. Configure Alembic with two clean migration targets/branches (or separate `alembic_master/` and `alembic_company/` scripts):
   - **`master_db`:** Tracks `MasterBase` (`companies`, `company_modules`, `module_templates`, `system_configs`, `master_users`).
   - **`company_db`:** Tracks core `Base` tables (`users`, `sys_entities`, `sys_views`, `sys_fields`) — explicitly ignoring dynamic physical entity tables during autogenerate via `include_object`.
3. Generate initial baseline revisions for both `master_db` and `company_db`.
4. Add a helper function to run `company_db` migrations when onboarding a new company (replacing raw `create_all`).

---

## Step 6: Blueprint Versioning & Company Sync
1. Add `version: Mapped[int]` (default `1`) to `ModuleTemplate` (`master/models.py`) and `template_version: Mapped[int]` (default `1`) to `CompanyModule`.
2. Increment `ModuleTemplate.version` automatically on `PUT /api/v1/master/module-templates/{module_code}`.
3. Add **`POST /api/v1/master/companies/{company_id}/modules/{module_code}/sync`** (`Hexadmin` only):
   - Reads the latest `ModuleTemplate.blueprint_json`.
   - Non-destructively adds any missing `SysEntity`, `SysView`, or `SysField` rows to `company_db` and runs `SchemaManagerService` (`CREATE TABLE` / `ALTER TABLE ADD COLUMN`) for new entities/fields.
   - Never drops existing tables, columns, or company data.
   - Updates `CompanyModule.template_version = ModuleTemplate.version` and returns a summary (`entities_added`, `fields_added`, `views_added`, `synced_version`).

---

## Step 7: Verification
1. Run backend lint & format checks:
   ```bash
   uv run ruff check src/
   uv run ruff format --check src/
   ```
2. Verify Alembic migrations run cleanly against a fresh temporary SQLite `master.db` and `company.db`.
3. Verify the FastAPI app boots cleanly with all new routes.
4. Summarise all modified/created files and show `git status`.