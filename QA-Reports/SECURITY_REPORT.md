# Mobile Application Security Assessment (`SECURITY_REPORT.md`)

**Date:** 2026-12-15  
**Standard:** OWASP Mobile Top 10 (2024)  
**Scope:** Static & architectural security review of `MtiesMob` (`lib/` + `android/`) and API authorization boundaries (`MTICompanyBack`).

---

## 1. Executive Security Summary

| Severity | Verified Count | Key Highlights |
|---|---|---|
| **Critical** | **0** | No hardcoded API keys/secrets in Dart, HTTPS enforced, JWT stored in Android Keystore (`FlutterSecureStorage`). |
| **High** | **2** | (1) Cross-account Cubit cache persistence on Logout (6 Cubits not reset); (2) Backend `allActive=true` scope bypass on `GET /api/projects` & `GET /api/tasks` + missing `AssignedToTeamId` check. |
| **Medium** | **4** | (1) `android:allowBackup` not explicitly set to `false` in `AndroidManifest.xml`; (2) Raw password stored in biometric credential vault instead of challenge-only; (3) Plaintext user/profile/AI chat cache in `SharedPreferences`; (4) `UserModel.isHR` grants HR flag to GM and fails unit test. |
| **Low** | **2** | (1) Raw FCM token printed via `debugPrint` in `notification_service.dart:634`; (2) Release build currently signed with `debug` keystore (documented for internal APK distribution only; must switch to `upload-keystore.jks` before Google Play). |

---

## 2. Detailed OWASP Mobile Top 10 Findings

### SEC-001 [High] — Cross-Account State Leakage on Logout (M3: Insecure Authentication / Session Management)
- **Location:** `lib/main.dart:131-141`, `lib/features/auth/logic/auth_cubit.dart:129-142`
- **Observation:** On `Unauthenticated` / `logout()`, `ProjectsCubit`, `TasksCubit`, `ChatCubit`, `TicketsCubit`, and `AiChatCubit` are reset, **but** `DailyReportsCubit`, `DashboardCubit`, `DocumentsCubit`, `NotificationsCubit`, `AttendanceCubit`, and `ProfileCubit` retain the previous user's in-memory state until refreshed.
- **Impact:** On shared company tablets/phones, switching from an Admin/PM account to a SiteEngineer account can briefly expose the previous user's dashboard KPIs, reports, documents, notifications, or attendance records.
- **Recommended Fix:** Add `.reset()` to all 6 remaining Cubits and invoke them inside the `AuthCubit` `Unauthenticated` listener in `main.dart`.

### SEC-002 [High] — Backend `allActive=true` Query Parameter Bypasses Resource Scoping (M3: Broken Object Level Authorization)
- **Location:** `MTICompanyBack/.../ProjectsController.cs:79`, `TasksController.cs:218`
- **Observation:** Any authenticated non-admin user passing `?allActive=true` bypasses `authorizedProjectIds` / `authorizedSiteIds` and receives all active projects/tasks company-wide.
- **Recommended Fix:** Documented in `BACKEND_REQUEST_TEAM_TASKS_AND_PROJECT_SCOPE.md` — restrict `allActive=true` to GeneralManager/Admin or apply it within `authorizedProjectIds`.

### SEC-003 [Medium] — Android Auto Backup Enabled by Default (M9: Insecure Data Storage)
- **Location:** `android/app/src/main/AndroidManifest.xml:12-17`
- **Observation:** `<application>` does not specify `android:allowBackup="false"`, which defaults to `true`. Android Auto Backup / `adb backup` can extract `SharedPreferences` XML files (`mti_user_data`, `mti_cached_user_profile`, `mti_ai_conversations_cache`).
- **Recommended Fix:** Add `android:allowBackup="false"` and `android:fullBackupContent="false"` to `<application>` in `AndroidManifest.xml`.

### SEC-004 [Medium] — Biometric Vault Stores Raw User Password (M1: Improper Credential Usage)
- **Location:** `lib/core/storage/storage_service.dart:405-445`
- **Observation:** Although stored inside `FlutterSecureStorage` (Android Keystore-backed `mti_secure_v2`), `saveBiometricCredentials` persists the user's plaintext password as a fallback alongside cryptographic `biometric_signature`.
- **Recommended Fix:** Prefer pure cryptographic challenge-response (`/api/Auth/biometric/challenge` + `/api/Auth/biometric/login`) and deprecate raw password caching once all devices support hardware-backed signing.

### SEC-005 [Medium] — Plaintext PII & AI Conversation Cache in `SharedPreferences` (M9: Insecure Data Storage)
- **Location:** `lib/core/storage/storage_service.dart:36-40, 104-118`
- **Observation:** Cached user JSON, profile details, and AI conversation history are stored unencrypted in `SharedPreferences`.
- **Recommended Fix:** Clear all `SharedPreferences` caches (`_keyUser`, `_keyCachedProfile`, `_keyAiConversations`) strictly on `logout()`, and combine with `android:allowBackup="false"`.

### SEC-006 [Low] — Raw FCM Device Token Logged to Logcat (M9 / Insecure Logging)
- **Location:** `lib/core/services/notification_service.dart:634`
- **Observation:** `debugPrint('[NotificationService] FCM Token Obtained: $token');` emits the full FCM token in logs (visible even in Release `adb logcat` as observed in device logs).
- **Recommended Fix:** Guard with `if (kDebugMode)` and redact to last 8 characters.

### SEC-007 [Low] — Release Build Signed with Debug Keystore (M8: Security Misconfiguration)
- **Location:** `android/app/build.gradle.kts:30-32`
- **Observation:** `signingConfig = signingConfigs.getByName("debug")` is used for `release`. Acceptable for internal testing only; **blocks Google Play submission** and weakens APK integrity verification.
- **Recommended Fix:** Generate a dedicated `upload-keystore.jks` + `key.properties` (excluded from git) before Play Store release.

---

## 3. Positive Security Controls Verified
- All API URLs use `https://` (zero cleartext `http://` endpoints).
- JWT Access & Refresh tokens are stored in `FlutterSecureStorage` (Android Keystore).
- Single-flight token refresh (`DioClient._refreshCompleter`) prevents refresh-token race revocation.
- Only `MainActivity` is exported in `AndroidManifest.xml`.
- Zero hardcoded API secrets or private keys in `lib/`.
