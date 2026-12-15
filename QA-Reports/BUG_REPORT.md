# Master Bug Report (`BUG_REPORT.md`)

**Date:** 2026-12-15  
**Scope:** All verified defects discovered across Phases 1–9 (`flutter analyze`, `flutter test` — 34 executed tests: 32 PASS / 2 FAIL, security & performance static audits, and backend contract audit).  
**Status:** Ready for Phase 10 controlled remediation upon user approval.

---

## Summary by Severity

| Severity | Count | Scope |
|---|---|---|
| **Critical** | **0** | No P0 production crashes or secret leaks |
| **High** | **4** | 2 failing automated tests, cross-account cache leak on logout, backend team-task visibility |
| **Medium** | **6** | `use_build_context_synchronously`, `allowBackup`, controller leaks, SignalR double-reconnect, backend `allActive=true` bypass, 130 empty `catch` blocks |
| **Low** | **2** | Raw FCM token logged via `debugPrint`, 4 analyzer warnings (unused fields/imports) |

---

## High Severity Defects

### BUG-001 [High] — `UserModel.isHR` Returns `true` for GeneralManager (Failing Unit Test)
- **Exact Location:** `lib/features/auth/data/user_model.dart:83-84` & `test/core_fixes_test.dart:73`
- **Reproduction Steps:** Run `flutter test test/core_fixes_test.dart`.
- **Expected Behavior:** `gmUser.isHR` is `false` (strict role separation; backend also removed the HR role).
- **Actual Behavior:** `gmUser.isHR` returns `true` (`Expected: false, Actual: <true>`).
- **Root Cause:** `bool get isHR => isGeneralManager || roles.any((r) => _canonicalRole(r) == 'hr');` couples `isGeneralManager` into `isHR`.
- **Recommended Fix:** Change to `bool get isHR => roles.any((r) => _canonicalRole(r) == 'hr');` and verify no screen breaks (Attendance already migrated to `Attendance.Approve` + `isGeneralManager`).

### BUG-002 [High] — Uncancellable Startup Timer in `MtiEngineeringApp` (Failing Widget Smoke Test)
- **Exact Location:** `lib/main.dart:64` & `test/widget_test.dart:6`
- **Reproduction Steps:** Run `flutter test test/widget_test.dart`.
- **Expected Behavior:** App widget mounts and disposes cleanly with zero pending timers.
- **Actual Behavior:** Fails with `A Timer is still pending even after the widget tree was disposed` (`Timer duration: 1150ms`).
- **Root Cause:** `Future.delayed(const Duration(milliseconds: 1150), ...)` creates an anonymous timer that cannot be cancelled in `dispose()`.
- **Recommended Fix:** Replace with `Timer? _splashTimer = Timer(const Duration(milliseconds: 1150), ...)` and call `_splashTimer?.cancel();` in `dispose()`.

### BUG-003 [High] — Cross-Account In-Memory Cache Leakage on Logout (6 Cubits Not Reset)
- **Exact Location:** `lib/main.dart:131-141` & `lib/features/auth/logic/auth_cubit.dart:129-142`
- **Reproduction Steps:** Login as GeneralManager → open Dashboard, Daily Reports, Documents, Notifications, Attendance, Profile → Logout → Login as SiteEngineer on the same device.
- **Expected Behavior:** All user-scoped Cubits reset to initial empty state upon `Unauthenticated`.
- **Actual Behavior:** Only `ProjectsCubit`, `TasksCubit`, `ChatCubit`, `TicketsCubit`, and `AiChatCubit` reset. `DailyReportsCubit`, `DashboardCubit`, `DocumentsCubit`, `NotificationsCubit`, `AttendanceCubit`, and `ProfileCubit` retain previous user's data until refreshed.
- **Root Cause:** Missing `.reset()` methods on those 6 Cubits and missing calls in `main.dart`'s `Unauthenticated` listener.
- **Recommended Fix:** Add `void reset()` to all 6 Cubits and invoke them in `main.dart` when `state is Unauthenticated`.

### BUG-004 [High / Backend] — Team-Assigned Tasks (`AssignedToTeamId`) Invisible to Team Members
- **Exact Location:** `MTICompanyBack/src/MTI.ProjectManagement.Api/Controllers/TasksController.cs:78,176,222`
- **Reproduction Steps:** Create task via `POST /api/tasks` with `assignedToTeamId = <juniors>` and `assignedToUserId = null` → Login as a member of `juniors` → Open Tasks.
- **Expected Behavior:** All active members of `juniors` see the task in `GET /api/tasks` and receive assignment notifications.
- **Actual Behavior:** Task does not appear for team members and zero notifications are sent.
- **Root Cause:** `GET /api/tasks` omits `userTeamIds.Contains(t.AssignedToTeamId.Value)`, and `POST /api/tasks` only processes `dto.AssignedToUserId`.
- **Recommended Fix:** Documented in `BACKEND_REQUEST_TEAM_TASKS_AND_PROJECT_SCOPE.md` for backend team.

