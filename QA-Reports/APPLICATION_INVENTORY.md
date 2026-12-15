# MTI Engineering Solutions Mobile App (`MtiesMob`) — Application Inventory

**Date:** 2026-12-15  
**Phase:** Phase 1 (Application Discovery) & Phase 2 (Static Analysis Baseline)  
**Repository:** `g:\MTI\MTICompany\MtiesMob` (Branch: `UI-UX_Redesign`)  
**Backend Repository:** `g:\MTI\MTICompany\MTICompanyBack` (ASP.NET Core Web API + EF Core + SignalR)

---

## 1. Technology Stack & Architecture

| Layer | Implementation |
|---|---|
| **Framework** | Flutter (Dart SDK `^3.7.2`), Material 3, Arabic RTL (`ar_EG`) |
| **App Version** | `1.0.1+16`, Android `applicationId: com.mti.holding`, `minSdk: 24`, `compileSdk: 36`, `Java 11` |
| **State Management** | `flutter_bloc` (`^9.1.1`) — 14 root `MultiBlocProvider` Cubits + local `StatefulWidget` state |
| **Networking** | `dio` (`^5.11.1`) singleton (`DioClient`) with JWT Bearer injection, single-flight 401 refresh lock (`Completer`), idempotent fallback host (`mti-api.kayan.solutions`) |
| **Real-Time** | `signalr_netcore` (`^1.4.4`) connected to `https://mtiapi.runasp.net/hubs/project` |
| **Push Notifications** | `firebase_core` (`^5.1.0`) + `firebase_messaging` (`^17.0.1`) + `flutter_local_notifications` (`^19.5.0`) + `app_badge_plus` |
| **Storage** | `flutter_secure_storage` (`^10.3.4`, Android namespace `mti_secure_v2`) for JWT tokens & biometric vault; `shared_preferences` (`^2.5.3`) for user JSON, profile cache, theme, AI drafts, offline queue |
| **Biometrics** | `local_auth` (`^2.3.0`) + `biometric_signature` (`^13.3.0`) + WhatsApp OTP password recovery |
| **Media & Files** | `cached_network_image`, `image_picker`, `file_picker`, `record`, `audioplayers`, `open_filex`, `path_provider`, `syncfusion_flutter_xlsio`, `flutter_markdown`, `url_launcher` |
| **Codebase Size** | **135 Dart files**, **85,247 LOC**, **25 feature modules**, **20 core files**, **40 screens**, **157 API constants**, **46 backend controllers** |

---

## 2. Core Infrastructure (`lib/core/`)

| Module | File(s) | Responsibility |
|---|---|---|
| **API & Assets** | `api_constants.dart`, `app_assets.dart` | 157 API endpoint paths (`https://mtiapi.runasp.net` primary, `https://mti-api.kayan.solutions` fallback); 3 bundled image assets |
| **Networking** | `dio_client.dart`, `signalr_service.dart` | Auth header injection, single-flight token refresh, idempotent host failover, SignalR hub lifecycle & reconnect |
| **Storage** | `storage_service.dart` | SecureStorage (`mti_access_token`, `mti_refresh_token`, biometric creds) + SharedPreferences (user cache, offline data, theme) |
| **Services** | `notification_service.dart`, `media_service.dart`, `sync_service.dart` | FCM + local notifications + deep-link tap routing + badge; file upload/download; delta sync |
| **Theme & UI Kit** | `app_colors.dart`, `app_theme.dart`, `theme_cubit.dart`, `mti_ui_kit.dart`, `corporate_glass_background.dart`, `fullscreen_image_viewer.dart`, `media_attachment_thumbnail.dart` | Light/Dark/System theme engine (`AppTheme` cached singletons), unified `MtiBackButton`, `MtiAppBarTitle`, `MtiPillTabBar`, `MtiCard`, `MtiStatusBadge`, in-app image zoom viewer |
| **Utilities & Help** | `date_helper.dart`, `app_help_bottom_sheet.dart`, `app_help_registry.dart`, `field_guide_screen.dart`, `help_models.dart` | UTC-safe Arabic date parsing (`parseSafeDateTime`), contextual in-app help sheets & field guide |

---

## 3. Feature Modules & Complete Screen Map (25 Modules, 40 Screens)

