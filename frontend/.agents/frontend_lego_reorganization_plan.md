# Frontend LEGO Architecture Reorganization Plan (Pragmatic / Lean Edition)

**Target Project:** `hex-flutter-template`  
**Location:** `.agents/frontend_lego_reorganization_plan.md`  
**Status:** Approved Architecture Plan (Ready for Implementation)  

---

## 1. Executive Summary & Core Principles

This implementation plan defines the step-by-step strategy to reorganize the frontend of `hex-flutter-template` into a modular, copy-pasteable **LEGO Brick Architecture**.

### The Core Rules

1. **Keep `core/` tiny:** Only generic, app-agnostic tools belong in `core/` (HTTP client, theme tokens, theme builders, shared UI buttons, base storage). **Never put domain models or business logic (e.g. `Entity`, `User`, `ChatMessage`) in `core/`.**
2. **Make each feature self-contained (100% Portable Bricks):** Everything a feature needs (models, API/storage services, Riverpod state providers, screens, and widgets) lives inside its own folder under `lib/features/<feature>/`. Each feature folder can be copied and pasted into any other Flutter project with minimal dependencies.
3. **Pragmatic Folder Rule (No Single-File Folders):** **Only create a subfolder when there are 2 or more files of that category.** If a category has only a single file (e.g. a single provider or a single screen), place it directly inside `src/`. This eliminates folder bloat and deep nesting while keeping the codebase clean and fast to navigate.

---

## 2. Target LEGO Structure Overview

```
lib/
├── main.dart                               # App bootstrap & service initializations
├── app.dart                                # Master router, theme mode wiring & HexApp
│
├── core/                                   # ONLY generic, app-agnostic tools & utilities
│   ├── config/                             # 3 files -> Folder kept
│   │   ├── app_config.dart                 # Environment variables & timeouts
│   │   ├── app_strings.dart                # Generic app strings / labels
│   │   └── api_endpoints.dart              # Base API endpoint constants
│   ├── network/                            # 2 files -> Folder kept
│   │   ├── api_client.dart                 # App-agnostic HTTP wrapper (http/Dio)
│   │   └── api_exception.dart              # Network exception definitions
│   ├── theme/                              # 2 files -> Folder kept
│   │   ├── app_colors.dart                 # Color constants, tokens & AppSemanticColors
│   │   └── app_theme.dart                  # Light and Dark ThemeData builders
│   ├── services/                           # 2 files -> Folder kept
│   │   ├── storage_service.dart            # SharedPreferences wrapper
│   │   └── database_service.dart           # SQLite helper / table manager
│   ├── di/                                 # Dependency injection
│   │   └── core_providers.dart             # Core service providers
│   └── widgets/                            # Multiple reusable generic UI bricks
│       ├── app_button.dart
│       ├── app_badge.dart
│       ├── app_text_field.dart
│       ├── app_metric_card.dart
│       ├── app_list_view.dart
│       ├── custom_dialog.dart
│       ├── file_picker_field.dart
│       ├── searchable_dropdown.dart
│       ├── theme_toggle_button.dart
│       ├── web_pointer_blocker.dart
│       ├── app_sidebar.dart
│       └── app_shell.dart                  # Responsive desktop/mobile app shell
│
└── features/                               # 100% Portable Bricks (Copy-paste any folder!)
    │
    ├── auth/                               # Self-contained Authentication Brick
    │   ├── auth.dart                       # Public Barrel (exports screens, public models & authProvider)
    │   └── src/
    │       ├── auth_provider.dart          # 1 provider -> directly in src/ (no single-file folder)
    │       ├── auth_form.dart              # 1 widget -> directly in src/ (no single-file folder)
    │       ├── models/                     # 2 files -> models/ folder kept
    │       │   ├── user_model.dart
    │       │   └── login_request.dart
    │       ├── services/                   # 2 files -> services/ folder kept
    │       │   ├── auth_repository.dart    # Abstract contract (IAuthRepository)
    │       │   └── local_auth_repository.dart # Implementation (SQLite + hashing)
    │       └── screens/                    # 2 files -> screens/ folder kept
    │           ├── login_screen.dart
    │           └── register_screen.dart
    │
    ├── dashboard/                          # Self-contained Dashboard Brick (Flat & Lean)
    │   ├── dashboard.dart                  # Public Barrel (exports DashboardScreen, dashboardProvider)
    │   └── src/
    │       ├── dashboard_screen.dart       # 1 screen -> directly in src/
    │       └── dashboard_provider.dart     # 1 provider -> directly in src/
    │
    ├── entity/                             # Self-contained Entity / CRUD Brick
    │   ├── entity.dart                     # Public Barrel (exports screens, EntityModel, entityProvider)
    │   └── src/
    │       ├── entity_provider.dart        # 1 provider -> directly in src/
    │       ├── entity_card.dart            # 1 widget -> directly in src/
    │       ├── models/                     # 2 files -> models/ folder kept
    │       │   ├── entity_model.dart
    │       │   └── entity_status.dart
    │       ├── services/                   # 2 files -> services/ folder kept
    │       │   ├── entity_repository.dart  # Abstract contract (IEntityRepository)
    │       │   └── sqlite_entity_repository.dart # SQLite implementation
    │       └── screens/                    # 2 files -> screens/ folder kept
    │           ├── entity_list_screen.dart
    │           └── entity_form_screen.dart
    │
    └── ai_chat/                            # Completely independent portable AI Brick
        ├── ai_chat.dart                    # Public Barrel (exports AiChatSidebar, providers)
        └── src/
            ├── chat_message.dart           # 1 model -> directly in src/
            ├── chat_repository.dart        # 1 service -> directly in src/
            ├── ai_chat_provider.dart       # 1 provider -> directly in src/
            └── widgets/                    # 2 widgets -> widgets/ folder kept
                ├── ai_chat_sidebar.dart
                └── ai_message_bubble.dart
```

