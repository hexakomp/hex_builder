# Mission: Hex Flutter Template

## 1. Overview & Objective
Build a production-ready, modular, and maintainable Flutter template application following clean architecture and feature-first modularity. 
The template serves as a standardized baseline for scalable Flutter applications with pre-configured routing, theme configuration, REST networking, local storage, state management, shared UI components, and complete feature modules (Auth, Dashboard, Entity CRUD).

---

## 2. Directory & File Structure
> **Rule for Agent**: Preserve this exact folder and file hierarchy without renaming or moving paths.

```text
hex-flutter-template/
├── README.md
├── analysis_options.yaml
├── design.md
├── mission.md
├── pubspec.yaml
├── pubspec.lock
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── config/
│   │   │   ├── app_colors.dart
│   │   │   ├── app_router.dart
│   │   │   ├── app_shadows.dart
│   │   │   ├── app_theme.dart
│   │   │   └── app_typography.dart
│   │   ├── constants/
│   │   │   ├── api_endpoints.dart
│   │   │   └── app_strings.dart
│   │   └── shared_widgets/
│   │       ├── app_badge.dart
│   │       ├── app_button.dart
│   │       ├── app_list_view.dart
│   │       ├── app_metric_card.dart
│   │       ├── app_shell.dart
│   │       ├── app_sidebar.dart
│   │       ├── app_text_field.dart
│   │       ├── custom_dialog.dart
│   │       ├── file_picker_field.dart
│   │       ├── searchable_dropdown.dart
│   │       └── web_pointer_blocker.dart
│   ├── core/
│   │   ├── network/
│   │   │   ├── api_client.dart
│   │   │   └── api_exception.dart
│   │   └── services/
│   │       ├── database_service.dart
│   │       └── storage_service.dart
│   └── modules/
│       ├── auth/
│       │   ├── auth_notifier.dart
│       │   ├── auth_repository.dart
│       │   ├── login_request.dart
│       │   ├── user_model.dart
│       │   ├── screens/
│       │   │   ├── login_screen.dart
│       │   │   └── register_screen.dart
│       │   └── widgets/
│       │       └── auth_form.dart
│       ├── dashboard/
│       │   ├── dashboard_notifier.dart
│       │   └── dashboard_screen.dart
│       └── entity/
│           ├── entity_model.dart
│           ├── entity_notifier.dart
│           ├── entity_repository.dart
│           ├── screens/
│           │   ├── entity_form_screen.dart
│           │   └── entity_list_screen.dart
│           └── widgets/
│               └── entity_card.dart
├── test/
│   ├── core/
│   │   ├── database_service_test.dart
│   │   └── storage_service_test.dart
│   ├── modules/
│   │   ├── auth/
│   │   │   └── auth_notifier_test.dart
│   │   └── entity/
│   │       ├── entity_notifier_test.dart
│   │       └── entity_repository_test.dart
│   └── widgets/
│       └── shared_widgets_test.dart
└── web/
    ├── index.html
    ├── manifest.json
    ├── sqflite_sw.js
    └── sqlite3.wasm

```

---

## 3. Technology Stack & Dependencies

The coding agent should ensure the following dependencies (or compatible equivalents) are configured in `pubspec.yaml`:

- **State Management**: `flutter_riverpod` (`StateNotifier` / `StateNotifierProvider` / `ProviderScope`)
- **Navigation & Routing**: `go_router`
- **Typography & Styling**: `google_fonts`
- **Dialogs & Alerts**: `awesome_dialog`
- **Web Compatibility**: `pointer_interceptor`
- **Local Persistence & Cache**: `shared_preferences`
- **Local Database**: `sqflite`, `sqflite_common_ffi_web`, `path_provider`, `path`
- **HTTP / REST Client**: `http` or `dio`
- **Form & Validation**: `flutter_form_builder`, `form_builder_validators`
- **File Handling & Uploads**: `file_picker`, `form_builder_file_picker`
- **Searchable Dropdowns**: `dropdown_search`
- **Dev / Testing**: `flutter_test`, `flutter_lints`, `sqflite_common_ffi`

---

## 4. Layer & File Specifications

