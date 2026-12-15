# MTI Engineering Solutions Mobile App — Master QA & Testing Plan

**Date:** 2026-12-15  
**Scope:** End-to-End QA Assessment (Phases 1–10) for `MtiesMob` + Backend API Integration (`MTICompanyBack`)  
**Methodology:** Risk-Based Testing Pyramid (70% Unit, 20% Widget/Integration, 10% E2E), OWASP Mobile Top 10, SRE Reliability & Performance Profiling.

---

## 1. Test Environment & Safety Policy (Strict Rules)

1. **Zero Production Mutations:** Never insert, modify, or delete synthetic test data on `https://mtiapi.runasp.net` production database or real user accounts.
2. **Isolated Test Execution:**
   - **Unit & Widget Tests (Phases 3, 6, 9):** Run 100% locally via `flutter test` with deterministic fakes/mocks (`FakeRepositories`, `MockDioAdapter`) — zero network dependency.
   - **API & Database Tests (Phases 4, 5, 7):** Run ONLY against a dedicated local/staging backend instance (`localhost` / QA DB with `test.*` accounts) or read-only inspection if staging is unavailable; never execute destructive writes against production.
3. **Honest Evidence Policy:** Every test case is marked `PASS`, `FAIL`, `BLOCKED`, or `MANUAL_REQUIRED` based strictly on actual execution output.

---

## 2. Phased Execution Strategy (Phases 3–10)

### Phase 3: Functional Testing (`TEST_CASES.md`)
Design and verify positive, negative, boundary, and edge-case test scenarios across all critical modules:
- **Auth & Session:** Login (valid/invalid/locked/inactive), Biometric login, Logout cache isolation, 401 single-flight refresh, WhatsApp OTP recovery.
- **Core Field Operations:** Projects & Sites scoping by role, Tasks CRUD & Priority enum (`Low=1..Critical=4`) & Team assignment, Daily Site Reports (Draft vs Submitted vs Reviewed vs Approved + PDF + Attachments), Documents (Upload, Versioning, Approve/Reject).
- **Attendance & Payroll:** Self Check-In/Out, 8h + Overtime calculation, Site Sheet (`GET /api/attendance/team`), Monthly Cycle (`close-and-submit`, `approve`, `reject`), Excel/CSV export.
- **Finance & Approvals:** Per-project Expenses (Submit, Review, Pay, Receipt preview), Invoices (`Invoices.Create`/`Invoices.Manage`), 4-Tab Unified Approvals Center.
- **Comms & UX:** Real-time Chat (SignalR dedup, UTC+2 timestamps, media/image viewer), Notifications deep-link routing & swipe-delete, Offline Sync queue, Search, Empty/Loading/Error states, Back button navigation.

### Phase 4: Realistic Synthetic Test Data (`TEST_DATA_CATALOG.md`)
- Create reproducible, isolated JSON/Dart fixtures (`test/fixtures/`) covering all entities: Users (all 7 roles), Projects, Sites, Tasks (all 4 priorities & 7 statuses), Daily Reports (all lifecycle states), Attendance Logs & Monthly Sheets, Overtime, Expenses, Documents, Chat Messages, Notifications.
- Include normal, boundary (0h, 24h, 500-char notes, max Arabic strings), invalid (null IDs, negative hours, bad dates), and duplicate payloads.

### Phase 5: API & Database Testing (`API_TEST_REPORT.md`)
- Audit all 157 mobile API calls against the 46 backend controllers in `MTICompanyBack`:
  - Schema & DTO contract verification (request fields, response shapes, enum serialization).
  - Status code & error handling verification (`200/201/204/400/401/403/404/500`).
  - Authorization matrix verification across all 7 roles (IDOR, cross-project access, `allActive=true` bypass, team task visibility).
  - Race conditions & duplicate request checks (idempotency keys on attendance/reports, concurrent 401 refresh).

### Phase 6: UI/UX & Responsive Testing (in `BUG_REPORT.md` & Widget Tests)
- Test key screens across multiple viewport widths: **320dp (small)**, **360dp (standard Android)**, **412dp (large)**, and **768dp (tablet)** in both **Light & Dark Mode** and **RTL**.
- Verify zero `RenderFlex` overflows, zero truncated AppBar titles (`MtiAppBarTitle`), keyboard resize behavior, and semantic accessibility.

