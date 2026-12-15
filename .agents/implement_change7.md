# Task: Security & Auth Hardening

## Scope & Constraints
- **ONLY** implement the two security tasks listed below:
  1. Prevent cross-company JWT replay on the backend.
  2. Migrate Flutter token storage from `SharedPreferences` to `flutter_secure_storage`.
- **DO NOT** modify module templates, dynamic CRUD logic, currency types, or add `pytest` suites in this task.

---

## Step 1: Create a New Git Branch
1. Ensure the working tree is clean (`git status`).
2. Create and switch to a new branch:
   ```bash
   git checkout -b feat/phase1-security-auth-hardening
   ```

---

## Step 2: Prevent Cross-Company JWT Replay (Backend)
Update company authentication and JWT verification in `src/app/core/security.py` and `src/app/features/company/auth/`:

1. **Embed `company_id` in Company JWT Claims:**
   - Inspect how `hex_fastapi_core` issues access and refresh tokens for `/api/v1/auth/login`, `/api/v1/auth/login/pin`, `/api/v1/auth/signup`, and `/api/v1/auth/refresh`.
   - Ensure every company-scoped `access_token` and `refresh_token` includes `"company_id": resolved_company.id` in its JWT payload (using `hex_fastapi_core` extra-claims hooks if supported, or a clean wrapper around the token creation/router).
2. **Enforce Strict Company Match in `get_current_user`:**
   - Decode the Bearer JWT and read the `company_id` claim.
   - Compare it against `resolved_company.id` (resolved from `X-Company-ID` or subdomain).
   - If `company_id` is missing from the token or `token_company_id != resolved_company.id`, raise `HTTPException(status_code=403, detail="Token is not valid for this company")`.
3. **Enforce Strict Company Match on `/api/v1/auth/refresh`:**
   - Verify the refresh token's `company_id` matches `resolved_company.id` before issuing a new token pair; return `403` on mismatch.
4. **Keep Master JWT Unaffected:**
   - Do not alter `get_current_master_user` (`role == "hexadmin"`) or `/api/v1/master/auth/login`.

---

## Step 3: Migrate Flutter Token Storage to `flutter_secure_storage`
Update `frontend/` so sensitive tokens are no longer stored in plain `SharedPreferences`:

1. **Add Dependency:**
   - Add `flutter_secure_storage` to `frontend/pubspec.yaml` and run `flutter pub get`.
2. **Update `StorageService` (`frontend/lib/core/services/storage_service.dart`):**
   - Move `auth_token`, `refresh_token`, and `master_auth_token` to `FlutterSecureStorage`.
   - Keep non-sensitive settings (`company_id`, `is_dark_mode`, `auth_user_json`) in `SharedPreferences`.
   - On initialization (or first read), if any old token keys still exist in `SharedPreferences`, migrate them into `FlutterSecureStorage` and remove them from `SharedPreferences`.
   - Ensure logout / clear methods delete the token keys from `FlutterSecureStorage`.
3. **Update Callers (`ApiClient`, `authProvider`, `masterAuthProvider`, etc.):**
   - Update all token read/write/clear calls to work cleanly with async `FlutterSecureStorage` (or hydrate an in-memory cache in `StorageService` during app startup so existing synchronous getters remain safe if preferred).
   - Ensure Web, Windows, Android, and iOS builds remain compatible (no platform-specific crashes when reading/writing secure storage).

---

## Step 4: Verification
1. Run backend lint & format checks:
   ```bash
   uv run ruff check src/
   uv run ruff format --check src/
   ```
2. Verify the backend boots cleanly:
   ```bash
   uv run python -c "from app.main import app; print('FastAPI app loaded:', len(app.routes), 'routes')"
   ```
3. Manually verify (via curl or Python script) that:
   - Logging into Company A returns a JWT containing `"company_id": "<company_a_id>"`.
   - Sending Company A's JWT with `X-Company-ID: <company_b_id>` to `/api/v1/users/me` or `/api/v1/bootstrap` returns `403 Forbidden`.
4. Run Flutter dependency install and static analysis:
   ```bash
   cd frontend && flutter pub get && flutter analyze
   ```
5. Summarise all modified files and show `git status`.