---

## 3. Detailed File Mapping Table

| Current Path | Target Path | Rationale / Folder Rule |
| :--- | :--- | :--- |
| **App Root** | | |
| `lib/main.dart` | `lib/main.dart` | App bootstrap & initializations. |
| `lib/app/config/app_router.dart` + `HexApp` | `lib/app.dart` | Master router & theme mode wiring. |
| **Core Network & Config** | | |
| `lib/core/network/api_client.dart` | `lib/core/network/api_client.dart` | 2 network files (`api_client` + `api_exception`) -> `core/network/`. |
| `lib/core/network/api_exception.dart` | `lib/core/network/api_exception.dart` | Kept in `core/network/`. |
| `lib/core/config/app_config.dart` | `lib/core/config/app_config.dart` | 3 config files -> `core/config/`. |
| `lib/app/constants/app_strings.dart` | `lib/core/config/app_strings.dart` | Centralized strings & labels. |
| `lib/app/constants/api_endpoints.dart` | `lib/core/config/api_endpoints.dart` | Centralized API routes. |
| **Core Theme & Services** | | |
| `lib/app/config/app_theme.dart` (colors) | `lib/core/theme/app_colors.dart` | 2 theme files (`app_colors` + `app_theme`) -> `core/theme/`. |
| `lib/app/config/app_theme.dart` (theme) | `lib/core/theme/app_theme.dart` | Light and dark ThemeData builders. |
| `lib/core/services/storage_service.dart` | `lib/core/services/storage_service.dart` | 2 service files (`storage` + `database`) -> `core/services/`. |
| `lib/core/services/database_service.dart` | `lib/core/services/database_service.dart` | SQLite helper & tables. |
| `lib/core/di/core_providers.dart` | `lib/core/di/core_providers.dart` | Core service providers. |
| **Core Shared Widgets** | | |
| `lib/app/shared_widgets/*` (12 files) | `lib/core/widgets/*` | Multiple generic widgets -> `core/widgets/`. |
| **Features: Auth Brick** | | |
| `lib/modules/auth/auth.dart` | `lib/features/auth/auth.dart` | Public barrel file. |
| `lib/modules/auth/auth_notifier.dart` | `lib/features/auth/src/auth_provider.dart` | **Directly in `src/`** (only 1 provider file, no `providers/` folder). |
| `lib/modules/auth/widgets/auth_form.dart` | `lib/features/auth/src/auth_form.dart` | **Directly in `src/`** (only 1 widget file, no `widgets/` folder). |
| `lib/modules/auth/user_model.dart` | `lib/features/auth/src/models/user_model.dart` | 2 model files -> `src/models/`. |
| `lib/modules/auth/login_request.dart` | `lib/features/auth/src/models/login_request.dart` | Kept in `src/models/`. |
| `lib/modules/auth/repositories/i_auth_repository.dart` | `lib/features/auth/src/services/auth_repository.dart` | 2 service files -> `src/services/`. |
| `lib/modules/auth/auth_repository.dart` | `lib/features/auth/src/services/local_auth_repository.dart` | Kept in `src/services/`. |
| `lib/modules/auth/screens/login_screen.dart` | `lib/features/auth/src/screens/login_screen.dart` | 2 screen files -> `src/screens/`. |
| `lib/modules/auth/screens/register_screen.dart`| `lib/features/auth/src/screens/register_screen.dart` | Kept in `src/screens/`. |
| **Features: Dashboard Brick (Flat & Lean)** | | |
| `lib/modules/dashboard/dashboard.dart` | `lib/features/dashboard/dashboard.dart` | Public barrel file. |
| `lib/modules/dashboard/dashboard_screen.dart` | `lib/features/dashboard/src/dashboard_screen.dart` | **Directly in `src/`** (only 1 screen file). |
| `lib/modules/dashboard/dashboard_notifier.dart` | `lib/features/dashboard/src/dashboard_provider.dart` | **Directly in `src/`** (only 1 provider file). |
| **Features: Entity Brick** | | |
| `lib/modules/entity/entity.dart` | `lib/features/entity/entity.dart` | Public barrel file. |
| `lib/modules/entity/entity_notifier.dart` | `lib/features/entity/src/entity_provider.dart` | **Directly in `src/`** (only 1 provider file). |
| `lib/modules/entity/widgets/entity_card.dart` | `lib/features/entity/src/entity_card.dart` | **Directly in `src/`** (only 1 widget file). |
| `lib/modules/entity/entity_model.dart` | `lib/features/entity/src/models/entity_model.dart` | 2 model files -> `src/models/`. |
| `lib/modules/entity/entity_status.dart` | `lib/features/entity/src/models/entity_status.dart` | Kept in `src/models/`. |
| `lib/modules/entity/repositories/i_entity_repository.dart` | `lib/features/entity/src/services/entity_repository.dart` | 2 service files -> `src/services/`. |
| `lib/modules/entity/entity_repository.dart` | `lib/features/entity/src/services/sqlite_entity_repository.dart` | Kept in `src/services/`. |
| `lib/modules/entity/screens/entity_list_screen.dart` | `lib/features/entity/src/screens/entity_list_screen.dart` | 2 screen files -> `src/screens/`. |
| `lib/modules/entity/screens/entity_form_screen.dart` | `lib/features/entity/src/screens/entity_form_screen.dart` | Kept in `src/screens/`. |
| **Features: AI Chat Brick** | | |
| `lib/modules/ai_chat/ai_chat.dart` | `lib/features/ai_chat/ai_chat.dart` | Public barrel file. |
| `lib/modules/ai_chat/models/chat_message.dart` | `lib/features/ai_chat/src/chat_message.dart` | **Directly in `src/`** (only 1 model file). |
| `lib/modules/ai_chat/providers/ai_chat_provider.dart` | `lib/features/ai_chat/src/ai_chat_provider.dart` | **Directly in `src/`** (only 1 provider file). |
| *(new helper)* | `lib/features/ai_chat/src/chat_repository.dart` | **Directly in `src/`** (only 1 service file). |
| `lib/modules/ai_chat/widgets/ai_chat_sidebar.dart` | `lib/features/ai_chat/src/widgets/ai_chat_sidebar.dart` | 2 widget files -> `src/widgets/`. |
| `lib/modules/ai_chat/widgets/ai_message_bubble.dart` | `lib/features/ai_chat/src/widgets/ai_message_bubble.dart` | Kept in `src/widgets/`. |
| **Deletions / Cleanup** | | |
| `lib/app/` (entire directory) | *Removed after files are migrated to `core/` and `lib/app.dart`* | Clean root level. |
| `lib/modules/` (entire directory) | *Removed after files are migrated to `features/`* | Eliminates all duplicate files and outdated structure. |

