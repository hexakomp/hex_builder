# Phase 2 Specification: Relational Field Types (`relation` & `subform`)

**Status:** Design Specification (Phase 2 Groundwork)  
**Scope:** Metadata schema, physical SQL DDL, dynamic CRUD & transactional API, Flutter UI rendering, and AI Coworker integration for `relation` (many-to-one) and `subform` (one-to-many) field types.

---

## 1. Core Metadata Extensions (`company_db`)

To keep `SysField.options_json` strictly typed for `dropdown` string lists (`list[str] | None`), Phase 2 introduces two additive metadata columns via a new `alembic/company/` migration:

1. **`SysField.config_json`** (`src/app/features/company/metadata/models.py`):
   - Type: `Mapped[dict[str, Any] | None] = mapped_column(_JSON_VARIANT, nullable=True, default=None)`
   - Serialized on `FieldSchema` (`metadata/schemas.py`) and Flutter `FieldSchema` (`frontend/lib/features/metadata/src/models/metadata_models.dart`) as `config_json` / `configJson`.
   - `options_json` remains `list[str] | None` exclusively for `dropdown` fields.

2. **`SysEntity.is_child_only`** (`src/app/features/company/metadata/models.py`):
   - Type: `Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)`
   - When `True` (e.g., `invoice_items`), `get_bootstrap_data()` (`GET /api/v1/bootstrap`) excludes the entity from `BootstrapResponse.modules` and `BootstrapResponse.entities` so child tables do not clutter the main sidebar navigation, while `GET /api/v1/views/{entity_code}/{view_type}` and `/api/v1/data/{entity_code}` remain accessible when the parent module is active.

---

## 2. `relation` Field Type (Many-to-One Foreign-Key Lookup)

**Example:** `invoices.customer_id -> customers.id`

### 2.1 `SysField.config_json` Schema

```json
{
  "target_entity": "customers",
  "display_field": "name",
  "on_delete": "RESTRICT",
  "allow_inline_create": true
}
```

| Property | Type | Required | Default | Description |
| :--- | :--- | :--- | :--- | :--- |
| `target_entity` | `string` | Yes | — | `SysEntity.code` of the referenced parent table (validated via `validate_identifier`). |
| `display_field` | `string` | Yes | — | `SysField.key` on `target_entity` used as the human-readable label (e.g. `"name"`, `"email"`). |
| `on_delete` | `"RESTRICT" \| "SET NULL"` | No | `"RESTRICT"` | Soft-delete referential integrity policy enforced by `data/service.py`. |
| `allow_inline_create` | `boolean` | No | `false` | Enables a "+ Create" quick-add modal from the Flutter `SearchableDropdown` when no match exists. |

### 2.2 Physical SQL DDL (`SchemaManagerService`)

- In `sa_column_type(field_type)` (`src/app/features/company/metadata/schema_manager.py`):
  - `relation` maps to `Integer()`.
- In `SchemaManagerService._sync_ensure_table`:
  - When creating a table or adding a column for a `relation` field, validate `config_json["target_entity"]` with `validate_identifier()` and ensure the target table exists (ordering `ModuleTemplate` entity creation parent-first).
  - Emit a foreign-key constraint and index:
    ```sql
    -- On CREATE TABLE:
    "customer_id" INTEGER REFERENCES "customers"("id") ON DELETE RESTRICT,
    -- Always create an index for join/filter/hydration performance:
    CREATE INDEX IF NOT EXISTS "ix_invoices_customer_id" ON "invoices" ("customer_id");
    ```
  - Note for SQLite (`src/app/core/database.py`): register a `connect` event listener on `company_db` engines to execute `PRAGMA foreign_keys = ON` so SQL-level FK constraints are enforced on hard deletes/migrations as well.

### 2.3 Dynamic Validation & CRUD Behavior (`data/service.py`)

1. **Dynamic Pydantic Model (`build_dynamic_model`):**
   - `relation` maps to `int` (`gt=0`), or `int | None` when `partial=True` or `required=False`.
