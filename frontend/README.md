# Hex Flutter Template

A production-ready, modular Flutter application template built with **Clean Architecture**, **feature-first modularity**, **Riverpod**, **GoRouter**, **SQLite** (mobile, desktop, and web via `sqflite_common_ffi_web`), and a reusable design system.

Use this repository as a starting point for new Flutter applications—either manually or by handing the [Coding Agent Prompt](#coding-agent-bootstrap-prompt) below to your AI coding assistant.

---

## Key Features

- **State Management**: `flutter_riverpod` (`StateNotifier` / `StateNotifierProvider`)
- **Routing & Auth Guards**: `go_router` with reactive auth redirect in `lib/app.dart`
- **Local Persistence**:
  - `DatabaseService` (`sqflite` + `sqflite_common_ffi` + `sqflite_common_ffi_web`)
  - `StorageService` (`shared_preferences` wrapper)
- **Networking**: `ApiClient` & `ApiException` (`http`) with automatic auth token injection
- **Theming**: Light & dark `ThemeData` (`AppTheme`, `AppColors`, `themeModeProvider`) with `google_fonts`
- **Shared UI Kit (`lib/core/widgets/`)**:
  - `AppShell`, `AppSidebar`, `ThemeToggleButton`
  - `AppButton`, `AppTextField`, `AppBadge`, `AppMetricCard`, `AppListView`
  - `SearchableDropdown`, `FilePickerField`, `CustomDialog` (`awesome_dialog`), `WebPointerBlocker`
- **Starter Feature Modules (`lib/features/`)**:
  - `auth` — Login, Register, `LocalAuthRepository`, `AuthRepository` interface
  - `dashboard` — Summary metrics & overview screen
  - `entity` — Full CRUD reference module (list, search/filter, create/edit form, SQLite repository)
  - `ai_chat` — Collapsible AI chat sidebar widget, provider, and repository

---

## Project Structure

```text
lib/
├── main.dart                     # App entrypoint & core service initialization
├── app.dart                      # HexApp root widget & GoRouter configuration
├── core/
│   ├── config/                   # AppConfig, AppStrings, ApiEndpoints
│   ├── di/                       # Riverpod core providers (DB, Storage, ApiClient)
│   ├── network/                  # ApiClient & ApiException
│   ├── services/                 # DatabaseService (SQLite) & StorageService
│   ├── theme/                    # AppColors, AppTheme, themeModeProvider
│   └── widgets/                  # Shared reusable UI components
└── features/
    ├── ai_chat/                  # ai_chat.dart barrel + src/
    ├── auth/                     # auth.dart barrel + src/
    ├── dashboard/                # dashboard.dart barrel + src/
    └── entity/                   # entity.dart barrel + src/
test/
├── core/                         # DatabaseService & StorageService tests
├── features/                     # Auth & Entity unit/notifier/repository tests
└── widgets/                      # AppShell & shared widget tests
web/                              # Web entrypoints & SQLite WASM assets
```

---

## How to Use This Template in a New Project

### 1. Create Your New Repository / Local Copy

Option A — **GitHub "Use this template"** (recommended):
1. Click **Use this template** -> **Create a new repository** on GitHub.
2. Clone your new repository:
   ```bash
   git clone https://github.com/<your-org>/<your-new-app>.git
   cd <your-new-app>
   ```

Option B — **Clone directly and point to a new remote**:
```bash
git clone https://github.com/hexakomp/hex-flutter-template.git my_new_app
cd my_new_app
git remote remove origin
git remote add origin https://github.com/<your-org>/my_new_app.git
```

### 2. Generate Platform Runners (Android, iOS, Desktop)

This template ships with `lib/`, `test/`, and `web/` to stay lightweight. To generate native platform folders (`android/`, `ios/`, `windows/`, `macos/`, `linux/`) and set your package name in one step, run:

```bash
flutter create . --project-name my_new_app --org com.example
```

> **Note:** `flutter create .` preserves existing files in `lib/`, `test/`, and `web/` while generating missing platform directories. Review `pubspec.yaml` and `web/index.html` afterward if `flutter create` prompts or skips existing files.

### 3. Install Dependencies & Verify

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

### 4. Customize Branding, Config & Features

1. **`pubspec.yaml`**: Update `name` and `description`.
2. **Package Imports**: Replace `package:hex_flutter_template/` in `test/` (and any `lib/` imports if used) with `package:<your_package_name>/`.
3. **`lib/core/config/app_config.dart`**: Update `apiBaseUrl`, `authSalt`, and `databaseName`.
4. **`lib/core/config/app_strings.dart`**: Update `appTitle`, `appTagline`, `sidebarBrandName`, `sidebarBrandSubtitle`, and dashboard metric labels.
5. **`web/index.html` & `web/manifest.json`**: Update `<title>`, `apple-mobile-web-app-title`, `name`, `short_name`, and `description`.
6. **Add New Features**: Copy `lib/features/entity/` as a blueprint for each new domain module, keeping a single barrel file (`lib/features/<feature>/<feature>.dart`) and internal `src/` folder.

---

## Coding Agent Bootstrap Prompt

Copy and paste the prompt below into your coding agent (Antigravity, Cursor, Claude Code, etc.) right after cloning this template into a new project. Fill in the bracketed placeholders first:

```markdown
I just created a new Flutter project from `https://github.com/hexakomp/hex-flutter-template.git`.
Help me bootstrap and customize this template for my new application:

- **Project / Package Name (snake_case)**: `[e.g. acme_inventory]`
- **Display App Title**: `[e.g. Acme Inventory]`
- **App Tagline / Description**: `[e.g. Smart warehouse & stock management]`
- **Organization / Bundle ID Prefix**: `[e.g. com.acme]`
- **Target Platforms**: `[e.g. web, android, ios, windows]`
- **Local DB Filename**: `[e.g. acme_inventory.db]`
- **API Base URL (if applicable)**: `[e.g. https://api.acme.com/api/v1]`
- **Primary Domain Entities / Features to Build**: `[e.g. Replace or extend the sample "entity" feature with Products and Orders]`

Please perform the following actions:
1. Update `pubspec.yaml` (`name`, `description`) and update all `package:hex_flutter_template/` imports in `test/` (and `lib/` if any) to the new package name.
2. Generate any missing platform runner directories for the target platforms (e.g. `flutter create . --project-name <package_name> --org <org>`) without overwriting existing `lib/`, `test/`, or `web/` customizations.
3. Update `lib/core/config/app_config.dart` (`databaseName`, `authSalt`, `apiBaseUrl`) and `lib/core/config/app_strings.dart` (`appTitle`, `appTagline`, `sidebarBrandName`, `sidebarBrandSubtitle`, and dashboard metric labels).
4. Update `web/index.html` and `web/manifest.json` with the new app title and description.
5. Update `lib/app.dart` (`HexApp` or rename if appropriate) and `lib/core/widgets/app_sidebar.dart` navigation items to match the new domain features.
6. Keep the existing clean architecture (`lib/core/` for shared services/theme/widgets and `lib/features/<feature>/` with a `<feature>.dart` barrel + `src/`). Use `lib/features/entity/` as the reference pattern when creating new features.
7. Run `flutter pub get`, `flutter analyze`, and `flutter test` after your changes and report the results.
```

---

## Running Tests

```bash
flutter analyze
flutter test
```
