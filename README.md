# MTI Engineering Solutions — Mobile ERP Application (`MtiesMob`)

> **منظومة MTI الهندسية لإدارة المشروعات والمواقع الميدانية**
> Full-scale **Arabic (RTL)** Enterprise Mobile ERP application built with **Flutter (Android & iOS)** for **MTI Engineering Solutions**, tailored for field engineers, project managers, technical office engineers, accountants, executives, and clients.

---

## 1. Brand & Product Identity

- **Company:** MTI Engineering Solutions
- **Domain:** Engineering, Contracting, Low-Current & Security Systems (CCTV, Access Control, Networking, Infrastructure, Site Execution & Maintenance).
- **Logo:** Interlocking geometric **`MTI`** mark in **Red** and **Blue** with the tagline *"MTI Engineering Solutions"*.
- **Primary Language & Direction:** **Arabic (RTL — Right-to-Left)** with English technical codes/numbers (`Cairo` for Arabic typography, `Outfit` / `Inter` for tabular numbers & KPIs).
- **Core Purpose:** Real-time field documentation & operations management — engineers use it daily on construction/installation sites (often outdoors in sunlight) to punch attendance, log work sessions & overtime, submit photo-documented daily site reports, record site expenses, track tasks & project progress, and upload/view engineering blueprints.

---

## 2. User Roles (7 Official Roles)

| Role | Arabic Title | Primary Mobile Usage |
| :--- | :--- | :--- |
| **Admin** | مدير النظام | Full access: users, permissions, master data, audit logs, all modules |
| **GeneralManager** | المدير العام | Executive KPIs, approvals, financial overview, organization & RACI |
| **ProjectManager** | مدير مشروع | Manage assigned projects/sites, assign tasks, approve daily reports & overtime |
| **TechnicalOffice** | المكتب الفني | Drawings, technical datasheets, BOQ quantity take-offs, technical/commercial offers |
| **Accountant** | الإدارة المالية | Invoices/abstracts, site expenses review, monthly attendance & overtime Excel payroll |
| **Engineer** | مهندس موقع | **Primary daily mobile user:** Attendance punch, work sessions, overtime, tasks, daily reports, site expenses, tickets |
| **Customer** | عميل | Client portal: view own projects progress, official documents, and open/track support tickets |

---

## 3. Core Screens & Features Inventory

### A. Daily Core Operations (Highest Priority Screens)

1. **Login Screen (`تسجيل الدخول`)**
   - Centered floating card layout (preferred by stakeholders) featuring the official **MTI** logo.
   - Inputs: Email / Engineer Code + Password (with visibility toggle).
   - "Forgot Password (WhatsApp OTP)" link.
   - Primary Login CTA button.
   - Biometric Quick Login card (Fingerprint / Face ID).
   - SSL/TLS security footer note.

2. **Home / Executive & Field Dashboard (`الرئيسية`)**
   - Top header: User greeting (`مرحباً، م. ...`), live SignalR online indicator (`متصل`), role badge, global search, notifications bell, and account/profile menu.
   - **Field Operations Command Card:** Quick shortcut to Attendance & Payroll + 2 primary action buttons (`تقرير يومي` Daily Report, `مساحة عملي` My Workspace).
   - **MTI Intelligence AI Card:** Quick access to the engineering AI assistant for fault diagnosis.
   - **4 Quick Action Tiles:** Fault Tickets (with unread badge), Tasks, Engineering Drawings, Site Expenses.
   - **2×2 Engineering KPI Grid:** Assigned Projects, Field Sites, In-Progress Tasks, Overdue Tasks (with alert styling when > 0).
   - **Recent Instant Chat Messages** preview list.
   - **Bottom Navigation Bar:** 5 main tabs (Home, Projects, Tasks, Reports/Workspace, More/Drawer).