### Phase 7: Security Testing (`SECURITY_REPORT.md`)
- Audit against **OWASP Mobile Top 10 (2024)**:
  - M1: Improper Credential Usage (biometric password storage in `StorageService`, token lifecycle).
  - M2/M3: Auth & Authorization (role checks, `isHR` legacy bug, logout cache clearing across all 14 Cubits).
  - M4: Input Validation (client & server boundaries, file upload validation).
  - M5: Insecure Communication (HTTPS enforcement, fallback URL, certificate handling).
  - M9: Insecure Data Storage (PII/cached data in plaintext `SharedPreferences`, FCM token logging in `debugPrint`).

### Phase 8: Performance Testing (`PERFORMANCE_REPORT.md`)
- Analyze cold startup path (`main.dart` + `MtiSplashScreen`), frame-skip causes from actual Android logs, memory/controller leaks (`daily_reports_screen.dart`, `project_details_screen.dart`), network fan-out on `MainNavigationScreen` startup (7 parallel API calls + SignalR), and APK footprint (`26.0 MB` arm64-v8a).

### Phase 9: Automated Testing Suite
Build and execute a real, maintainable automated test suite under `test/`:
1. **Unit Tests:**
   - `DateHelper` (UTC-naive ISO parsing, Egypt UTC+2 conversion, malformed inputs).
   - `UserModel` (all 7 roles, permissions, avatar URL resolution).
   - `TaskModel` (all 7 statuses & 4 priorities including numeric `1–4` and `Critical`).
   - `Notifications` routing logic (all entity types & types).
   - `Attendance` hours/overtime & Excel export data formatting.
   - `ChatCubit` deduplication & ghost-message filtering.
2. **Widget Tests:**
   - `MtiBackButton`, `MtiAppBarTitle` (zero overflow on 320dp & 360dp), `MtiPillTabBar`, `MtiStatusBadge` (Light & Dark).
   - `LoginScreen` (validation, empty fields, password toggle, Arabic RTL).
   - `MtiSplashScreen` (renders cleanly without pending timers).
   - `TasksScreen` / `CreateTaskDialog` (priority dropdown uses `Critical`, not `Urgent`).

### Phase 10: Bug Documentation, Controlled Fixes & Regression (`BUG_REPORT.md`, `REGRESSION_REPORT.md`, `FINAL_QA_REPORT.md`)
- Classify every confirmed defect (`Critical`, `High`, `Medium`, `Low`) with exact file/line, reproduction steps, expected vs actual behavior, root cause, and recommended fix.
- **Wait for user approval** before applying fixes in controlled batches, then re-run `flutter analyze` + full `flutter test` and record before/after regression evidence.

---

## 3. Immediate Findings Requiring Action (Discovered in Phases 1–2)

| ID | Severity | Finding | Location |
|---|---|---|---|
| **BUG-001** | **High** | Existing unit test fails: `UserModel.isHR` returns `true` for GeneralManager (and backend removed HR role) | `lib/features/auth/data/user_model.dart:83-84`, `test/core_fixes_test.dart:73` |
| **BUG-002** | **High** | Existing widget smoke test fails: uncancellable `Future.delayed(1150ms)` leaves pending timer after dispose | `lib/main.dart:64`, `test/widget_test.dart:6` |
| **BUG-003** | **High** | Cross-account data leak on Logout: 6 user-scoped Cubits (`DailyReports`, `Dashboard`, `Documents`, `Notifications`, `Attendance`, `Profile`) are not reset on `Unauthenticated` | `lib/main.dart:131-141` |
| **BUG-004** | **High** | Backend `TasksController` ignores `AssignedToTeamId` in `GET /api/tasks` and `POST /api/tasks` notifications | `MTICompanyBack/.../TasksController.cs:78,176,222` |
| **BUG-005** | **Medium** | `TextEditingController` memory leaks in modal dialogs (10 controllers in `daily_reports_screen.dart`, 8 in `project_details_screen.dart` without `.dispose()`) | `daily_reports_screen.dart`, `project_details_screen.dart` |
| **BUG-006** | **Medium** | 3 `use_build_context_synchronously` analyzer infos (potential crash if user navigates away during async call) | Flagged by `flutter analyze` |
| **BUG-007** | **Medium** | 130 empty `catch (_) {}` blocks silently swallowing network/storage errors | Across `lib/` |
| **BUG-008** | **Low** | Raw FCM token logged via `debugPrint` + 4 analyzer warnings (unused fields/imports) | `notification_service.dart:634`, 4 screens |