---

## 4. Step-by-Step Implementation Execution Plan

### Step 1: Create Target Folder Structure
Set up directories adhering strictly to the **No Single-File Folder** rule:
- `lib/core/config`, `lib/core/network`, `lib/core/theme`, `lib/core/services`, `lib/core/di`, `lib/core/widgets`
- `lib/features/auth/src/models`, `lib/features/auth/src/services`, `lib/features/auth/src/screens`
- `lib/features/dashboard/src` (flat, no subfolders needed!)
- `lib/features/entity/src/models`, `lib/features/entity/src/services`, `lib/features/entity/src/screens`
- `lib/features/ai_chat/src/widgets` (only `widgets/` folder needed!)

### Step 2: Establish Core Bricks (Theme, Network, Config, Widgets, Services)
1. **`lib/core/theme/`**:
   - `app_colors.dart`: Color constants, design tokens (`kRadius`), `AppSemanticColors`.
   - `app_theme.dart`: `lightTheme` and `darkTheme` builders using `app_colors.dart`.
2. **`lib/core/config/`**:
   - `app_config.dart`, `app_strings.dart`, `api_endpoints.dart`.
3. **`lib/core/widgets/`**:
   - Move shared widgets from `lib/app/shared_widgets/` to `lib/core/widgets/`.
   - Update imports in `app_shell.dart` and `app_sidebar.dart` to reference `core/` and `features/`.
