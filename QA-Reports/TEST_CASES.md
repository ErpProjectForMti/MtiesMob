# MTI Engineering Solutions — Functional & Edge-Case Test Cases (`TEST_CASES.md`)

**Date:** 2026-12-15  
**Coverage:** Positive, Negative, Boundary, and Edge-Case Scenarios across all core modules.  
**Execution Status Legend:** `AUTO_PASS` (automated test executed & passed), `AUTO_FAIL` (automated test executed & failed), `MANUAL_VERIFIED` (verified via code/device), `PENDING_MANUAL` (requires live staging device run).

---

## 1. Authentication, Session & Password Recovery

| ID | Scenario | Type | Expected Result | Mode |
|---|---|---|---|---|
| **TC-AUTH-01** | Valid email & password login (each of 7 roles) | Positive | 200 OK, JWT saved in `FlutterSecureStorage`, routes to `MainNavigationScreen` (or `CustomerPortalShell` for Customer) | Manual / Staging |
| **TC-AUTH-02** | Empty email / empty password submit on `LoginScreen` | Negative | Inline Arabic validation error, zero API calls fired | **Automated (Widget)** |
| **TC-AUTH-03** | Malformed email (`not-an-email`) or short password | Negative | Validation error or explicit 401 Arabic message | **Automated (Widget)** |
| **TC-AUTH-04** | Password visibility toggle button | Positive | Switches `obscureText` between `true` and `false` | **Automated (Widget)** |
| **TC-AUTH-05** | Logout from Admin → Login as SiteEngineer | Security / Edge | All user-scoped Cubits reset; Engineer sees zero Admin cached projects/tasks/reports/notifications | **Verified Defect (BUG-003)** |
| **TC-AUTH-06** | Concurrent 401 responses on 5 parallel API calls | Race Condition | `DioClient._refreshCompleter` runs exactly ONE refresh request and replays all 5 requests | Code-Verified / Unit |
| **TC-AUTH-07** | Expired refresh token on 401 | Negative | Clears session (keeps biometric flag), triggers `onSessionExpired`, redirects to `LoginScreen` | Manual / Staging |
| **TC-AUTH-08** | Biometric login from `LoginScreen` (cancelled prompt) | Edge | Stays on `LoginScreen` silently without error snackbar; no separate `AppLockScreen` popup | Manual / Device |
| **TC-AUTH-09** | WhatsApp OTP Password Recovery (`forgot-password-otp` → `verify-otp` → `reset-password-otp`) | Positive / Negative | Valid OTP resets password; expired/wrong OTP displays clear Arabic error | Manual / Staging |

---

## 2. Role Normalization & RBAC (`UserModel`)

| ID | Scenario | Type | Expected Result | Mode |
|---|---|---|---|---|
| **TC-ROLE-01** | `SiteEngineer` & `FieldEngineer` match `Engineer` via `hasAnyRole` | Positive | Returns `true` | **Automated (Unit)** |
| **TC-ROLE-02** | `GeneralManager` has `isAdmin == true` & `canDelete == true` | Positive | Returns `true` | **Automated (Unit)** |
| **TC-ROLE-03** | `GeneralManager` separated from legacy `isHR` | Boundary | Expected `false` per existing test `core_fixes_test.dart:73` | **Automated (FAIL — BUG-001)** |
| **TC-ROLE-04** | `hasPermission` case-insensitive check (`attendance.approve` vs `Attendance.Approve`) | Boundary | Returns `true` | **Automated (Unit)** |
| **TC-ROLE-05** | `Customer` role sets `isCustomer == true` | Positive | Routes to `CustomerPortalShell` | **Automated (Unit)** |
| **TC-ROLE-06** | Relative vs absolute `profilePictureUrl` in `avatarUrl` | Boundary | Prefixes `ApiConstants.baseUrl` only for relative paths | **Automated (Unit)** |

---

## 3. Projects, Sites & Tasks (CRUD, Priority, Team Assignment)

| ID | Scenario | Type | Expected Result | Mode |
|---|---|---|---|---|
| **TC-PROJ-01** | Engineer views `ProjectsScreen` | Security | Sees only assigned projects/sites/teams; never unauthorized projects | Manual / Staging |
| **TC-PROJ-02** | Project without custom `coverImageUrl` | Edge | Displays fallback `AppAssets.buildingExterior` on card & details | Manual / Device |
| **TC-TASK-01** | Parse all 7 `TaskItemStatus` values (string & numeric `0–6`) | Positive / Boundary | Maps accurately to Arabic `displayStatus`, `isPending`, `isInProgress`, `isCompleted` | **Automated (Unit)** |
| **TC-TASK-02** | Parse all 4 `TaskPriority` values (`Low/1`, `Medium/2`, `High/3`, `Critical/4`) | Positive / Boundary | Maps `Critical`/`4` → `'عاجل طارئ'`, `High`/`3` → `'مرتفع'`, `Low`/`1` → `'منخفض'`, `Medium`/`2` → `'متوسط'` | **Automated (Unit)** |
| **TC-TASK-03** | Create task with `Critical` priority via `CreateTaskDialog` | Positive | Sends `'Critical'` (not `'Urgent'`) to `POST /api/Tasks` | **Automated (Widget)** |
| **TC-TASK-04** | Assign task to Team (`assignedToTeamId`) without `assignedToUserId` | Functional | Team members should see task in `GET /api/Tasks` & receive notification | **Verified Backend Defect (BUG-004)** |
| **TC-TASK-05** | Search & Status filter on `TasksScreen` | Positive | Filters list by title/project/site and status without crash | Manual / Staging |

---

## 4. Attendance, Site Sheet, Overtime & Excel Export