3. **Attendance & Payroll (`الحضور وسجلات الدوام`)**
   - **3 Tabs:**
     1. *Live Punch (`تسجيل الحضور اللحظي`):* Status badge (Checked-In / Not Checked-In / Completed), large live digital clock (`HH:MM:SS`), Arabic date, One-Click Check-In / Check-Out button, recent attendance records list.
     2. *Daily Site Attendance Log (`كشف الحضور اليومي للموقع`):* Select project/site/recipient, log crew attendance/hours/overtime, dispatch daily log.
     3. *Monthly Cycle 24/25 (`دورة الحضور الشهرية`):* Monthly payroll sheets, total regular hours + overtime hours, and **Excel (`.xlsx`) Export** button with KPI preview modal.

4. **Projects & Field Sites (`المشروعات والمواقع الميدانية`)**
   - **2 Tabs:** Engineering Projects (`المشروعات الهندسية`) & Field Sites (`المواقع الميدانية`).
   - 3 Mini KPI summary cards (Total Projects, Active Projects, Average Progress %).
   - Search bar + Status filter pills (`الكل`, `نشط`, `مكتمل`).
   - Project cards: Status badge, Sites count badge, Project code, Title, Description, Progress bar + percentage, Timeline dates, Enter Project Details CTA.
   - Floating Action Button (`مشروع جديد`) for Admin/PM.
   - **Project Details Screen:** Full project overview, sites list, team members, progress & status update menu.

5. **Tasks & Field Assignments (`المهام والتكليفات الميدانية`)**
   - Search bar + Status filter pills (`الكل`, `قيد التنفيذ`, `معلقة`, `مكتملة`).
   - Task cards: Title, Project/Site name, Priority badge (`عاجل طارئ`, `مرتفع`, `متوسط`, `منخفض`), Description, Progress bar + %, Due date or Overdue alert badge, Quick "Update Status & Progress" button, Delete button (for authorized roles).
   - FAB (`تكليف مهمة جديدة`) for Admin/PM.

6. **My Workspace (`مساحة عملي الميدانية`)**
   - **4 Tabs:** Overview & Tasks, My Projects & Sites, My Daily Reports, Personal Achievement Archive.
   - **Live Work Session Cockpit:** Start/End site work session with live timer, project/site selector, and **Request Overtime (`طلب عمل إضافي`)** + history sheet.
   - Quick "Add Site Expense" button in header.

7. **Daily Site Reports (`التقارير اليومية للمواقع`)**
   - Status filter pills (`الكل`, `قيد المراجعة`, `معتمد ومقفل`, `مرفوضة`, `مسودات`).
   - Report cards with photo thumbnails, project/site, engineer name, date, status badge, PDF/share view.
   - **Create Report Screen (Media-First):** Select Project & Site, capture/attach site photos, work completed, work in progress, issues, workers count, Save Draft or Submit for Approval.

8. **Documents & Blueprints (`المستندات والمخططات الهندسية`)**
   - Search bar + Document cards (file type icon, title, document number, type, download/preview PDF & images).
   - FAB (`رفع مستند نهائي`) to upload new documents.

9. **Accounting & Site Expenses (`الإدارة المالية والمستخلصات`)**
   - **3 Tabs:** Invoices & Abstracts (`المستخلصات والفواتير`), Technical & Commercial Offers (`العروض الفنية والمالية`), Cash Flow & Site Expenses (`التدفقات والمصروفات الميدانية`).
   - 3 Financial KPI cards (Total Invoiced, Collected, Due).
   - FAB (`تسجيل مصروف موقع`) opening Add Expense bottom sheet (Amount, Currency, Category, Project, Site, Receipt Photo).

---

### B. Supporting ERP Modules