### 4.1. `lib/app/` (Application Level Configuration & Shared UI)
- **`config/app_router.dart`**:
  - Sets up `GoRouter` instance with top-level routes and redirection logic (e.g., auth check).
  - Routes: `/login`, `/register`, `/dashboard`, `/entities`, `/entities/create`, `/entities/edit/:id`.
- **`config/app_theme.dart`**:
  - Defines light and dark `ThemeData` using `GoogleFonts` (e.g., Inter / Poppins).
  - Configures global input decoration, button themes, card themes, and color schemes.
- **`constants/api_endpoints.dart`**:
  - Base URLs and API endpoint route paths (e.g., `baseUrl`, `login`, `register`, `entities`).
- **`constants/app_strings.dart`**:
  - Centralized string constants for app title, validation error messages, button labels, and screen titles.
- **`shared_widgets/app_button.dart`**:
  - Reusable button component supporting multiple variants (primary, secondary, outlined, text/icon) and an integrated loading state indicator.
- **`shared_widgets/app_text_field.dart`**:
  - Standardized text form field supporting prefix/suffix icons, obscure/password toggle, validation rules, helper/error text, and theme-consistent styling.
- **`shared_widgets/app_list_view.dart`**:
  - Reusable generic ListView component supporting search, filter, sort, pull-to-refresh, pagination, and empty/error states.
- **`shared_widgets/searchable_dropdown.dart`**:
  - Generic searchable dropdown component supporting single/multi-selection, remote/local item filtering, custom item builders, and validation.
- **`shared_widgets/file_picker_field.dart`**:
  - Reusable file picker form field with single/multi-file selection, allowed extensions filter, file chip/card preview, and remove actions.
- **`shared_widgets/custom_dialog.dart`**:
  - Reusable wrapper for `AwesomeDialog` providing standard success, error, warning, and confirmation dialogs.
- **`shared_widgets/web_pointer_blocker.dart`**:
  - Reusable widget wrapping `PointerInterceptor` to prevent mouse/touch events from leaking into underlying web platform views/iframes.

### 4.2. `lib/core/` (Foundational Services & Network Engine)
- **`network/api_exception.dart`**:
  - Custom exception class implementing `Exception` (stores `message`, `statusCode`, and raw error response).
- **`network/api_client.dart`**:
  - Core HTTP client with `GET`, `POST`, `PUT`, `DELETE` methods.
  - Automatically attaches auth tokens from `StorageService`.
  - Parses responses and throws structured `ApiException` on non-2xx status codes or timeout/connection failures.
- **`services/storage_service.dart`**:
  - Singleton / wrapper around `SharedPreferences` for storing, retrieving, and clearing tokens, user metadata, and app preferences.
- **`services/database_service.dart`**:
  - Core SQLite database service managing database initialization (supporting mobile, desktop, and web via `sqflite_common_ffi_web`), table creation (`users`, `entities`), schema migrations, and helper query/transaction operations.

### 4.3. `lib/modules/` (Feature Modules - Modular Architecture)

#### A. `auth/`
- **`screens/login_screen.dart`**: UI screen with navigation to registration, triggers login via `authProvider`.
- **`screens/register_screen.dart`**: UI screen for user registration, triggers register via `authProvider`.
- **`widgets/auth_form.dart`**: Reusable form widget using `AppTextField` and `AppButton` with input validation.
- **`auth_notifier.dart`**: `StateNotifier<AuthState>` managing authentication state (`isAuthenticated`, `isLoading`, `currentUser`, `errorMessage`).
- **`auth_repository.dart`**: Interacts with `ApiClient`, `DatabaseService`, and `StorageService` for login, registration, and logout operations.
- **`login_request.dart`**: Model encapsulating login payload (`email`/`username`, `password`) with `toJson()`.
- **`user_model.dart`**: User entity model with `id`, `name`, `email`, `token`, `fromJson()`, and `toJson()`.

#### B. `dashboard/`
- **`dashboard_notifier.dart`**: `StateNotifier<DashboardState>` managing dashboard statistics, activity metrics, and loading states.
- **`dashboard_screen.dart`**: Main landing view displaying summary cards, quick navigation shortcuts, and user profile overview.