| ID | Scenario | Type | Expected Result | Mode |
|---|---|---|---|---|
| **TC-ATT-01** | Parse UTC-naive `checkIn` / `checkOut` timestamps | Positive | Converts accurately to local time (Egypt UTC+2) | **Automated (Unit)** |
| **TC-ATT-02** | Regular vs Overtime calculation (`workingHours = 10`, `overtimeHours = 2`) | Boundary | `regularHours == 8.0`, `overtimeHours == 2.0` | **Automated (Unit)** |
| **TC-ATT-03** | Absent / Leave / Zero-hour record (`workingHours = 0`) | Boundary | `regularHours == 0.0`, `overtimeHours == 0.0` (never defaults to 8h) | **Automated (Unit)** |
| **TC-ATT-04** | Negative or inverted overtime (`overtimeHours > workingHours`) | Negative | Handled safely without negative `regularHours` | **Automated (Unit)** |
| **TC-ATT-05** | Site Sheet tab visibility (`_computeCanManageSiteSheet`) | RBAC | Visible only to Admin/GM, `Attendance.Approve`, or (`Attendance.Review` + managed project) | Code-Verified / Manual |
| **TC-ATT-06** | Site Sheet worker picker uses `GET /api/attendance/team?projectId=...` | Functional | Shows only project/site members, preventing 403 | Code-Verified / Manual |
| **TC-ATT-07** | Close & Submit monthly sheet without explicit approver | Edge | Backend notifies all GMs & `Attendance.Approve` holders | Code-Verified / Manual |

---

## 5. Daily Site Reports, Documents & Unified Approvals Center

| ID | Scenario | Type | Expected Result | Mode |
|---|---|---|---|---|
| **TC-REP-01** | Save Daily Report as Draft (`حفظ كمسودة`) | Positive | Sends `status: "Draft"`, saves without notifying approvers | Code-Verified / Manual |
| **TC-REP-02** | Submit Daily Report (`إرسال للاعتماد`) | Positive | Sends `status: "Submitted"`, notifies PM/GM | Code-Verified / Manual |
| **TC-REP-03** | Request Correction (`Reviewed`) → Engineer edits & resubmits | Lifecycle | `canEdit == true` only on `Draft` & `Reviewed`; blocked on `Submitted`/`Approved` | Code-Verified / Manual |
| **TC-DOC-01** | Upload Document with `'أخرى'` custom type | Edge | Opens custom text input and submits user-entered type | Code-Verified / Manual |
| **TC-DOC-02** | Upload revised document version (`POST /api/documents/{id}/versions`) | Positive | Increments version and clears correction state | Code-Verified / Manual |
| **TC-APP-01** | 4-Tab Approvals Center (Reports, Docs, Overtime, Expenses) | Functional | Displays pending items, allows Approve/Reject/Request-Edit/Pay with receipt preview | Code-Verified / Manual |

---

## 6. Accounting, Expenses, Chat, Notifications & Offline Sync

| ID | Scenario | Type | Expected Result | Mode |
|---|---|---|---|---|
| **TC-ACC-01** | Per-project Expense filter & total calculation (tax-inclusive `total`) | Positive | Filters accurately and displays `total` including tax | Code-Verified / Manual |
| **TC-ACC-02** | Update Invoice Status button visibility | RBAC | Visible only to Admin/GM or `Invoices.Manage` | Code-Verified / Manual |
| **TC-CHAT-01** | UTC-naive incoming message timestamp | Positive | `DateHelper.parseSafeDateTime` converts UTC → local (fixes 2h Egypt offset) | **Automated (Unit)** |
| **TC-CHAT-02** | Ghost/empty SignalR payload (missing `id` or empty content/attachments) | Edge / Negative | Ignored by `ChatCubit`; no duplicate empty bubble | Code-Verified / Manual |
| **TC-CHAT-03** | Tap image in chat → `FullScreenImageViewer` (Light & Dark) | UI/UX | Opens in-app zoom viewer with white back button visible on black AppBar | Manual / Device |
| **TC-NOTIF-01** | Tap notification for `OvertimeSubmitted` / `ExpenseSubmitted` / `ApprovalRequested` | Deep Link | Routes to Approvals Center (Tab 2) | Code-Verified / Manual |
| **TC-NOTIF-02** | Swipe-to-delete single notification & Clear All | Positive | Deletes cleanly and updates unread badge | Manual / Device |

---

## 7. UI/UX, Navigation, Accessibility & Responsive Layout

| ID | Scenario | Type | Expected Result | Mode |
|---|---|---|---|---|
| **TC-UI-01** | `MtiAppBarTitle` with long Arabic title on `320dp`, `360dp`, `412dp`, `768dp` | Responsive | Zero `RenderFlex` overflow, zero ellipsis (`...`), full text readable | **Automated (Widget)** |
| **TC-UI-02** | `MtiBackButton` when `canPop() == true` vs `canPop() == false` | Navigation | Pops route when pushed; calls `MainNavigationScreen.onSwitchTab(0)` when root tab | **Automated (Widget)** |
| **TC-UI-03** | `MtiPillTabBar` with 2 tabs vs 4 long Arabic tabs on `320dp` | Responsive | Zero overflow; switches smoothly to horizontal scrollable pills | **Automated (Widget)** |
| **TC-UI-04** | `MtiSplashScreen` render & dispose lifecycle | Lifecycle | Renders cleanly in Dark Navy MTI identity with zero pending timers on dispose | **Automated (Widget)** |
| **TC-UI-05** | `MtiCard`, `MtiStatusBadge`, `MtiEmptyState`, `MtiErrorState` in Light & Dark Mode | Theme / States | All 5 UI states render cleanly with high contrast in both Light & Dark | **Automated (Widget)** |
