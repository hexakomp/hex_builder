
# Task: 100% Dynamic Entities (Zero Hardcoding)

## Scope & Constraints
- **ONLY** implement the changes listed below (clean-slate `seed.py`, dynamic template/entity management APIs, and removing hardcoded entity/company references).
- **DO NOT** modify JWT/auth logic, currency column types, caching, or add `pytest` suites in this task.
- Assume the feature-first backend layout (`src/app/features/master/`, `src/app/features/company/`) is already in place.


## Step 1: Create a New Git Branch
1. Ensure the working tree is clean (`git status`).
2. Create and switch to a new branch:
   ```bash
   git checkout -b feat/phase1-dynamic-entities```

## Step 2: Strip Hardcoded Blueprints from `src/app/seed.py`

1. Remove the hardcoded `accounting` (`invoices`) and `tickets` (`tickets`) `ModuleTemplate` definitions from `src/app/seed.py`.
2. Keep `seed.py` idempotent and strictly limited to initializing:
* Default `MasterUser` (`hexadmin`)
* Default `SystemConfig` (`master_ai_instruction`) — ensure the default instruction text uses generic wording and does not hardcode `invoices` or `tickets`.


3. Ensure `POST /api/v1/master/companies` handles the case where `module_templates` is empty (creates the company cleanly with `modules: []`).

---

## Step 3: Add Dynamic Module Template & Entity Management APIs (`src/app/features/master/`)

Add the following `Hexadmin`-protected endpoints so modules, entities, views, and fields can be created and managed purely via API:

1. **`POST /api/v1/master/module-templates`** (`201 Created`)
* Input (`ModuleTemplateCreate`):
* `module_code`: `str` (`min_length=1`, `max_length=64`, `pattern=r"^[a-z][a-z0-9_]*$"`)
* `name`: `str` (`min_length=1`, `max_length=120`)
* `description`: `str = ""`
* `blueprint_json`: `dict = {}` (validates entity/field/view structure if provided)


* Returns `409 Conflict` if `module_code` already exists.
* Returns `ModuleTemplateRead`.


2. **`DELETE /api/v1/master/module-templates/{module_code}`** (`204 No Content`)
* Deletes the `ModuleTemplate` from `master_db` (returns `404` if not found).
* Non-destructive to existing company databases (does not drop already-provisioned physical tables).


3. **`DELETE /api/v1/master/companies/{company_id}/entities/{entity_code}`** (`204 No Content`)
* Removes the `SysEntity` (and its associated `SysView` and `SysField` metadata rows) from `company_db` (returns `404` if company or entity does not exist).
* Non-destructive to the physical SQL table (preserves existing data).


4. Verify that module activation (`toggle_company_module`) works dynamically for **any** `ModuleTemplate` created via `POST /api/v1/master/module-templates`, creating the corresponding `SysEntity`, `SysView`, `SysField` rows and physical SQL tables on demand.

---

## Step 4: Audit & Remove Hardcoded References (Backend & Flutter)

Search the entire codebase (`src/app/` and `frontend/lib/`) for `invoices`, `tickets`, `accounting`, and `demo-company`:

1. **Backend (`src/app/`):**
* Remove any hardcoded entity codes, module names, or fallback branches referencing `invoices`, `tickets`, or `accounting`.
* Ensure `ai/service.py` builds its prompt purely from the company's unlocked `SysEntity`/`SysField` metadata without hardcoded entity examples.


2. **Frontend (`frontend/lib/`):**
* In `frontend/lib/core/config/app_config.dart`, remove the stale `COMPANY_ID = 'demo-company'` default (default to `''` so the user enters or loads their stored `company_id`).
* Remove any hardcoded `invoices`, `tickets`, or `accounting` routes, labels, or sidebar items.
* Ensure icon resolution maps generic icon name strings (from `SysEntity.icon`, e.g., `'file-text'`, `'layers'`, `'list'`, `'kanban'`, `'users'`, `'box'`) with a clean fallback icon, rather than switching on entity names.
* Ensure `MasterDashboardScreen`, `ModulesScreen`, and `AppSidebar` render clean empty states when no module templates or entities exist yet.



---

## Step 5: Verification

1. Run backend lint & format checks:
```bash
uv run ruff check src/
uv run ruff format --check src/

```


2. Test a fresh seed (using a temporary DB or after backing up `data/master.db`):
* Run `uv run python -m app.seed`.
* Confirm `GET /api/v1/master/module-templates` returns `[]`.
* Confirm creating a custom module template via `POST /api/v1/master/module-templates`, creating a company, and enabling that module dynamically provisions its metadata and physical SQL table.


3. Run Flutter static analysis:
```bash
cd frontend && flutter analyze

```


4. Run a repo-wide search for `invoices`, `tickets`, `accounting`, and `demo-company` across `src/app/` and `frontend/lib/` and report the results to confirm zero hardcoded references remain.

5. Summarise all modified files , update implemetation_documentation.md and README.md and show `git status`.