---

## Medium Severity Defects

### BUG-005 [Medium] — `use_build_context_synchronously` Async Crashes (3 Locations)
- **Exact Location:** `lib/features/projects/presentation/project_details_screen.dart:416,420`, `lib/features/projects/presentation/projects_screen.dart:1639`
- **Reproduction Steps:** Trigger async project action and pop the screen before response completes.
- **Expected Behavior:** Guarded with `if (!context.mounted) return;` or captured `ScaffoldMessenger.of(context)` before `await`.
- **Actual Behavior:** Uses `BuildContext` across async gap (flagged by `flutter analyze`).
- **Root Cause:** Missing `mounted` guard after `await`.
- **Recommended Fix:** Guard all 3 locations with `if (!mounted) return;`.

### BUG-006 [Medium] — `android:allowBackup` Defaults to `true` in `AndroidManifest.xml`
- **Exact Location:** `android/app/src/main/AndroidManifest.xml:12-17`
- **Expected Behavior:** `android:allowBackup="false"` so `SharedPreferences` user/profile/AI caches cannot be extracted via Android backup.
- **Actual Behavior:** Attribute omitted (defaults to `true`).
- **Recommended Fix:** Set `android:allowBackup="false"` on `<application>`.

### BUG-007 [Medium] — Un-disposed `TextEditingController`s in Modal Dialogs
- **Exact Location:** `lib/features/daily_reports/presentation/daily_reports_screen.dart` (10 controllers), `lib/features/projects/presentation/project_details_screen.dart` (8 controllers)
- **Expected Behavior:** Dialog-scoped controllers are disposed after dialog closes.
- **Actual Behavior:** Controllers remain allocated in memory until GC.
- **Recommended Fix:** Dispose controllers in `.whenComplete(() => ctrl.dispose())` or dedicated stateful dialog widgets.

### BUG-008 [Medium] — Duplicate SignalR Connection & Reconnection Sync on App Resume
- **Exact Location:** `lib/core/network/signalr_service.dart` & `lib/features/home/presentation/main_navigation_screen.dart`
- **Reproduction Steps:** Background app and resume; inspect `logcat`.
- **Expected Behavior:** Single SignalR connection & single `reconnectionSync()`.
- **Actual Behavior:** Device logs show `SignalR Connected Successfully to ProjectHub` and `[OfflineSyncService] SignalR reconnected -> triggering reconnectionSync()` firing **twice** back-to-back.
- **Recommended Fix:** Deduplicate `SignalRService.ensureConnected()` with an in-flight connection guard.

### BUG-009 [Medium / Backend] — `?allActive=true` Scope Bypass on `GET /api/projects` & `GET /api/tasks`
- **Exact Location:** `MTICompanyBack/.../ProjectsController.cs:79`, `TasksController.cs:218`
- **Recommended Fix:** Restrict `allActive=true` to Admin/GeneralManager (documented in `BACKEND_REQUEST_TEAM_TASKS_AND_PROJECT_SCOPE.md`).

### BUG-010 [Medium] — 130 Empty `catch (_) {}` Blocks Across `lib/`
- **Exact Location:** Distributed across `lib/features/` and `lib/core/`
- **Expected Behavior:** Errors are logged (`debugPrint`) or surfaced to recovery paths.
- **Actual Behavior:** Silent failure swallowing makes field troubleshooting harder.
- **Recommended Fix:** Incrementally log caught exceptions in critical data/storage/network layers.

---

## Low Severity Defects

### BUG-011 [Low] — Raw FCM Token Logged in Release Logcat
- **Exact Location:** `lib/core/services/notification_service.dart:634`
- **Expected Behavior:** Redacted or gated behind `if (kDebugMode)`.
- **Actual Behavior:** Full FCM token printed via `debugPrint` in release builds.
- **Recommended Fix:** Gate with `if (kDebugMode)` and mask middle characters.

### BUG-012 [Low] — 4 Analyzer Warnings (Unused Fields/Elements/Imports)
- **Exact Location:** `administration_screen.dart:28` (`_availablePermissions`), `daily_reports_screen.dart:1494` (`_showAttachmentsSheet`), `notifications_screen.dart:8`, `tickets_screen.dart:10`
- **Recommended Fix:** Remove unused declarations & imports to achieve `0 errors, 0 warnings`.