2. **Referential Existence Check (`create_record`, `patch_record`):**
   - For every non-null `relation` field in the validated payload, verify that a row with `id == value` and `is_deleted == False` exists in `target_entity`.
   - If missing or soft-deleted, raise `ValidationError` (`422 Unprocessable Entity`), e.g.: `"Invalid customer_id: target record 42 does not exist in 'customers'"`.
3. **Soft-Delete Referential Integrity (`delete_record`):**
   - Because `delete_record` performs a soft delete (`UPDATE ... SET is_deleted = TRUE`), SQL `ON DELETE` triggers do not fire.
   - Before soft-deleting a record in `target_entity`, query `SysField` where `field_type == "relation"` and `config_json["target_entity"] == entity_code`:
     - If `on_delete == "RESTRICT"` and any non-deleted referencing row exists, raise `ValidationError` (`422`) listing the blocking entity/count.
     - If `on_delete == "SET NULL"`, update referencing non-deleted rows to set that FK column to `NULL` (and update `updated_at`) within the same transaction.
4. **Optional Display-Label Hydration (`query_records`, `get_record`):**
   - Add `hydrate: bool = False` to `RecordQueryRequest` (`POST /api/v1/data/{entity_code}/query`) and query parameter `hydrate: bool = False` to `GET /api/v1/data/{entity_code}/{record_id}`.
   - Add `display: dict[str, str] = Field(default_factory=dict, alias="_display")` on `RecordResponse` (serialized as `"_display": {"customer_id": "Acme Corp"}` when `hydrate=True`, omitted or `{}` when `False`).
   - Implementation: collect distinct non-null FK IDs per `relation` field across the page of rows and execute **one batched `SELECT id, <display_field> FROM <target_entity> WHERE id IN (...)`** per `relation` field (no N+1 queries).

### 2.4 Flutter Rendering (`hex_erp`)

- **Metadata Model:** Add `final Map<String, dynamic>? configJson;` to `FieldSchema` in `frontend/lib/features/metadata/src/models/metadata_models.dart`, and `final Map<String, String> display;` (parsed from `json['_display']`) to `DynamicRecord`.
- **`DynamicFormScreen`:**
  - When `field.fieldType == 'relation'`, render `SearchableDropdown<Map<String, dynamic>>` (`frontend/lib/core/widgets/searchable_dropdown.dart`) populated via `POST /api/v1/data/{target_entity}/query` (with `limit: 200` or async search).
  - Display `record.data[displayField]`, store `record.id` (`int`) in `_formData[field.key]`, and sync to `activeFormContextProvider`.
  - If `configJson['allow_inline_create'] == true`, show a trailing `+` icon button that opens a lightweight modal dialog to `POST /api/v1/data/{target_entity}` and auto-selects the newly created `id`.
- **`DynamicListScreen`:**
  - Request `hydrate: true` in `POST /api/v1/data/{entity_code}/query`.
  - In `_formatCellValue(val, field, record)`, if `field?.fieldType == 'relation'`, render `record.display[field.key] ?? val?.toString() ?? '—'`.

---

## 3. `subform` Field Type (One-to-Many Master-Detail Child Table)

**Example:** `invoices` (parent) -> `invoice_items` (child, `is_child_only = True`)

### 3.1 `SysField.config_json` Schema

Defined on the **parent** entity (`invoices`) as a virtual `SysField` (e.g., `key = "items"`, `field_type = "subform"`):

```json
{
  "child_entity": "invoice_items",
  "foreign_key_field": "invoice_id",
  "columns": ["description", "quantity", "unit_price", "line_total"],
  "summary_aggregations": [
    {
      "child_field": "line_total",
      "op": "SUM",
      "target_parent_field": "total_amount"
    }
  ]
}
```

