# Synthetic Test Data Catalog (`TEST_DATA_CATALOG.md`)

**Date:** 2026-12-15  
**Fixture Source:** [test/fixtures/qa_test_fixtures.dart](file:///g:/MTI/MTICompany/MtiesMob/test/fixtures/qa_test_fixtures.dart)  
**Isolation Policy:** 100% synthetic in-memory fixtures for automated tests + `[QA-SYNTH]` prefix convention for any staging DB run. **Zero production records or real user accounts are referenced or modified.**

---

## 1. Synthetic User Personas (All 7 Active Roles + Boundary Cases)

| Fixture Key | Synthetic ID | Role(s) | Permissions | Purpose |
|---|---|---|---|---|
| `generalManager` | `qa-user-gm-001` | `['GeneralManager']` | `[]` (implicit full) | Full admin & exclusive delete checks |
| `projectManager` | `qa-user-pm-002` | `['ProjectManager']` | `['Attendance.Review', 'Approvals.View', 'Projects.Manage']` | Managed-project scoping & site sheet |
| `siteEngineer` | `qa-user-eng-003` | `['SiteEngineer']` | `['Reports.Create', 'Documents.Upload']` | Strict project/site/task scoping |
| `softwareEngineer` | `qa-user-swe-004` | `['SoftwareEngineer']` | `['AI.Access']` | Engineer role normalization |
| `technicalOffice` | `qa-user-to-005` | `['TechnicalOffice']` | `['Drawings.Manage', 'BOQ.Manage']` | Technical office module checks |
| `accountant` | `qa-user-acc-006` | `['Accounting']` | `['Accounting.ViewInvoices', 'Invoices.Create', 'Invoices.Manage', 'Expenses.Approve', 'Overtime.Process']` | Invoice & expense approval checks |
| `customer` | `qa-user-cust-007` | `['Customer']` | `[]`, `isCustomerUser: true` | Isolated `CustomerPortalShell` check |
| `inactiveUser` | `qa-user-dead-008` | `['SiteEngineer']` | `isActive: false` | Negative login / disabled account |

---

## 2. Entity Fixtures (Normal, Boundary, Invalid & Duplicate)

| Entity | Normal Fixture | Boundary Fixture | Invalid / Edge Fixture |
|---|---|---|---|
| **Task** | `normalTaskJson` (`InProgress`, `High`, 50%) | `criticalNumericTaskJson` (numeric `status: 4`, `priority: 4`, `progressPercentage: 100`, `isOverdue: true`) | `malformedTaskJson` (`null` title/status/priority, missing project) |
| **Attendance** | `normalAttendanceJson` (10h total = 8h regular + 2h overtime, UTC-naive `checkIn`) | `absentAttendanceJson` (`status: Absent`, 0h work, 0h OT) | `invertedOvertimeAttendanceJson` (`workingHours: 4`, `overtimeHours: 6`, `0001-01-01` date) |
| **DateHelper** | `'2026-12-15T10:30:00'` (UTC-naive), `'2026-12-15T10:30:00Z'`, `DateTime.utc(...)` | 7-digit fractional seconds (`'.2007167'`), epoch seconds (`1765794600`), epoch millis | `null`, `''`, `'0'`, `'0001-01-01T00:00:00'`, `'1999-12-31T23:59:59'`, `'not-a-date'` |
| **Notifications** | `overtimeSubmitted`, `expenseSubmitted`, `dailyReportCorrection`, `chatMessage` | Empty `entityType` with Arabic keyword fallback | Malformed / null fields |
| **Duplicate Data** | Duplicate `clientMessageId` & `id` in Chat (mixed case GUIDs) | Empty ghost SignalR payload (`id: ''`, `content: ''`) | Rapid double-submit on Check-In (`PunchId` idempotency) |

---

## 3. Reproducibility & Safe Cleanup
- All automated tests import `QaTestFixtures` directly in Dart — zero external database state is created or persisted.
- For manual staging tests against a local/QA SQL Server instance, all test records must use the `[QA-SYNTH]` prefix in titles/notes so they can be cleanly purged with a single scoped SQL `DELETE` on the QA database.
