Initialize a new async FastAPI backend project in this workspace using `uv` and the `hex-fastapi-core` template (`https://github.com/hexakomp/hex-python-template.git`).

Follow the setup pattern in `hex-python-template` (`examples/host_app/`), installing `hex-fastapi-core @ git+https://github.com/hexakomp/hex-python-template.git`, `uvicorn`, `asyncpg`, `aiosqlite`, `pydantic-settings`, and `google-genai` (or `openai`).

Build a multi-tenant, metadata-driven ERP backend with the following architecture:

1. **Two-Tier Database Setup (PostgreSQL via `asyncpg`, with SQLite fallback for local dev):**
   - **Master DB (`MasterBase`):**
     - `tenants`: `id` (UUID/str), `name`, `subdomain` (unique), `db_url` (connection string).
     - `tenant_modules`: `id`, `tenant_id`, `module_slug` (`accounting` | `tickets`), `is_active` (bool).
   - **Tenant DB (`Base` from `hex_fastapi_core` with `IDMixin`, `TimestampMixin`):**
     - `AppUser(BaseUser)`: table `users`, add `full_name` and `role` (`admin` | `staff`).
     - `SysEntity`: `module_slug`, `slug` (unique, e.g., `invoices`, `tickets`), `label`, `icon`.
     - `SysView`: `entity_slug`, `view_type` (`list` | `form` | `kanban`), `config_json` (JSON).
     - `SysField`: `entity_slug`, `key`, `label`, `field_type` (`text` | `number` | `currency` | `dropdown` | `date` | `textarea`), `options_json` (JSON list for dropdowns), `required` (bool), `sort_order` (int).
     - `EntityRecord`: `entity_slug` (indexed), `data` (JSON/JSONB dict storing all dynamic field values).

2. **Multi-Tenant Routing & Auth:**
   - Implement a `get_tenant_db` dependency that resolves `tenant_id` from an `X-Tenant-ID` request header (or subdomain) and yields an `AsyncSession` for that tenant's database.
   - Wire `hex_fastapi_core`'s `build_auth_router` and `build_user_router` using `get_tenant_db` so login (password & PIN) and user lookups run against the resolved tenant DB.

3. **Core Metadata & Dynamic CRUD Endpoints (`/api/v1`):**
   - `GET /api/v1/bootstrap`: Checks `master_db.tenant_modules` (`is_active == True`) and returns unlocked modules and their `SysEntity` navigation items.
   - `GET /api/v1/views/{entity_slug}/{view_type}`: Verifies the module is active for the tenant, then returns the `SysView` config plus ordered `SysField` definitions.
   - `POST /api/v1/data/{entity_slug}/query`: Queries `EntityRecord` for `entity_slug` with search text, filter dict, and pagination (`PaginatedResponse`).
   - `POST /api/v1/data/{entity_slug}`: Dynamically builds a Pydantic validation model at runtime using `pydantic.create_model` from `SysField` definitions, validates the payload, and creates an `EntityRecord`.
   - `PATCH /api/v1/data/{entity_slug}/{record_id}`: Partially merges updated keys into `EntityRecord.data` (needed for Kanban drag-and-drop status updates and form edits).
   - `POST /api/v1/admin/modules/{module_slug}/toggle`: Toggles `is_active` in `master_db.tenant_modules` for demoing pay-to-unlock modularity.

4. **Unified AI Text-to-Form Endpoint:**
   - `POST /api/v1/ai/assist` accepting `{"text": str, "active_entity": str | None, "current_data": dict}`.
   - Uses a single LLM call with Structured Outputs returning `{"action": "open_and_fill" | "patch_form" | "module_locked", "target_entity": str | None, "patch_data": dict, "message": str | None}`.
   - If `active_entity` is `None` (Dashboard), inject all unlocked `SysEntity` + `SysField` schemas so the LLM detects `target_entity` and extracts `patch_data` (setting `action="open_and_fill"`). If the user asks for a locked module, set `action="module_locked"`.
   - If `active_entity` is provided (Form open), inject only that entity's `SysField` schema + `current_data`, instructing the LLM to return ONLY new or modified fields in `patch_data` without overwriting unchanged fields (`action="patch_form"`).

5. **Seed Script (`seed.py`):**
   - Create a default tenant (`id="demo-tenant"`, `subdomain="demo"`), an admin user (`admin` / `admin123`, PIN `1234`), and activate both `accounting` and `tickets`.
   - Seed full `SysEntity`, `SysView` (`list`, `form`, and `kanban` for tickets), and `SysField` metadata for:
     - **Accounting (`invoices`):** `invoice_no` (text), `customer_name` (text), `description` (text), `amount` (currency), `gst_percent` (dropdown: `["0", "5", "12", "18"]`), `status` (dropdown: `["Draft", "Unpaid", "Paid"]`), `invoice_date` (date).
     - **Tickets (`tickets`):** `title` (text), `customer_name` (text), `priority` (dropdown: `["Low", "Medium", "High"]`), `status` (dropdown: `["Open", "In Progress", "Resolved"]`), `notes` (textarea).
   - Seed 5 realistic sample invoices and 6 sample tickets across statuses.

Create a clean multi-file project structure (`src/app/...`), add `.env.example`, run the seed script, and start the server to verify `/docs` loads cleanly with zero errors.