| Property | Type | Required | Description |
| :--- | :--- | :--- | :--- |
| `child_entity` | `string` | Yes | `SysEntity.code` of the child table (marked `is_child_only = True`). |
| `foreign_key_field` | `string` | Yes | `relation` field key on `child_entity` pointing back to the parent entity (e.g., `invoice_id`). |
| `columns` | `list[string]` | Yes | Ordered list of `child_entity` `SysField.key` values to display in the inline table. |
| `summary_aggregations` | `list[object]` | No | Optional server- and client-computed rollups (`SUM`, `COUNT`, `AVG`, `MIN`, `MAX`) written to `target_parent_field`. |

### 3.2 Physical SQL DDL (`SchemaManagerService`)

- **Parent table (`invoices`):** `SchemaManagerService._sync_ensure_table` **skips** fields where `field.field_type == "subform"` — no physical column is created on the parent table.
- **Child table (`invoice_items`):** Created as a standard physical table in `company_db` with:
  - System columns (`id`, `created_at`, `updated_at`, `is_deleted`).
  - `foreign_key_field` (`"invoice_id" INTEGER REFERENCES "invoices"("id") ON DELETE CASCADE`, indexed as `ix_invoice_items_invoice_id`).
  - All child `SysField` columns (`description`, `quantity`, `unit_price`, `line_total`, etc.).

### 3.3 Transactional API Contract (`data/router.py` & `data/service.py`)

1. **Read (`GET /api/v1/data/{entity_code}/{record_id}`):**
   - Add optional query parameter `include_subforms: bool = True`.
   - `RecordResponse` gains `subforms: dict[str, list[RecordResponse]] = Field(default_factory=dict)`.
   - For each `subform` field on `entity_code`, fetch non-deleted child rows (`WHERE <foreign_key_field> = :record_id AND is_deleted = FALSE ORDER BY id ASC`) and attach under `subforms[field.key]`.
2. **Atomic Create (`POST /api/v1/data/{entity_code}`):**
   - Payload may include nested child arrays keyed by the `subform` field key:
     ```json
     {
       "invoice_number": "INV-1001",
       "customer_id": 42,
       "items": [
         { "description": "Consulting", "quantity": 2, "unit_price": "150.00", "line_total": "300.00" }
       ]
     }
     ```
   - `build_dynamic_model` excludes `subform` keys from the parent scalar model and validates each child item against `build_dynamic_model(child_entity, child_fields_without_fk, partial=False)`.
   - Within a **single database transaction** (`company_db`):
     1. Compute any `summary_aggregations` (e.g., `total_amount = sum(item.line_total)`) if configured.
     2. Validate parent `relation` FKs and `INSERT` parent row to obtain `parent_id`.
     3. Validate child `relation` FKs, inject `foreign_key_field = parent_id`, and `INSERT` all child rows.
     4. `await company_db.commit()` once (any validation or SQL failure rolls back both parent and child inserts).
3. **Atomic Patch (`PATCH /api/v1/data/{entity_code}/{record_id}`):**
   - Nested child rows in `payload[subform_key]` support three operations per row:
     - **Create:** object without `"id"` -> validated with `partial=False` and inserted with `foreign_key_field = record_id`.
     - **Update:** object with `"id"` (and no `"_delete": true`) -> verified to belong to `record_id` and `is_deleted = False`, validated with `partial=True`, and updated.
     - **Soft-Delete:** object with `"id"` and `"_delete": true` -> verified to belong to `record_id`, updated with `is_deleted = True`.
   - After applying child mutations, recompute `summary_aggregations` across all remaining non-deleted child rows for `record_id`, update the parent row, and `await company_db.commit()` atomically.
4. **Cascade Soft-Delete (`DELETE /api/v1/data/{entity_code}/{record_id}`):**
   - Soft-deleting a parent record also sets `is_deleted = True` on all non-deleted child rows in `child_entity` where `foreign_key_field == record_id` in the same transaction.

### 3.4 Flutter Rendering (`DynamicFormScreen`)

