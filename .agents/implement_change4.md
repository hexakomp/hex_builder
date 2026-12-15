Update our FastAPI backend (`src/app/`) so the system starts from a clean slate (`master.db` only) and provisions company databases and physical module tables dynamically on demand.

1. **Module Blueprint Templates in `master_db` (`models/master.py`):**
   - Add a `ModuleTemplate` table in `master_db`:
     - `module_code` (str, primary key, e.g. `"accounting"`, `"tickets"`)
     - `name` (str, e.g. `"Accounting"`, `"Ticket Management"`)
     - `description` (str)
     - `blueprint_json` (JSON — stores the complete `entities`, `views` (`list`, `form`, `kanban`), and `fields` definitions for that module).
   - Also allow `Hexadmin` to view or edit `ModuleTemplate` via `GET /api/v1/master/module-templates` and `PUT /api/v1/master/module-templates/{module_code}` so module templates are configurable from the Master Portal.

2. **Clean Slate `seed.py` (No Hardcoded Demo Company):**
   - Update `seed.py` so it ONLY initializes `master_db` with:
     1. The `hexadmin` master user (`hexadmin` / `hexadmin123`).
     2. The default `"master_ai_instruction"` row in `SystemConfig`.
     3. Two standard `ModuleTemplate` rows (`"accounting"` with `invoices` metadata, and `"tickets"` with `tickets` list/form/kanban metadata).
   - Do NOT pre-create `demo-company` or any `company_db` during `seed.py`.

3. **Clean Company Onboarding (`POST /api/v1/master/companies`):**
   - When `Hexadmin` creates a new company (`id`, `name`, `subdomain`, `admin_user_id`, `admin_password`, optional `company_context`):
     - Create the `Company` record in `master_db`.
     - Create `CompanyModule` rows for all available `ModuleTemplate`s with `is_active = False` by default (zero modules unlocked initially).
     - Initialize a fresh `company_db` containing ONLY the core system tables (`users`, `sys_entities`, `sys_views`, `sys_fields`) and the company's initial `admin` `AppUser`—no business tables yet.

4. **Auto-Provision Physical Tables When `Hexadmin` Enables a Module (`POST /api/v1/master/companies/{company_id}/modules/{module_code}/toggle`):**
   - When `is_active` flips from `False` to `True`:
     - Check if `SysEntity` rows for `module_code` already exist in that `company_db`.
     - If not, read `blueprint_json` from `master_db.ModuleTemplate`, insert the `SysEntity`, `SysView`, and `SysField` records into `company_db`, and immediately run `SchemaManagerService` (`CREATE TABLE ...`) to create the real physical SQL tables in `company_db`.
   - When `is_active` flips to `False`, keep the existing data/tables intact in `company_db` (for safe re-enabling later) while locking API access via `/bootstrap` and view/data guards.

Delete the old `data/` folder, run `uv run python -m app.seed`, and verify that `data/master.db` is created with `hexadmin` and the 2 module templates while `data/companies/` remains empty until `POST /api/v1/master/companies` is called.
