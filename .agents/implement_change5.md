# Task: Repo Hygiene & Feature-First Backend Refactor

## Scope & Constraints
- **ONLY** perform the repo hygiene tasks and the backend folder/file refactor listed below.
- **DO NOT** change any business logic, database schemas, API endpoint paths, request/response contracts, or Flutter UI behaviour.
- Keep all existing functionality 100% intact.

---

## Step 1: Create a New Git Branch
Before making any edits:
1. Check `git status` to ensure the working tree is clean.
2. Create and switch to a new branch named `refactor/phase1-hygiene-feature-structure`:
   ```bash
   git checkout -b refactor/phase1-hygiene-feature-structure```

## Step 2: Repo Hygiene

1. **`.gitignore`:** Ensure `data/` (and any `*.db` / `*.sqlite*` files) are ignored so local SQLite databases are never committed. If any files under `data/` are currently tracked by git, untrack them using `git rm -r --cached data/` without deleting them locally.
2. **Python Linting & Formatting (`pyproject.toml`):**
* Add `ruff` as a dev dependency (if not already present).
* Configure `[tool.ruff]`, `[tool.ruff.lint]`, and `[tool.ruff.format]` in `pyproject.toml` (target Python 3.12, line length 100, standard rules: `E`, `F`, `I`, `UP`, `B`, `SIM`).


3. **Flutter Strict Linting (`frontend/analysis_options.yaml`):**
* Enable strict analyzer modes (`strict-casts: true`, `strict-inference: true`, `strict-raw-types: true`) and standard strict lint rules (e.g., `prefer_const_constructors`, `avoid_print`, `always_declare_return_types`, `unawaited_futures`).


4. **Fix Documentation Filename Typo:**
* Rename `implemented_documention.md` to `implemented_documentation.md` using `git mv`.
* Update all links/references to `implemented_documention.md` (including in `README.md`) to point to `implemented_documentation.md`.



---

## Step 3: Feature-First Backend Refactor (`src/app/`)

Reorganise `src/app/` from layer-based folders (`models/`, `routers/`, `schemas/`, `services/`) to a feature-first structure that cleanly separates `master` and `company` features (mirroring `frontend/lib/`):

```text
src/app/
├── main.py
├── seed.py
├── core/
│   ├── __init__.py
│   ├── config.py
│   ├── database.py
│   ├── security.py
│   └── exceptions.py
└── features/
    ├── __init__.py
    ├── master/
    │   ├── __init__.py
    │   ├── models.py          # MasterBase, Company, CompanyModule, ModuleTemplate, SystemConfig, MasterUser
    │   ├── schemas.py         # All master request/response Pydantic schemas
    │   ├── service.py         # Master business logic (company onboarding, module toggling, template & AI config)
    │   └── router.py          # /api/v1/master/... endpoints
    └── company/
        ├── __init__.py
        ├── auth/
        │   ├── __init__.py
        │   ├── models.py      # AppUser
        │   ├── schemas.py     # AppUserCreate, AppUserRead, etc.
        │   └── router.py      # hex_fastapi_core auth & user router wiring
        ├── metadata/
        │   ├── __init__.py
        │   ├── models.py      # SysEntity, SysView, SysField
        │   ├── schemas.py     # Bootstrap, ViewConfig, Field schemas
        │   ├── service.py     # metadata_service logic
        │   ├── schema_manager.py  # SchemaManagerService (DDL)
        │   └── router.py      # /api/v1/bootstrap, /api/v1/views/...
        ├── data/
        │   ├── __init__.py
        │   ├── schemas.py     # RecordQueryRequest, RecordResponse, etc.
        │   ├── service.py     # data_service logic (reflection + CRUD)
        │   └── router.py      # /api/v1/data/...
        └── ai/
            ├── __init__.py
            ├── schemas.py     # AIAssistRequest, AIAssistResponse
            ├── service.py     # ai_service logic
            └── router.py      # /api/v1/ai/assist

```

### Refactoring Rules

* Move business logic out of `master` router into `src/app/features/master/service.py` if any exists directly in the router.
* Update all imports across `src/app/main.py`, `src/app/seed.py`, `src/app/core/`, and `src/app/features/`.
* Remove the old empty `src/app/models/`, `src/app/routers/`, `src/app/schemas/`, and `src/app/services/` directories once all files are migrated.
* Ensure no circular imports exist between `core/`, `features/master/`, and `features/company/`.

---

## Step 4: Verification

Run the following checks and fix any issues introduced by the refactor:

1. Run `uv sync` to install `ruff`.
2. Run `uv run ruff check src/` and `uv run ruff format --check src/` (fix lint/format issues cleanly).
3. Verify the backend boots cleanly with no import errors:
```bash
uv run python -c "from app.main import app; print('FastAPI app loaded:', len(app.routes), 'routes')"
```


4. Verify `uv run python -m app.seed` runs without errors.
5. In `frontend/`, run `flutter analyze` and report any new strict-lint warnings (fix trivial ones, list any that require logic changes without altering behaviour).
6. Summarise all files moved, created, or deleted, and confirm `git status` on the new branch.



