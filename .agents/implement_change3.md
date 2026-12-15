Update our Flutter app (`frontend/`) to move the AI Copilot into the right-hand AI Chat side panel, adopt business-friendly terminology (`Company ID`), and add the `Hexadmin` Master Portal, matching our updated FastAPI backend (`http://localhost:8000/api/v1`).

1. **Terminology Refactor (`Company ID` & `Code`):**
   - Replace `tenant_id` / `X-Tenant-ID` / `"demo-tenant"` with `company_id` / `X-Company-ID` / `"demo-company"` across `StorageService`, `ApiClient`, and Login UI labels (display **"Company ID"** on the login screen).
   - Update metadata models/repositories to match `module_code` and `entity_code`.

2. **Move AI Copilot into the Right-Hand Side Panel (`lib/features/ai_chat/`):**
   - Remove the inline `AIQuickCommandBar` from the top of `DynamicFormScreen` and `DashboardScreen` so screens remain clean.
   - Wire the existing right-hand `AI Chat` side panel (`ai_chat` feature) directly to `POST /api/v1/ai/assist`.
   - Maintain a global Riverpod `activeFormContextProvider` holding `{activeEntity: String?, currentData: Map<String, dynamic>}` whenever `DynamicFormScreen` is open (resetting to `{null, {}}` on Dashboard/List/Kanban).
   - When the user sends any message in the right-hand AI Chat panel:
     - Call `POST /api/v1/ai/assist` with `{"text": message, "active_entity": activeEntity, "current_data": currentData}`.
     - Render `response.reply` as the assistant's message bubble in the right-hand chat panel.
     - If `response.action == "open_and_fill"`: Navigate via GoRouter to `/app/${response.targetEntity}/new` with `extra: response.patchData` so the form opens and pre-fills immediately while keeping the AI Chat side panel open for follow-up edits.
     - If `response.action == "patch_form"`: Push `response.patchData` to `activeFormContextProvider` so the open `DynamicFormScreen` updates ONLY those fields in memory without overwriting untouched manual edits.
     - If `response.action == "module_locked"`: Display `response.reply` in the chat bubble (and optionally a snackbar).

3. **Lock Company Module Toggles & Build `Hexadmin` Master Portal (`/master`):**
   - On the regular company `/modules` screen, display active/locked modules as read-only status cards ("Contact Hexadmin to enable additional modules") without toggle switches (since `/api/v1/admin/modules/.../toggle` was removed).
   - Add a `Hexadmin` Master Login mode (or `/master/login` route) calling `POST /api/v1/master/auth/login` (`hexadmin` / `hexadmin123`, storing the Master JWT separately).
   - Build a clean `/master` dashboard where `Hexadmin` can:
     1. View/create Companies (`GET/POST /api/v1/master/companies`) and toggle their modules (`Accounting`, `Tickets`, etc.) ON/OFF (`POST /api/v1/master/companies/{company_id}/modules/{module_code}/toggle`).
     2. Edit the global **Master AI Instruction** (`GET/PUT /api/v1/master/ai-instruction`) and each company's **Company Business Context** (`PATCH /api/v1/master/companies/{company_id}/context`).
     3. Create new custom entities and fields for a company (`POST /api/v1/master/companies/{company_id}/entities` and `POST /api/v1/master/companies/{company_id}/entities/{entity_code}/fields`), dynamically creating real physical SQL tables on the backend.

Run `flutter analyze` and `flutter test` and fix any issues until all checks pass cleanly.
