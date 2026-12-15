# API & Database Integration QA Report (`API_TEST_REPORT.md`)

**Date:** 2026-12-15  
**Scope:** Cross-Audit of all 157 Mobile API Constants (`MtiesMob`) against 46 ASP.NET Core Controllers (`MTICompanyBack`).  
**Safety Note:** In compliance with strict QA rules, zero destructive requests were executed against the production server (`https://mtiapi.runasp.net`). All findings below are code-verified against both client and server repositories and cross-checked with backend QA confirmation notes (2026-12-15).

---

## 1. Endpoint Contract & Authorization Audit Matrix

| Domain | Endpoints Audited | Contract Alignment | Auth / RBAC Status | Verified Issues / Gaps |
|---|---|---|---|---|
| **Auth & Biometrics** | `/api/Auth/login`, `refresh-token`, `logout`, `me`, `biometric/*`, `forgot-password-otp`, `verify-otp`, `reset-password-otp` | Aligned | Strong (JWT + single-flight refresh lock in `DioClient`) | `DioClient` retries fallback host only for idempotent requests (good). |
| **Projects & Sites** | `/api/Projects`, `/api/projects/managed-ids`, `/api/Sites` | Aligned | **Medium Gap** | `ProjectsController.cs:79` allows `?allActive=true` to bypass `authorizedProjectIds` for non-admin users. |
| **Tasks** | `/api/Tasks`, `/api/Tasks/{id}`, status update | **Fixed on Client (`Critical`)** / **Broken on Server (Teams)** | **High Gap** | `TasksController.cs:222` ignores `AssignedToTeamId` in `GET /api/tasks`; `POST /api/tasks` skips team notifications & project/site membership for team-assigned tasks (BUG-004). Also `TasksController.cs:218` has `allActive=true` bypass. |
| **Attendance & Sheets** | `/api/attendance/check-in`, `check-out`, `records`, `daily-log`, `team`, `sheets/monthly-cycle`, `close-and-submit`, `approve`, `reject`, `export` | Aligned (synced 2026-12-15) | **Verified Strong** (backend locked 2026-12-15) | Client now uses `GET /api/attendance/team?projectId=...` and exact `Attendance.Approve` / `Attendance.Review` + managed-project gate. |
| **Overtime** | `/api/overtime`, `stage-review`, `process`, `review` | Aligned | **Verified Strong** (backend locked + notifications 2026-12-15) | Full DB + FCM notifications for submit, stage transfer, approve, reject, process. |
| **Expenses & Invoices** | `/api/expenses`, `{id}/review`, `{id}/pay`, `/api/accounting/invoices`, `{id}/status` | Aligned | **Verified Strong** (backend locked 2026-12-15) | `GET /api/expenses/{id}` scoped; double-pay & pay-before-approve blocked (400); Invoices gated by `Invoices.Create` / `Invoices.Manage`. |
| **Daily Site Reports** | `/api/daily-site-reports`, `{id}`, `{id}/pdf`, `{id}/submit`, `{id}/review`, `{id}/attachments` | Aligned | **Verified Strong** (backend locked 2026-12-15) | Optional `status: "Draft"` honored on `POST`; `GET /{id}` & `/pdf` scoped via `CanAccessProjectAsync`. |
| **Documents** | `/api/documents`, `{id}/versions`, `{id}/review` | Aligned | Strong | Versioning & correction-request lifecycle aligned with client. |
| **Chat & SignalR** | `/api/chat/*`, `/hubs/project` | Aligned | Strong | Client fixed UTC-naive timestamp parsing (Egypt UTC+2) and empty ghost SignalR payload filtering. |
| **Notifications** | `/api/notifications`, `mark-read`, `DELETE /{id}` | Aligned | Strong | Client routes `OvertimeSubmitted`, `ExpenseSubmitted`, `ApprovalRequested`, `OvertimeRequest`, `ProjectExpense`, `AttendanceSheet`, `DailySiteReport`, `Document`. |

---

## 2. Race Conditions, Duplicate Requests & Idempotency Audit

| Area | Mechanism | Assessment |
|---|---|---|
| **401 Token Refresh Storm** | `DioClient._refreshCompleter` single-flight `Completer<String?>` | **PASS (Verified)** — concurrent 401s share one refresh request. |
| **Host Failover on Timeout** | `DioClient._isIdempotentRequest` restricts failover to `GET`, `HEAD`, or `Idempotency-Key` | **PASS (Verified)** — prevents duplicate POSTs on network timeout. |
| **Chat SignalR + HTTP Race** | Case-insensitive `id` + `clientMessageId` dedup in `ChatCubit` | **PASS (Verified)** — prevents duplicate bubbles. |
| **SignalR Double-Reconnect** | Android logs show `SignalR Connected Successfully to ProjectHub` firing **twice** on resume (`MainNavigationScreen` + `SignalRService`) | **Medium Risk (PERF-002)** — causes duplicate `reconnectionSync()` calls on app resume. |
| **Expense Double-Payment** | Backend rejects second `POST /api/expenses/{id}/pay` with HTTP 400 | **PASS (Verified)** — idempotency protected server-side. |

---

## 3. Database & Schema Consistency Observations
- **UTC Timestamp Consistency:** ASP.NET Core / EF Core returns UTC timestamps without trailing `'Z'` in several DTOs (Chat, Attendance). Both `DateHelper.parseSafeDateTime` and `AttendanceRecordModel.fromJson` now normalize naive ISO timestamps as UTC before `.toLocal()`.
- **Enum Serialization:** Backend uses numeric or string enums (`TaskPriority`: `Low=1, Medium=2, High=3, Critical=4`; `TaskItemStatus`: `0–6`). `TaskModel` now handles both string and numeric representations safely.
- **No Staging Environment Switch:** `ApiConstants.baseUrl` is hardcoded to production (`https://mtiapi.runasp.net`) instead of supporting `String.fromEnvironment('API_BASE_URL', defaultValue: ...)` for isolated QA testing.
