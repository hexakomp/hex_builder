Refactor and extend our FastAPI multi-tenant ERP backend with business-friendly naming (`company_id` instead of `tenant_id`, `code` instead of `slug`), real per-entity physical SQL tables, editable Master + Company AI instructions, and a `Hexadmin` Master Control Plane.

1. **Terminology Refactor (Eliminate Technical Jargon):**
   - Replace `tenant` / `tenant_id` with `company` / `company_id` across all database models, schemas, routes, and headers (`X-Company-ID` instead of `X-Tenant-ID`).
   - Replace `module_slug` and `entity_slug` with `module_code` and `entity_code` across all models, schemas, and URL paths (e.g., `/api/v1/views/{entity_code}/{view_type}`, `/api/v1/data/{entity_code}`).

2. **Master Control Plane Models (`master_db`):**
   - Rename `Tenant` → `Company`: `id` (e.g. `"demo-company"`), `name`, `subdomain` (unique), `db_url`, `company_context` (Text, nullable — stores company-specific business details, products, and instructions for the AI).
   - Rename `TenantModule` → `CompanyModule`: `id`, `company_id`, `module_code` (`accounting` | `tickets`), `is_active` (bool).
   - Add `SystemConfig` (`master_db`): `key` (str, primary key, e.g. `"master_ai_instruction"`), `value` (Text) — stores the global editable Master AI system prompt.
   - Add `MasterUser` (`master_db`): `id`, `user_id` (`"hexadmin"`), `password_hash`, `is_active` (bool).
   - Seed `hexadmin` (`hexadmin` / `hexadmin123`), `"master_ai_instruction"` in `SystemConfig`, and `"demo-company"`.

3. **Real Physical SQL Tables per Entity in `company_db` (Replacing `EntityRecord` JSON Blob):**
   - Remove the single `entity_records` JSON table approach. Each `SysEntity` (e.g., `invoices`, `tickets`, `products`, `customers`) must map to its own real physical SQL table in `company_db` (`table_name = entity_code`) with columns matching its `SysField` definitions (`id`, `created_at`, `updated_at`, plus typed columns for each field).
   - Build a `SchemaManagerService` using SQLAlchemy `MetaData` / DDL (`CreateTable` and `ALTER TABLE ADD COLUMN`) so whenever `Hexadmin` creates a new entity or adds a new `SysField` for a company, the real physical SQL table/column is automatically created in that company's database.
   - Update `seed.py` so `invoices` and `tickets` are created as real physical SQL tables (`CREATE TABLE invoices ...`, `CREATE TABLE tickets ...`) and seeded with the sample rows.
   - Update `data_service.py` (`query`, `create`, `patch`) to dynamically reflect and query the physical SQL table (`Table(entity_code, metadata, autoload_with=sync_conn)`).

4. **Hexadmin Master Endpoints (`/api/v1/master/...`, protected by `get_current_master_user`):**
   - `POST /api/v1/master/auth/login`: Authenticates `hexadmin` and returns a Master JWT (`role: "hexadmin"`).
   - `GET / POST /api/v1/master/companies`: List all companies or onboard a new company (initializing its `company_db` and `sys_*` metadata tables).
   - `PATCH /api/v1/master/companies/{company_id}/context`: Update `company_context` (company-specific AI instructions/details).
   - `GET / PUT /api/v1/master/ai-instruction`: Read and update `"master_ai_instruction"` in `master_db.SystemConfig`.
   - `POST /api/v1/master/companies/{company_id}/modules/{module_code}/toggle`: Move module enable/disable strictly under `Hexadmin` Master control (disable or return `403` if a regular company user tries to toggle modules).
   - `POST /api/v1/master/companies/{company_id}/entities` & `POST /api/v1/master/companies/{company_id}/entities/{entity_code}/fields`: Allow `Hexadmin` to create new entities (`SysEntity`), views (`SysView`), and fields (`SysField`) for a company and immediately run `SchemaManagerService` to create/alter the physical SQL table in `company_db`.

Run `seed.py` and verify querying/inserting into the real `invoices` and `tickets` SQL tables with `X-Company-ID: demo-company`.