- When `field.fieldType == 'subform'`, `DynamicFormScreen` renders a `SubformTableField` widget:
  - Fetches `viewConfigProvider((entityCode: childEntity, viewType: 'form'))` to obtain child `FieldSchema` definitions (types, required flags, dropdown options, relation configs).
  - Renders an inline editable table with columns matching `configJson['columns']`, an **Add Row** button, and per-row **Remove** button (marking existing rows with `_delete: true` in `_formData[field.key]` and removing unsaved rows).
  - Recomputes `summary_aggregations` live in the UI and updates the corresponding parent field controller / `_formData`.
  - Syncs the child row list into `activeFormContextProvider` so the AI Coworker can inspect or patch line items.

---

## 4. AI Coworker Impact (`/api/v1/ai/assist`)

In `src/app/features/company/ai/service.py`:

1. **Schema Enrichment (`_format_entity_schema`):**
   - Include `config_json` for `relation` and `subform` fields.
   - For `subform` fields, embed the `child_entity`'s field list directly inside the parent schema description (and omit `is_child_only` entities from top-level `unlocked_schemas` so the LLM does not try to `open_and_fill` a child table standalone).
2. **Resolving `relation` Fields:**
   - Instruct the LLM: if the numeric `id` for a `relation` field is already present in `current_data`, reuse it; if the user provides a name (e.g., `"for Acme Corp"`), emit a lookup object `{"_lookup": "Acme Corp"}` for that field key.
   - Before returning `AIAssistResponse`, `run_ai_assist` post-processes any `{"_lookup": "<query>"}` value by querying `target_entity` where `display_field ILIKE '%<query>%'` and `is_deleted = False`:
     - **1 match:** replace with the resolved integer `id` (and optionally include `"_display"` hint in `reply`).
     - **0 or >1 matches:** remove the unresolved key from `patch_data` and append a clarification prompt to `reply` asking the user to pick or create the target record.
3. **Pre-filling `subform` Line Items:**
   - The LLM outputs `patch_data[subform_key]` as a JSON array of child row objects matching the child entity's `SysField.key`s (e.g., `{"items": [{"description": "Widget A", "quantity": 3, "unit_price": "25.00", "line_total": "75.00"}]}`).
   - `DynamicFormScreen._applyPatchToFields` merges/appends AI-suggested rows into the `SubformTableField` state without discarding existing manual rows unless explicitly replaced.

---

## 5. Phased Implementation Plan

| Milestone | Scope | Key Deliverables & Verification |
| :--- | :--- | :--- |
| **M1: Backend `relation`** | `SysField.config_json` + `SysEntity.is_child_only` Alembic migration; `SchemaManagerService` FK DDL + SQLite `PRAGMA foreign_keys = ON`; `data/service.py` FK existence check, soft-delete `on_delete` (`RESTRICT`/`SET NULL`), and `_display` hydration. | `pytest` tests for valid/invalid FK creation, `RESTRICT` vs `SET NULL` soft-delete, and `hydrate=true` batched `_display` output. |
| **M2: Flutter `relation`** | `FieldSchema.configJson` & `DynamicRecord.display`; `DynamicFormScreen` `SearchableDropdown` wired to `POST /data/{target}/query` + optional inline create modal; `DynamicListScreen` hydrated label rendering. | `flutter analyze` clean; manual/widget verification of relation lookup, inline creation, and list display. |
| **M3: Backend `subform`** | `SchemaManagerService` skipping virtual `subform` columns; `/bootstrap` filtering `is_child_only`; atomic `create_record`, `patch_record` (insert/update/`_delete`), `delete_record` cascade, `summary_aggregations`, and `get_record` subform hydration. | `pytest` tests for atomic rollback on invalid child row, child update/`_delete`, server-side `SUM` aggregation, and parent cascade soft-delete. |
| **M4: Flutter `subform` & AI Coworker** | `SubformTableField` inline editable grid in `DynamicFormScreen` with live aggregation & `activeFormContextProvider` sync; `ai/service.py` nested schema prompt + `_lookup` resolution. | `flutter analyze` clean; mocked `AsyncOpenAI` `pytest` tests for `relation` `_lookup` resolution and `subform` `open_and_fill` / `patch_form`. |
