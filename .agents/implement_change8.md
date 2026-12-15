# Task: Data Integrity & API Completeness

## Scope & Constraints
- **ONLY** implement the three changes listed below:
  1. Fix currency precision (`Numeric(14, 2)` / `Decimal`).
  2. Complete dynamic CRUD (`GET /{record_id}` + soft-delete `is_deleted` + `DELETE /{record_id}`).
  3. Make module activation idempotent (`PATCH` with explicit `{"is_active": bool}`).
- **DO NOT** implement caching, Alembic migrations, or pytest suites in this task.

---

## Step 1: Create a New Git Branch
1. Ensure the working tree is clean (`git status`).
2. Create and switch to a new branch:
   ```bash
   git checkout -b feat/phase1-data-integrity-api
   ```

---

## Step 2: Fix Currency Precision (`Numeric(14, 2)` & `Decimal`)
1. **`SchemaManagerService` (`src/app/features/company/metadata/schema_manager.py`):**
   - Update `field_type == "currency"` to map to `sqlalchemy.Numeric(14, 2)` instead of `Float`.
   - Keep `number` and `float` mapped to `Float`.
2. **Dynamic Pydantic Validation (`src/app/features/company/metadata/service.py`):**
   - Map `currency` fields in `build_dynamic_model` to `decimal.Decimal` (accepting numeric/string inputs cleanly and quantizing/serializing properly in JSON responses).
3. **Serialization (`src/app/features/company/data/service.py`):**
   - Ensure `Decimal` values returned from SQLAlchemy serialize cleanly in `RecordResponse.data` (e.g., as string or float-free JSON representation consistent with Pydantic v2).

---

## Step 3: Complete Dynamic CRUD Surface (`src/app/features/company/data/`)
1. **Add `is_deleted` System Column:**
   - Update `SchemaManagerService.ensure_entity_table` to include `is_deleted` (`Boolean`, `nullable=False`, `server_default=text("0")` / `default=False`) on every newly created physical entity table.
   - Ensure `data_service.py` excludes `is_deleted` from user-editable fields and treats it as a system column alongside `id`, `created_at`, `updated_at`.
2. **Add `GET /api/v1/data/{entity_code}/{record_id}`:**
   - Fetch a single non-deleted record by `id`. Return `404 Not Found` if missing or `is_deleted == True`.
   - Enforce module active check (return `403` if locked).
3. **Add `DELETE /api/v1/data/{entity_code}/{record_id}` (`204 No Content`):**
   - Perform a soft delete by setting `is_deleted = True` and updating `updated_at`.
   - Return `404 Not Found` if the record does not exist or is already deleted.
4. **Update `query_records` & `patch_record`:**
   - Filter out rows where `is_deleted == True` in `POST /api/v1/data/{entity_code}/query` (and in total count).
   - Reject `PATCH /api/v1/data/{entity_code}/{record_id}` with `404` if the record is soft-deleted.
5. **Update Flutter (`frontend/lib/features/entity/`):**
   - Add a delete action in `DynamicListScreen` / `DynamicFormScreen` calling `DELETE /api/v1/data/{entity_code}/{record_id}` with a confirmation dialog.

---

## Step 4: Make Module Activation Idempotent
1. **Backend (`src/app/features/master/`):**
   - Replace `POST /api/v1/master/companies/{company_id}/modules/{module_code}/toggle` with:
     `PATCH /api/v1/master/companies/{company_id}/modules/{module_code}`
   - Request body (`MasterModuleStatusUpdate`): `{"is_active": true | false}`.
   - Behaviour:
     - If `is_active == True`: ensure `CompanyModule` exists and is active, and run `_provision_module_from_template` idempotently.
     - If `is_active == False`: set `is_active = False` without dropping tables/data.
     - Calling with the same `is_active` value twice must succeed idempotently with `200 OK`.
2. **Frontend (`frontend/lib/features/master/` & `api_endpoints.dart`):**
   - Update `MasterRepository` and `MasterDashboardScreen` to call `PATCH /api/v1/master/companies/{company_id}/modules/{module_code}` with `{"is_active": newValue}`.

---

## Step 5: Verification
1. Run backend lint & format checks:
   ```bash
   uv run ruff check src/
   uv run ruff format --check src/
   ```
2. Verify backend loads cleanly:
   ```bash
   uv run python -c "from app.main import app; print('Routes:', len(app.routes))"
   ```
3. Run Flutter analysis:
   ```bash
   cd frontend && flutter analyze
   ```
4. Summarise all modified files and show `git status`.