# Task: Automated Python Backend API Testing (`tests/`)

## Scope & Constraints
- **ONLY** set up the `pytest` harness and write automated backend API tests.
- **DO NOT** refactor production features unless a test uncovers a genuine bug (if so, fix minimally and report it).

---

## Step 1: Create a New Git Branch
1. Ensure the working tree is clean (`git status`).
2. Create and switch to a new branch:
   ```bash
   git checkout -b test/phase1-backend-api-suite
   ```

---

## Step 2: Configure Test Harness (`pyproject.toml` & `tests/conftest.py`)
1. Add dev dependencies to `pyproject.toml`: `pytest`, `pytest-asyncio`, `httpx`.
2. Configure `[tool.pytest.ini_options]` (`asyncio_mode = "auto"`, `testpaths = ["tests"]`).
3. Create `tests/conftest.py` with isolated fixtures:
   - Temporary directory per test function/session for `master.db` and `companies/*.db` (never touching `data/`).
   - Override `Settings` / DB dependencies so every test runs against fresh isolated SQLite databases and disposes all engines on teardown.
   - `async_client` (`httpx.AsyncClient` with `ASGITransport(app=app)`).
   - Helper fixtures: `hexadmin_headers` (logged-in Master JWT), `create_test_company`, and `company_auth_headers`.

---

## Step 3: Write API Test Suites
Organise `tests/` to mirror `src/app/features/`:

1. **`tests/master/test_master_api.py`:**
   - `POST /api/v1/master/auth/login` (valid + invalid credentials) and `401`/`403` enforcement on protected master routes.
   - `POST /api/v1/master/module-templates`, `GET`, `PUT` (verifying `version` increment), `DELETE` (verifying inactive `CompanyModule` cleanup while active ones remain).
   - `POST /api/v1/master/companies` (clean-slate onboarding, duplicate ID rejection).
   - `PATCH /api/v1/master/companies/{id}/modules/{code}` (idempotent ON/OFF, verifying physical SQL table creation on ON and data preservation on OFF).
   - `POST /api/v1/master/companies/{id}/modules/{code}/sync` (adding a new field to a template and syncing it to an existing company).
   - Custom entity & field creation (`POST .../entities`, `POST .../fields`, `DELETE .../entities/{code}`).

2. **`tests/company/test_auth_isolation.py`:**
   - Company `/auth/signup`, `/auth/login`, `/auth/login/pin`, `/auth/refresh`, `/users/me`.
   - **Cross-company JWT replay test (critical):** Create Company A and Company B; log into Company A; send Company A's Bearer token with `X-Company-ID: company-b` to `/users/me`, `/bootstrap`, and `/auth/refresh` — assert `403 Forbidden` on all of them.

3. **`tests/company/test_metadata_and_data.py`:**
   - `GET /api/v1/bootstrap` returns only active modules/entities.
   - `GET /api/v1/views/{entity}/{view_type}` returns `200` when active and `403` when module is locked.
   - Full dynamic CRUD lifecycle on a dynamically created entity (not hardcoded):
     - `POST /api/v1/data/{entity}` (valid payload + `422` on extra unknown fields due to `extra="forbid"`).
     - `Decimal` currency precision check (e.g. `199.95` stored and returned accurately without float drift).
     - `GET /api/v1/data/{entity}/{id}` (200 + 404).
     - `PATCH /api/v1/data/{entity}/{id}` (partial update).
     - `POST /api/v1/data/{entity}/query` (pagination, filters, `is_searchable` search).
     - `DELETE /api/v1/data/{entity}/{id}` (soft delete: subsequent `GET` and `query` exclude it).

4. **`tests/company/test_ai_assist.py`:**
   - Mock `AsyncOpenAI` (`monkeypatch` / `unittest.mock.AsyncMock`) so tests make zero real network calls.
   - Verify `POST /api/v1/ai/assist` handles `chat_reply`, `open_and_fill`, `patch_form`, and `module_locked` responses cleanly.

---

## Step 4: Verification
1. Install test dependencies and run the full suite:
   ```bash
   uv sync
   uv run pytest -v
   ```
2. Run lint & format checks across both `src/` and `tests/`:
   ```bash
   uv run ruff check src/ tests/
   uv run ruff format --check src/ tests/
   ```
3. Confirm all tests pass with zero warnings/leaked SQLite files, and summarise test counts + `git status`.