| # | Module | Screens | State / Data Layer | Navigation Entry |
|---|---|---|---|---|
| 1 | `auth` | `splash_screen.dart`, `login_screen.dart`, `forgot_password_otp_screen.dart`, `app_lock_screen.dart` (deprecated/unmounted) | `AuthCubit`, `AuthRepository`, `BiometricAuthService` | Root entry (`main.dart`) |
| 2 | `home` | `main_navigation_screen.dart` | Local tab index (0–19), `IndexedStack` / lazy `_visitedTabs` | Root shell after login |
| 3 | `dashboard` | `dashboard_screen.dart` | `DashboardCubit`, `DashboardRepository` | Tab 0 (Home) |
| 4 | `workspace` | `my_workspace_screen.dart` | Direct `DioClient` + `ProjectsCubit` + `TasksCubit` | Tab 1 / Dashboard Hero |
| 5 | `approvals` | `approvals_center_screen.dart` | 4-tab unified center (Reports, Docs, Overtime, Expenses) | Tab 2 (GM / PM / `Approvals.View`) |
| 6 | `projects` | `projects_screen.dart`, `project_details_screen.dart` | `ProjectsCubit`, `ProjectsRepository` | Tab 3 + pushed details |
| 7 | `sites` | `sites_operations_screen.dart` | `ProjectsCubit` + direct `DioClient` | Tab 4 |
| 8 | `daily_reports` | `daily_reports_screen.dart`, `create_report_screen.dart` | `DailyReportsCubit`, `DailyReportsRepository` | Tab 5 + pushed create |
| 9 | `tasks` | `tasks_screen.dart` (+ `create_task_dialog`, `update_task_dialog`) | `TasksCubit`, `TasksRepository` | Tab 6 |
| 10 | `technical_office` | `technical_office_screen.dart` | Direct `DioClient` (Drawings, BOQ, Offers) | Tab 7 |
| 11 | `documents` | `documents_screen.dart` | `DocumentsCubit`, `DocumentsRepository` | Tab 8 |
| 12 | `materials` | `materials_assets_screen.dart` | Direct `DioClient` (Inventory, Supply Requests, Assets) | Tab 9 |
| 13 | `accounting` | `accounting_screen.dart` (+ `add_expense_sheet`) | Direct `DioClient` (Invoices, Offers, Per-Project Expenses) | Tab 10 |
| 14 | `chat` | `conversations_screen.dart`, `chat_room_screen.dart` | `ChatCubit`, `ChatRepository`, SignalR | Tab 11 + pushed room |
| 15 | `notifications` | `notifications_screen.dart` | `NotificationsCubit`, `NotificationsRepository` | Tab 12 |
| 16 | `organization` | `organization_screen.dart` | Direct `DioClient` (Departments, Teams, RACI, Workload) | Tab 13 |
| 17 | `analytics` | `analytics_reports_screen.dart` | Direct `DioClient` (KPIs, 7 CSV/Excel exports, Activity) | Tab 14 |
| 18 | `administration` | `administration_screen.dart` | Direct `DioClient` (Users CRUD, Roles, Master Data) | Tab 15 (Admin/GM) |
| 19 | `tickets` | `tickets_screen.dart` (+ `ticket_details_bottom_sheet`) | `TicketsCubit`, `TicketsRepository` | Tab 16 |
| 20 | `attendance` | `attendance_screen.dart` | `AttendanceCubit`, `AttendanceExcelExporter` | Tab 17 |
| 21 | `ai_assistant` | `ai_assistant_screen.dart`, `ai_chat_screen.dart`, `ai_usage_screen.dart`, `knowledge_contribution_screen.dart` | `AiChatCubit`, `KnowledgeContributionCubit`, `AiAccessManager` | Tab 19 + pushed sub-screens |
| 22 | `profile` | `my_profile_screen.dart`, `people_directory_screen.dart`, `employee_profile_screen.dart` | `ProfileCubit`, `ProfileRepository` | Header avatar / pushed |
| 23 | `search` | `global_search_screen.dart` | `GlobalSearchService` | Header search icon |
| 24 | `sync` | `sync_center_screen.dart` | `OfflineSyncService` | Drawer / offline banner |
| 25 | `customer_portal` | `customer_dashboard_screen.dart`, `customer_projects_screen.dart`, `customer_documents_screen.dart`, `customer_tickets_screen.dart` | `CustomerPortalCubit`, `CustomerPortalShell` | Separate shell for Customer role |

---

## 4. User Roles & Authorization Model

Per backend `DomainEnums` / `RoleNames` (7 active roles; legacy `HR` role was removed in backend 2026-12-15):
1. **GeneralManager / Admin** — Full global access, user/team management, exclusive delete, all approvals.
2. **ProjectManager** — Scoped to managed projects (`GET /api/projects/managed-ids`), daily report review, site attendance sheet (`Attendance.Review` + managed project), team/task assignment.
3. **SiteEngineer** — Scoped to assigned projects/sites/tasks; self check-in/out, daily reports, documents, expenses, overtime requests.
4. **SoftwareEngineer** — Similar to SiteEngineer + AI/technical scope.
5. **TechnicalOffice** — Drawings, BOQ, technical offers, documents.
6. **Accounting** — Invoices (`Invoices.Create`, `Invoices.Manage`, `Accounting.ViewInvoices`), Expenses (`Expenses.Approve`), Overtime processing (`Overtime.Process`).
7. **Maintenance / Customer** — Tickets & maintenance ops; Customer users route to isolated `CustomerPortalShell`.