10. **Technical Office (`المكتب الفني`):** 4 tabs — Executive Drawings, Technical Datasheets, BOQ Quantity Take-off, Technical & Commercial Offers.
11. **Materials & Warehouse (`المواد والمستودعات`):** 3 tabs — Inventory Stock (CCTV/Networks/Cables), Site Supply Requests, Assets & Testing Devices.
12. **Support Tickets & Faults (`تذاكر الدعم وبلاغات الأعطال`):** 5 tabs (All, Assigned to Me, In Progress, Unassigned, Resolved), Advanced Filter bottom sheet, Ticket details + photo attachments.
13. **Approvals Center (`مركز الاعتمادات`):** Pending/Approved/Rejected daily reports review & sign-off.
14. **Sites & Operations (`المواقع والعمليات`):** Sites directory + installation/testing checklists.
15. **Administration & Audit (`إدارة النظام والرقابة`):** 3 tabs — Users & Permissions, Master Data CRUD, Audit Log.
16. **Organization & RACI (`الهيكل التنظيمي ومصفوفة RACI`):** 3 tabs — Org Chart, RACI Matrix, Team Workload.
17. **Real-Time Chat & Notifications (`المحادثات والإشعارات`):** 1-on-1 & Group chats (SignalR), Push Notifications center.
18. **MTI Intelligence AI (`المساعد الذكي`):** Engineering troubleshooting chat with image/PDF upload.
19. **My Profile & People Directory (`الملف الشخصي ودليل الزملاء`).**

---

## 4. UI/UX Design Preferences & Direction (Important for Mockups)

### What We WANT:
- **Distinct, high-craft visual personality** — modern, confident, sleek mobile ERP (not dull or washed-out).
- **Clear visual separation between cards and background** — cards must stand out cleanly and stylishly without blending into the background.
- **Styled rounded/capsule tabs** with clear visual borders/colors so tabs feel interactive and structured (never plain floating text).
- **Clean, modern, lightweight page headers** with 100% legible, high-contrast icons (back, refresh, filter, search, help).
- **Floating centered card Login screen** showcasing the official MTI red & blue logo.
- **Outdoor-friendly contrast** & comfortable touch targets (`44×44px+`) for field engineers.
- **Full Arabic RTL layout** with crisp hierarchy between Arabic labels and English/numeric KPI values.

### What We Want to AVOID:
- Heavy, clunky solid dark-navy AppBar blocks sitting on top of every light screen.
- Loud/artificial neon-blue glowing borders around every card.
- Overly plain, flat, lifeless white-on-white screens with no visual depth or personality.
- Heavy blur/glassmorphism effects that hurt Android scrolling performance.

---

## 5. Tech Stack

- **Framework:** Flutter (Dart) — Android & iOS
- **State Management:** `flutter_bloc` (Cubit)
- **Networking & Realtime:** `Dio` REST API + `SignalR` (live chat & notifications) + Offline Sync Queue
- **Key Features:** Biometric Auth (`local_auth`), Native Styled Excel Export (`syncfusion_flutter_xlsio`), PDF/Image preview (`open_filex`), Push Notifications (FCM)

---

## 6. Ready-to-Use Prompt for ChatGPT Mockup Generation

> Copy and paste the prompt below along with this `README.md` into ChatGPT:

```text
Act as a Senior Principal Mobile UI/UX Designer specializing in modern Arabic (RTL) Enterprise & Field Operations apps.

I am attaching the full README of my Flutter mobile ERP app "MTI Engineering Solutions" (MtiesMob).
Please propose a fresh, modern, visually striking (yet clean and practical) UI/UX design system and generate high-resolution mobile UI mockups for the following 4 key screens in Arabic (RTL):
1. Login Screen (centered floating card with the red & blue geometric MTI logo, inputs, login CTA, and biometric button).
2. Home Dashboard (clean modern header—NO heavy dark block header—live attendance card, quick actions, 2x2 KPI grid, and bottom navigation bar).
3. Projects & Sites Screen (showing styled rounded/pill tabs with clear borders, KPI summary, search, and clean elevated project cards with progress bars and status badges).
4. Attendance / My Workspace Screen (live clock timer, one-click punch CTA, and styled tabs).

Design Rules:
- Do NOT use a heavy dark-navy solid AppBar on every screen.
- Do NOT use weird/loud neon-blue borders on cards.
- Do NOT make it a boring flat white-on-white design—give it real depth, refined contrast, crisp card separation, and a cohesive modern color palette inspired by MTI's Red & Blue brand identity.
- Provide the exact Hex Color Palette (Background, Surface, Card Border/Shadow, Primary, Accent, Status colors) so I can hand it directly to my Flutter developer to implement.
```