4. **`lib/core/services/` & `lib/core/di/`**:
   - `storage_service.dart`, `database_service.dart`, `core_providers.dart`.

### Step 3: Implement `lib/app.dart` & Streamline `lib/main.dart`
1. Create `lib/app.dart`:
   - Contains `HexApp` widget.
   - Hosts `routerProvider` (`GoRouter` configuration wiring routes to `/login`, `/register`, `/dashboard`, `/entities`).
   - Hosts `themeModeProvider`.
2. Clean `lib/main.dart`:
   - Initialize Flutter binding, `StorageService`, and `DatabaseService`.
   - Run `ProviderScope(child: HexApp())` imported from `app.dart`.

### Step 4: Reorganize Feature: `auth`
1. Models: `lib/features/auth/src/models/` (`user_model.dart`, `login_request.dart`).
2. Services: `lib/features/auth/src/services/` (`auth_repository.dart`, `local_auth_repository.dart`).
3. Screens: `lib/features/auth/src/screens/` (`login_screen.dart`, `register_screen.dart`).
4. Flat in `src/`: `auth_provider.dart` and `auth_form.dart`.
5. Public Barrel: `lib/features/auth/auth.dart` (exports `LoginScreen`, `RegisterScreen`, `authProvider`, `AuthState`, `User`).

### Step 5: Reorganize Feature: `dashboard`
1. Flat in `src/`:
   - `dashboard_screen.dart`
   - `dashboard_provider.dart`
2. Public Barrel: `lib/features/dashboard/dashboard.dart` (exports `DashboardScreen`, `dashboardProvider`).

### Step 6: Reorganize Feature: `entity`
1. Models: `lib/features/entity/src/models/` (`entity_model.dart`, `entity_status.dart`).
2. Services: `lib/features/entity/src/services/` (`entity_repository.dart`, `sqlite_entity_repository.dart`).
3. Screens: `lib/features/entity/src/screens/` (`entity_list_screen.dart`, `entity_form_screen.dart`).
4. Flat in `src/`: `entity_provider.dart` and `entity_card.dart`.
5. Public Barrel: `lib/features/entity/entity.dart` (exports `EntityListScreen`, `EntityFormScreen`, `entityProvider`, `EntityModel`).

### Step 7: Reorganize Feature: `ai_chat`
1. Flat in `src/`:
   - `chat_message.dart` (model)
   - `chat_repository.dart` (service)
   - `ai_chat_provider.dart` (provider)
2. Widgets: `lib/features/ai_chat/src/widgets/` (`ai_chat_sidebar.dart`, `ai_message_bubble.dart`).
3. Public Barrel: `lib/features/ai_chat/ai_chat.dart` (exports `AiChatSidebar`, `aiChatMessagesProvider`, `chatSidebarOpenProvider`).

### Step 8: Remove Obsolete Code & Directory Cleanup
1. Delete old `lib/modules/` directory completely.
2. Delete old `lib/app/` directory completely.
3. Verify no lingering duplicate or orphan files exist.

### Step 9: Update Tests
Update imports in all test suites:
- `test/core/storage_service_test.dart`
- `test/core/database_service_test.dart`
- `test/widgets/shared_widgets_test.dart`
- Move & update module tests into `test/features/`:
  - `test/features/auth/auth_provider_test.dart`
  - `test/features/entity/entity_provider_test.dart`
  - `test/features/entity/entity_repository_test.dart`

### Step 10: Validation & Verification
1. Run `flutter analyze` to ensure 0 lint errors, 0 missing imports, and 0 warnings.
2. Run `flutter test` to ensure all unit and widget tests pass 100%.

---

## 5. Portability Verification Checklist (The "Lego Test")
Each feature brick must pass this checklist:
- [ ] **No Single-File Folders:** Are 1-file categories kept flat inside `src/` to avoid folder bloat? Yes.
- [ ] **Self-Contained:** Can `features/ai_chat` or `features/dashboard` be moved to another project as a single folder? Yes.
- [ ] **Public Barrel:** Does the public barrel file only export screens, providers, and public contracts? Yes.
- [ ] **Tiny Core:** Is `core/` completely free of business models (`Entity`, `User`, `ChatMessage`)? Yes.