#### C. `entity/` (Sample CRUD Feature)
- **`screens/entity_form_screen.dart`**: Form screen for creating or editing an entity using `AppTextField`, `SearchableDropdown`, `FilePickerField`, and `AppButton`.
- **`screens/entity_list_screen.dart`**: Displays searchable/refreshable list of entities with create action and swipe/button delete.
- **`widgets/entity_card.dart`**: UI card displaying individual entity details with action menus (edit, delete).
- **`entity_model.dart`**: Domain entity model representing items with fields (`id`, `title`, `description`, `category`/`status`, `filePath`/`imageUrl`, `createdAt`).
- **`entity_notifier.dart`**: `StateNotifier<EntityState>` maintaining entity list, active selection, loading states, and pagination/filtering.
- **`entity_repository.dart`**: Performs CRUD operations (`fetchList`, `getById`, `create`, `update`, `delete`) via `DatabaseService` and `ApiClient`.

### 4.4. `lib/main.dart`
- Initializes Flutter bindings, platform-specific database adapters, and core services (`StorageService`, `DatabaseService`).
- Wraps root with Riverpod `ProviderScope`.
- Runs `MaterialApp.router` consuming `AppRouter.router` and `AppTheme`.

### 4.5. `test/` (Unit & Widget Test Suites)
- **`core/database_service_test.dart`**: Unit tests verifying SQLite initialization, user table CRUD, entity table CRUD, and schema queries using in-memory FFI database.
- **`core/storage_service_test.dart`**: Unit tests verifying `SharedPreferences` mock persistence, token reading/writing/clearing, and key retrieval.
- **`modules/auth/auth_notifier_test.dart`**: Unit tests testing authentication state transitions (`isLoading`, `isAuthenticated`, error propagation) with `ProviderContainer`.
- **`modules/entity/entity_notifier_test.dart`**: Unit tests testing entity provider operations (fetch, add, update, delete, search/filter) with `ProviderContainer`.
- **`modules/entity/entity_repository_test.dart`**: Unit tests verifying entity repository persistence and local database querying.
- **`widgets/shared_widgets_test.dart`**: Widget tests validating `AppButton`, `AppTextField`, and `AppListView` rendering and interaction behavior.

### 4.6. `web/` & Root Configurations
- **`web/sqflite_sw.js` & `web/sqlite3.wasm`**: Service worker and WebAssembly binaries enabling SQLite database operations within Chrome/Web browsers.
- **`analysis_options.yaml`**: Configures Flutter linter rules and static analysis standards.
- **`pubspec.yaml`**: Configures all production/dev dependencies, dependency overrides, and Flutter asset definitions.
- **`README.md`**: Project documentation, getting started instructions, and architecture breakdown.

---

## 5. Architectural Principles & Coding Rules for Agent
1. **Separation of Concerns**:
   - UI widgets **must not** make direct HTTP calls or direct `SharedPreferences` access.
   - Flow: **UI Widget (ConsumerWidget / ConsumerState)** $\rightarrow$ **Riverpod StateNotifier / Provider** $\rightarrow$ **Repository** $\rightarrow$ **DatabaseService / ApiClient / StorageService**.
2. **Error Handling & State**:
   - All async methods in state notifiers must handle loading states (`isLoading = true/false`) and catch `ApiException`, setting appropriate error state.
   - Errors should trigger user-friendly dialogs via `CustomDialog`.
3. **Null Safety & Types**:
   - Strong typing throughout; avoid `dynamic` where model classes can be used.
   - Use `const` constructors where applicable for optimal rendering performance.
4. **Web & Platform Readiness**:
   - Ensure pointer interception is handled on overlay widgets on web platforms using `WebPointerBlocker`.
   - Responsive layouts suitable for both mobile and desktop/web viewports.

---

## 6. Verification & Implementation Checklist
When implementing or modifying code based on this template, ensure:
- [ ] Dependencies in `pubspec.yaml` resolve cleanly without version conflicts.
- [ ] All file paths conform strictly to the folder structure.
- [ ] No circular dependencies between `modules/`, `core/`, and `app/`.
- [ ] `flutter analyze` runs with 0 errors and 0 warnings.
- [ ] Navigation flows seamlessly across Auth $\leftrightarrow$ Dashboard $\leftrightarrow$ Entity CRUD.
