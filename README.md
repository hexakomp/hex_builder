# Hex Builder ERP

An AI-powered, multi-company, metadata-driven ERP platform built with **FastAPI** (Python 3.12+) and **Flutter** (`hex_erp`).

Hex Builder ERP enables a central **Hexadmin** control plane to onboard isolated companies, define reusable `ModuleTemplate` blueprints via API, toggle modular business capabilities on demand, dynamically provision real physical SQL tables, and provide every company with a context-aware **AI Coworker & Text-to-Form Copilot**.

For full architectural details, workflows, and complete API JSON schemas, see [implemented_documentation.md](file:///implemented_documentation.md). For the upcoming Phase 2 design specification (`relation` foreign-key lookups and `subform` master-detail child tables), see [.agents/phase2_relationships_spec.md](file:///.agents/phase2_relationships_spec.md).

---

## Features

- **Two-Tier Multi-Company Database Isolation & Company-Bound Auth:**
  - **Master DB (`master_db`):** Stores registered companies, module entitlements, reusable `ModuleTemplate` blueprints, global AI system instructions, and `Hexadmin` credentials.
  - **Isolated Company DBs (`company_db`):** Each company gets its own SQLite or PostgreSQL database resolved per request via the `X-Company-ID` header or subdomain, with company-scoped JWTs embedding `company_id` to prevent cross-company token replay.
- **Clean-Slate On-Demand Provisioning & Versioning:**
  - Starts with `master.db` only (`hexadmin` + module blueprints).
  - Enabling a module for a company automatically provisions `SysEntity`, `SysView`, and `SysField` metadata and creates real physical SQL tables (`CREATE TABLE` / `ALTER TABLE ADD COLUMN`, with SQL indexes on `is_searchable` fields) via `SchemaManagerService`.
  - `ModuleTemplate.version` auto-increments on template updates, and `POST /api/v1/master/companies/{company_id}/modules/{module_code}/sync` non-destructively syncs missing entities, views, and fields to existing companies.
- **Performance, Caching & Migrations:**
  - In-memory cache (`metadata/cache.py`) for reflected SQLAlchemy `Table` objects and dynamic Pydantic models with automatic invalidation on DDL/metadata changes.
  - Bounded `OrderedDict` LRU cache (`MAX_COMPANY_ENGINES`, default `50`) for per-company async SQLAlchemy engines with automatic `await engine.dispose()` on eviction.
  - Two-target **Alembic** migrations (`alembic.ini` with `alembic/master/` and `alembic/company/`), automatically initializing new `company_db` instances on onboarding.
- **Metadata-Driven Dynamic CRUD & Views:**
  - Runtime Pydantic validation (`pydantic.create_model` with `Decimal` currency precision) and SQLAlchemy table reflection (`Numeric(14, 2)` currency columns, `is_deleted` soft-delete system column) for `query`, `get`, `create`, `patch`, and soft-`delete` operations.
  - Dynamic Flutter renderers for **List** (`DataTable` on desktop, card list on mobile, with delete confirmation), **Kanban** (drag-and-drop status updates), and **Form** views (with edit-mode delete action).
- **Unified AI Coworker & Text-to-Form Copilot (`POST /api/v1/ai/assist`):**
  - Combines global `master_ai_instruction`, company-specific `company_context`, and unlocked entity schemas.
  - Handles general business/ERP Q&A (`chat_reply`), opening & pre-filling forms from natural language (`open_and_fill`), patching open forms without overwriting manual edits (`patch_form`), and module-lock awareness (`module_locked`).
- **Hexadmin Master Control Plane (`/master`):**
  - Dedicated portal and JWT-protected API (`/api/v1/master/...`) to create companies, idempotently activate/deactivate modules, edit `ModuleTemplate` blueprints, customize AI instructions, and add custom entities/fields.

---

## Tech Stack

- **Backend:** Python >= 3.12, FastAPI, `hex-fastapi-core`, SQLAlchemy (async), Alembic, `aiosqlite` / `asyncpg`, Pydantic v2, OpenAI SDK (`AsyncOpenAI`), `uv`, Uvicorn, `pytest`, `pytest-asyncio`, `httpx`, `ruff`.
- **Frontend:** Flutter (Web, Windows, Android, iOS), Riverpod (`flutter_riverpod`), GoRouter (`go_router`), `http`, `flutter_secure_storage`, `shared_preferences`.

---

## Project Structure

```text
hex_builder/
├── .agents/                    # Architecture & incremental implementation specs
├── alembic/                    # Alembic migration environments (master/ & company/)
├── alembic.ini                 # Dual-target Alembic configuration (-n master / -n company)
├── data/                       # Local SQLite databases (master.db & companies/*.db)
├── frontend/                   # Flutter cross-platform application (hex_erp)
│   ├── lib/
│   │   ├── core/               # Config, ApiClient, StorageService, Theme, AppShell
│   │   └── features/           # auth, metadata, entity, ai_chat, master, modules, dashboard
│   └── pubspec.yaml
├── src/app/                    # FastAPI backend (feature-first)
│   ├── core/                   # Settings, two-tier DB routing, migrations, security, exceptions
│   ├── features/
│   │   ├── master/             # Hexadmin control plane (models, schemas, service, router)
│   │   └── company/            # auth, metadata (+ cache, schema_manager), data, ai
│   ├── main.py                 # FastAPI app entrypoint
│   └── seed.py                 # Clean-slate master_db seed script
├── tests/                      # Automated pytest backend API suite (isolated tmp_path SQLite DBs)
│   ├── conftest.py             # Isolated DB fixtures, AsyncClient, auth helpers
│   ├── master/                 # Master Control Plane API tests
│   └── company/                # Auth isolation, metadata/CRUD, and mocked AI assist tests
├── .env.example                # Environment variable template
├── pyproject.toml              # Python dependencies & scripts
├── implemented_documentation.md  # Detailed technical & API JSON schema documentation
└── README.md
```

---

## Getting Started

### Prerequisites

- **Python 3.12+** and **[uv](https://docs.astral.sh/uv/)**
- **Flutter SDK** (for running the frontend)
- An **OpenAI-compatible API key** (optional, required for `/api/v1/ai/assist`)

### 1. Backend Setup

1. **Configure environment variables:**
   Copy `.env.example` to `.env` and set `LLM_API_KEY` (and `JWT_SECRET_KEY` for non-dev environments):
   ```bash
   cp .env.example .env
   ```

2. **Install dependencies:**
   ```bash
   uv sync
   ```

3. **Initialize the Master Database (migrations + clean-slate seed):**
   ```bash
   uv run alembic -n master upgrade head
   uv run python -m app.seed
   ```
   This initializes `data/master.db` with:
   - Default Master Admin: `hexadmin` / `hexadmin123`
   - Default `master_ai_instruction`
   - Empty `module_templates` (create templates dynamically via `POST /api/v1/master/module-templates`)

4. **Start the FastAPI server:**
   ```bash
   uv run uvicorn app.main:app --reload --port 8000
   ```
   Open `http://localhost:8000/docs` to explore the interactive Swagger UI, or `http://localhost:8000/health` to verify liveness.

5. **Run backend tests & lint checks:**
   ```bash
   uv run pytest -v
   uv run ruff check src/ tests/
   uv run ruff format --check src/ tests/
   ```
   All tests run against isolated per-test `tmp_path` SQLite databases (never touching `data/`) and mock `AsyncOpenAI` for zero external network calls.

### 2. Frontend Setup (Flutter)

1. **Install Flutter packages:**
   ```bash
   cd frontend
   flutter pub get
   ```

2. **Run the app:**
   - **Web (Chrome):**
     ```bash
     flutter run -d chrome
     ```
   - **Windows Desktop:**
     ```bash
     flutter run -d windows
     ```
   *(Override the backend URL if needed using `--dart-define=API_BASE_URL=http://localhost:8000/api/v1`.)*

### 3. Quick Onboarding Walkthrough

1. Open the app and navigate to **`/master/login`** (or use the Master Portal link).
2. Sign in with **`hexadmin`** / **`hexadmin123`**.
3. In the **Hexadmin Master Dashboard**, create a new company (e.g., `acme`, name `Acme Corp`, subdomain `acme`, admin `admin` / `admin123`).
4. Toggle **Accounting** and/or **Tickets** **ON** for the new company — this automatically provisions the metadata and creates the physical SQL tables in `data/companies/acme.db`.
5. Sign out of Master Portal, go to **`/login`**, enter **Company ID** `acme` and your company admin credentials, and start creating invoices, managing tickets on the Kanban board, or chatting with the right-hand **AI Copilot**.
