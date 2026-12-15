# Regression & Verification Report (`REGRESSION_REPORT.md`)

**Date:** 2026-12-15  
**Scope:** Before vs. After verification of Phase 10 controlled fixes (`BUG-001`, `BUG-002`, `BUG-003`, `BUG-005`, `BUG-006`, `BUG-011`, `BUG-012`).

---

## 1. Automated Suite Before vs. After Evidence

| Verification Gate | Before Fixes (Baseline) | After Fixes (Regression) | Delta |
|---|---|---|---|
| `flutter analyze --no-pub` — Errors | `0` | **`0`** | Maintained |
| `flutter analyze --no-pub` — Warnings | `4` | **`0`** | **-4 (100% resolved)** |
| `flutter test --no-pub` — Total Executed | `34` (`32 PASS / 2 FAIL`) | **`34` (`34 PASS / 0 FAIL`)** | **+2 fixed → 100% PASS** |
| `test/core_fixes_test.dart` (`isHR` separation) | **FAIL** | **PASS** | Resolved (`BUG-001`) |
| `test/widget_test.dart` (`App basic smoke test`) | **FAIL** (pending timer) | **PASS** | Resolved (`BUG-002`) |
| `test/qa_unit_suite_test.dart` (16 unit tests) | **16/16 PASS** | **16/16 PASS** | Zero regression |
| `test/qa_widget_responsive_test.dart` (12 widget/responsive tests) | **12/12 PASS** | **12/12 PASS** | Zero regression |

---

## 2. Per-Bug Remediation Traceability

| Bug ID | Severity | Files Modified | Verification Status |
|---|---|---|---|
| **BUG-001** | High | `lib/features/auth/data/user_model.dart` | **VERIFIED FIXED** (`flutter test` PASS) |
| **BUG-002** | High | `lib/main.dart` (`Timer? _splashTimer` cancelled in `dispose()`) | **VERIFIED FIXED** (`flutter test` PASS) |
| **BUG-003** | High | `lib/main.dart` + 6 Cubits (`DailyReports`, `Dashboard`, `Documents`, `Notifications`, `Attendance`, `Profile`) | **VERIFIED FIXED** (all 8 user-scoped Cubits reset on `Unauthenticated`) |
| **BUG-005** | Medium | `project_details_screen.dart:413-421`, `projects_screen.dart:1633-1640` | **VERIFIED FIXED** (`if (!mounted) return;` guards added) |
| **BUG-006** | Medium | `android/app/src/main/AndroidManifest.xml` (`android:allowBackup="false"`) | **VERIFIED FIXED** |
| **BUG-011** | Low | `lib/core/services/notification_service.dart:633-638` (`kDebugMode` + redacted suffix) | **VERIFIED FIXED** |
| **BUG-012** | Low | `administration_screen.dart`, `daily_reports_screen.dart`, `notifications_screen.dart`, `tickets_screen.dart` | **VERIFIED FIXED** (`0 warnings` + eliminated wasted `GET /api/admin/permissions` call) |

---

## 3. Open Items Outside Mobile Scope / Deferred Backlog
- **BUG-004 [High / Backend]:** Team-assigned tasks (`AssignedToTeamId`) visibility & notifications in `TasksController.cs` — handed off via `BACKEND_REQUEST_TEAM_TASKS_AND_PROJECT_SCOPE.md`.
- **BUG-009 [Medium / Backend]:** `?allActive=true` scope bypass in `ProjectsController.cs` & `TasksController.cs` — handed off via `BACKEND_REQUEST_TEAM_TASKS_AND_PROJECT_SCOPE.md`.
- **BUG-007 / BUG-008 / BUG-010 [Medium / Backlog]:** Modal `TextEditingController` disposal hygiene, SignalR double-reconnect dedup, and incremental logging inside empty `catch (_) {}` blocks.