---

## 5. Existing Test Suites & Critical Coverage Gaps

### Executed Baseline (`flutter test --no-pub` on 2026-12-15)
- **Total test files:** 2 (`test/core_fixes_test.dart`, `test/widget_test.dart`)
- **Total test cases:** **6**
- **Actual Result:** **4 PASSED, 2 FAILED** (exit code `1`)

| Test File | Test Case | Status | Failure Evidence |
|---|---|---|---|
| `test/core_fixes_test.dart` | `SiteEngineer and FieldEngineer match Engineer via hasAnyRole` | **PASS** | — |
| `test/core_fixes_test.dart` | `isHR is separated from isGeneralManager` | **FAIL** | `Expected: false, Actual: true` (`user_model.dart:84` returns `isGeneralManager \|\| ...`) |
| `test/core_fixes_test.dart` | `emits TicketsError when initial fetch fails` | **PASS** | — |
| `test/core_fixes_test.dart` | `retains stale cache on refresh failure for same user` | **PASS** | — |
| `test/core_fixes_test.dart` | `does not leak cached tickets when userId changes` | **PASS** | — |
| `test/widget_test.dart` | `App basic smoke test` | **FAIL** | `A Timer is still pending even after the widget tree was disposed` (`Future.delayed(1150ms)` in `main.dart:64`) |

### Coverage Gaps
- **0%** automated unit test coverage for: `DateHelper`, `DioClient` (401 refresh lock & idempotent failover), `StorageService`, `TaskModel`, `AttendanceCubit`, `DailyReportsRepository`, `DocumentsRepository`, `ChatCubit` deduplication, `NotificationsScreen` routing.
- **0%** widget test coverage for: `LoginScreen`, `ForgotPasswordOtpScreen`, `MtiBackButton`, `MtiAppBarTitle`, `MtiPillTabBar`, `TasksScreen`, `CreateTaskDialog`, `AttendanceScreen`, `ApprovalsCenterScreen`.
- **0%** integration / E2E tests (`integration_test/` directory does not exist).

---

## 6. Phase 2 Static Analysis Baseline (`flutter analyze --no-pub` + Custom Audits)

| Metric | Measured Result | Severity / Assessment |
|---|---|---|
| **Compile Errors** | **0** | Clean build |
| **Analyzer Warnings** | **4** (`unused_field` in `administration_screen.dart:28`, `unused_element` in `daily_reports_screen.dart:1494`, 2 `unused_import` in `notifications_screen.dart:8` & `tickets_screen.dart:10`) | Low — cleanup candidates |
| **Analyzer Infos** | **126** (`116` `deprecated_member_use` mostly `DropdownButtonFormField.value`, `4` `unnecessary_this`, **`3` `use_build_context_synchronously`**, `1` `prefer_final_fields`, `1` `unnecessary_import`, `1` `unnecessary_string_interpolations`) | Medium (`use_build_context_synchronously` can crash on unmounted widget!) |
| **Empty `catch` blocks** | **130** (`catch (_) {}`) | High — silent failure swallowing across network/storage/UI layers |
| **Non-null assertions (`!.`)** | **231** | Medium — potential runtime null dereference crashes |
| **Potential Resource Leaks** | **2 high-risk files**: `daily_reports_screen.dart` (10 `TextEditingController`s, 0 `dispose()`), `project_details_screen.dart` (8 `TextEditingController`s, 0 `dispose()`) + uncancellable `Future.delayed` in `main.dart:64` | High — memory leaks on repeated modal usage & test failure |
| **Insecure Logging** | `notification_service.dart:634` logs raw FCM device token via `debugPrint` | Low/Medium — gate behind `kDebugMode` or redact |
| **Hardcoded Production URL** | `api_constants.dart:2` hardcodes `https://mtiapi.runasp.net` with no `--dart-define` staging/test environment switch | High (for QA isolation & safety) |
| **State Isolation on Logout** | `DailyReportsCubit`, `DashboardCubit`, `DocumentsCubit`, `NotificationsCubit`, `AttendanceCubit`, `ProfileCubit` lack `.reset()` on logout (only `Projects`, `Tasks`, `Chat`, `Tickets`, `AiChat` reset) | High — cross-account data leak risk when switching users on shared devices |
| **Unused Legacy Code** | `app_lock_screen.dart`, `app_lock_gate.dart`, `app_lock_manager.dart` still present in `lib/features/auth/` though unmounted | Low — dead code maintenance burden |
