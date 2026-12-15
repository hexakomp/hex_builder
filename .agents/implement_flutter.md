I just created a new Flutter project from `https://github.com/hexakomp/hex-flutter-template.git`. Customize and extend this template into a cross-platform (Web, Windows, Android, iOS) metadata-driven ERP frontend connected to our FastAPI backend (`http://localhost:8000/api/v1`).

1. **Bootstrap & Platform Runners:**
   - Update `pubspec.yaml` (`name: hex_erp`, `description: AI-Powered Modular ERP`) and update all `package:hex_flutter_template/` imports across `lib/` and `test/` to `package:hex_erp/`.
   - Run `flutter create . --project-name hex_erp --org com.hexakomp` to generate missing `android/`, `ios/`, and `windows/` runners without overwriting existing `lib/`, `test/`, or `web/` files.
   - Update `lib/core/config/app_config.dart` (`apiBaseUrl: 'http://localhost:8000/api/v1'`) and `lib/core/config/app_strings.dart` (`appTitle: 'HexERP'`, `sidebarBrandName: 'HexERP'`).

2. **Networking & Multi-Tenant Headers (`lib/core/network/`):**
   - Update `ApiClient` so every request automatically attaches `Authorization: Bearer <token>` and `X-Tenant-ID: demo-tenant` (stored in `StorageService`).
   - Connect `lib/features/auth/` (`AuthRepository`) to FastAPI's `/auth/login` and `/users/me` endpoints instead of local SQLite.

3. **Dynamic Bootstrap & Pay-to-Unlock Navigation (`lib/core/widgets/app_sidebar.dart` & `lib/app.dart`):**
   - Create a Riverpod `bootstrapProvider` that fetches `GET /api/v1/bootstrap` on login.
   - Dynamically populate `AppSidebar` (and responsive mobile drawer) with the unlocked entities returned by `/bootstrap` (e.g., `Invoices`, `Tickets`), plus a `Dashboard` item and a `Modules` settings item.

4. **Dynamic Metadata Renderers (Replace/Extend `lib/features/entity/`):**
   - **`DynamicListScreen` (`/app/:entity`):**
     - Fetches `GET /api/v1/views/:entity/list` and `POST /api/v1/data/:entity/query`.
     - Renders a responsive `DataTable` on desktop/web (`width >= 800`) and card list (`AppListView`) on mobile (`width < 800`), with a search bar, a "+ New" button, and a view-switcher toggle if the entity also supports `kanban` (like `tickets`).
   - **`DynamicKanbanScreen` (`/app/:entity/kanban`):**
     - Fetches `GET /api/v1/views/:entity/kanban` and `POST /api/v1/data/:entity/query`.
     - Renders horizontal scrollable columns based on `config_json['columns']` (e.g., `Open`, `In Progress`, `Resolved`) grouping cards by `group_by_field` (`status`).
     - Support drag-and-drop (`LongPressDraggable` + `DragTarget`) between columns: dropping a card optimistically moves it in UI and fires `PATCH /api/v1/data/:entity/:id` to update `status`.
   - **`DynamicFormScreen` (`/app/:entity/new` and `/app/:entity/:id`):**
     - Fetches `GET /api/v1/views/:entity/form` and dynamically builds form widgets (`AppTextField`, `SearchableDropdown`, date picker, number input) from the `fields` JSON array.
     - Maintain a live in-memory `Map<String, dynamic> formData` state synced with all controllers/dropdowns.
     - Accept optional `Map<String, dynamic>? initialPrefill` via GoRouter `extra` so dashboard AI commands immediately prefill a new form in memory without saving to DB yet.
     - On **Save**, call `POST /api/v1/data/:entity` (for new) or `PATCH /api/v1/data/:entity/:id` (for edit).

5. **AI Text-to-Form Assistant (Dashboard + Form Copilot):**
   - Connect `lib/features/ai_chat/` and add a prominent **"AI Quick Command"** bar on both the **Dashboard** and at the top of **`DynamicFormScreen`**.
   - Submitting text calls `POST /api/v1/ai/assist` with `{"text": prompt, "active_entity": currentEntityOrNull, "current_data": currentFormDataOrEmpty}`.
   - Handle the response:
     - If `action == "open_and_fill"`: Navigate via GoRouter to `/app/$targetEntity/new` passing `patch_data` as `extra` so the form opens pre-filled.
     - If `action == "patch_form"`: Merge ONLY the keys in `patch_data` into the open `DynamicFormScreen`'s live `formData` and update the corresponding `TextEditingController`/dropdown values without overwriting manual user edits.
     - If `action == "module_locked"`: Show a clear snackbar/dialog telling the user to unlock that module.

6. **Module Store / Pay-to-Unlock Demo Screen (`/modules`):**
   - Create a simple screen listing `Accounting` and `Tickets` with `Switch` toggles calling `POST /api/v1/admin/modules/{module_slug}/toggle` and invalidating `bootstrapProvider` so the sidebar updates live.

Keep the existing clean architecture (`lib/core/` and `lib/features/<feature>/`), run `flutter pub get`, `flutter analyze`, and `flutter test`, and fix any analyzer or test errors.
