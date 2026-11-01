# 📘 MTI Enterprise Solutions - الدليل الهندسي الشامل لبناء تطبيق الويب بالفلاتر (Flutter Web & Mobile)
**وثيقة المواصفات الفنية الكاملة، واجهات المستخدم، مسارات الـ API وقاعدة البيانات**
* **تاريخ الإصدار:** نوفمبر 2026
* **المستودع الرسمي:** `https://github.com/ahmedmahmoud951/MTICompant.git`
* **سيرفر الـ API الحي:** `https://mtiapi.runasp.net`
* **منصة الويب الحالية للمعاينة والمطابقة:** `https://mticompany.runasp.net`
* **قناة الاتصال اللحظي (SignalR Hub):** `https://mtiapi.runasp.net/hubs/project`
* **سحابة تخزين الملفات (Backblaze B2):** باكت `MTIGroup` عبر `https://s3.us-east-005.backblazeb2.com`

---

## 📑 فهرس المحتويات
1. [معمارية المنظومة والتقنيات المستخدمة](#1-معمارية-المنظومة-والتقنيات-المستخدمة)
2. [نظام المصادقة والصلاحيات (Authentication & Roles)](#2-نظام-المصادقة-والصلاحيات-authentication--roles)
3. [مخطط قاعدة البيانات والكيانات (Database Schema & Entities)](#3-مخطط-قاعدة-البيانات-والكيانات-database-schema--entities)
4. [هيكلية شاشات وصفحات الويب (Web App Modules & Views)](#4-هيكلية-شاشات-وصفحات-الويب-web-app-modules--views)
   - [4.1 صفحة تسجيل الدخول (Authentication Screen)](#41-صفحة-تسجيل-الدخول-authentication-screen)
   - [4.2 لوحة التحكم الرئيسية (Dashboard Hub)](#42-لوحة-التحكم-الرئيسية-dashboard-hub)
   - [4.3 مساحة عملي الشخصية (My Workspace Cockpit)](#43-مساحة-عملي-الشخصية-my-workspace-cockpit)
   - [4.4 مركز الاعتمادات والموافقات (Approvals Center)](#44-مركز-الاعتمادات-والموافقات-approvals-center)
   - [4.5 إدارة المشاريع والمعالم (Projects & Milestones Workspace)](#45-إدارة-المشاريع-والمعالم-projects--milestones-workspace)
   - [4.6 إدارة المواقع الميدانية والعمليات (Sites & Operations Hub)](#46-إدارة-المواقع-الميدانية-والعمليات-sites--operations-hub)
   - [4.7 التقارير اليومية للمواقع (Daily Site Reports Manager)](#47-التقارير-اليومية-للمواقع-daily-site-reports-manager)
   - [4.8 مركز المهام والتكليفات (Tasks Center)](#48-مركز-المهام-والتكليفات-tasks-center)
   - [4.9 المكتب الفني والمخططات الهندسية (Technical Office & CAD Drawings)](#49-المكتب-الفني-والمخططات-الهندسية-technical-office--cad-drawings)
   - [4.10 إدارة المواد والمستودعات وأصول الشركة (Materials & Assets)](#410-إدارة-المواد-والمستودعات-وأصول-الشركة-materials--assets)
   - [4.11 الإدارة المالية والحسابات (Accounting Workspace)](#411-الإدارة-المالية-والحسابات-accounting-workspace)
   - [4.12 الأرشيف السحابي والمستندات (Cloud Documents Manager - B2)](#412-الأرشيف-السحابي-والمستندات-cloud-documents-manager---b2)
   - [4.13 التقارير والتحليلات المتقدمة (Reports & Analytics Hub)](#413-التقارير-والتحليلات-المتقدمة-reports--analytics-hub)
   - [4.14 المحادثات الفورية المباشرة والقنوات (Chat & Messaging Hub)](#414-المحادثات-الفورية-المباشرة-والقنوات-chat--messaging-hub)
   - [4.15 مركز الإشعارات اللحظية (Notifications Center)](#415-مركز-الإشعارات-اللحظية-notifications-center)
   - [4.16 الهيكل التنظيمي وفرق العمل ومصفوفة RACI (Organization & HR)](#416-الهيكل-التنظيمي-وفرق-العمل-ومصفوفة-raci-organization--hr)
   - [4.17 إدارة النظام والمستخدمين والبيانات المرجعية (Administration & Master Data)](#417-إدارة-النظام-والمستخدمين-والبيانات-المرجعية-administration--master-data)
5. [توثيق نقاط النهاية الكامل للـ API (Complete API Endpoints Reference)](#5-توثيق-نقاط-النهاية-الكامل-للـ-api-complete-api-endpoints-reference)
6. [أحداث الاتصال اللحظي SignalR (WebSocket Events)](#6-أحداث-الاتصال-اللحظي-signalr-websocket-events)
7. [دليل رفع ومعالجة الوسائط وسحابة Backblaze B2](#7-دليل-رفع-ومعالجة-الوسائط-وسحابة-backblaze-b2)
8. [توصيات بناء تطبيق Flutter Web الاحترافي (State Management & Architecture)](#8-توصيات-بناء-تطبيق-flutter-web-الاحترافي-state-management--architecture)

---

## 1. معمارية المنظومة والتقنيات المستخدمة

تم تصميم نظام شركة **MTI Engineering Solutions** وفق معمارية الـ Clean Architecture متعددة الطبقات:
* **Backend Framework:** ASP.NET Core 8 Web API.
* **Database:** Microsoft SQL Server Enterprise.
* **Storage Engine:** سحابة Backblaze B2 (متوافقة مع AWS S3 SDK v4) مع تشفير وتوليد روابط تحميل مؤقتة Pre-signed URLs.
* **Real-time Sync:** ASP.NET Core SignalR WebSockets ثنائي الاتجاه لدعم المزامنة الفورية بين متصفحات الويب وتطبيقات الموبايل بدون الحاجة لتحديث الصفحة.
* **Push Notifications:** مكتبة Google Firebase Admin SDK لدعم إشعارات FCM في الخلفية لجميع الأجهزة.
* **Frontend Web الحالي:** Next.js 14 / TypeScript / Tailwind CSS.
* **المطلوب تنفيذه في Flutter Web:** بناء تطبيق Flutter Web مطابق تماماً في تجربة المستخدم (UX)، يدعم التصميم المتجاوب (Responsive)، اللغة المزدوجة (العربية والإنجليزية)، الاتصال اللحظي، ووضع عدم الاتصال (Offline-First Caching).

---

## 2. نظام المصادقة والصلاحيات (Authentication & Roles)

### أ. آلية تسجيل الدخول وإدارة الجلسة:
1. يتم تسجيل الدخول عبر مسار `POST /api/auth/login`.
2. يعيد السيرفر:
   - `accessToken`: توكن JWT يحتوي على معرّف المستخدم، بريده، والأدوار والصلاحيات (مدة الصلاحية 120 دقيقة).
   - `refreshToken`: توكن طويل الأجل (صالح لمدة 7 أيام) يتم حفظه في التخزين الآمن ويستخدم لتجديد الجلسة تلقائياً عبر `POST /api/auth/refresh-token`.
   - `user`: كائن المستخدم متضمناً `id`, `email`, `firstName`, `lastName`, `roles`, `permissions`.
3. يجب إرفاق التوكن في كل الطلبات التالية عبر الـ Header:
   `Authorization: Bearer <accessToken>`

### ب. الأدوار الوظيفية في النظام (System Roles):
* `SuperAdmin` / `SystemAdmin` / `Admin`: تحكم كامل في كل المشاريع، المواقع، المستخدمين، الإعدادات وسجلات النظام.
* `ProjectManager`: إدارة المشاريع، توزيع الفرق والمواقع، تعيين المهام واعتماد التقارير.
* `Engineer`: المهندس الميداني (استعراض موقعه المخصص، رفع التقارير اليومية، التقاط صور الإنجاز، وتحديث نسب إنجاز المهام).
* `TechnicalOffice`: المكتب الفني (رفع ومراجعة المخططات الهندسية CAD/PDF، لوائح البيانات الفنية، العروض الفنية، وجداول الكميات BOQ).
* `Accounting` / `Accountant`: الإدارة المالية (فواتير المشاريع، المستخلصات، التدفقات النقدية، والمستندات المحاسبية).
* `Procurement`: المشتريات والمستودعات (متابعة المواد، طلبات التوريد الميدانية، والتحويلات).
* `HR` / `GeneralManager`: الموارد البشرية والهيكل الإداري (إدارة الأقسام، الموظفين، الفرق، ومصفوفة RACI).
* `Maintenance`: الصيانة وتتبع الآليات والمعدات الثقيلة.

---

## 3. مخطط قاعدة البيانات والكيانات (Database Schema & Entities)

### 1. جدول المستخدمين والصلاحيات (`Users`, `Roles`, `UserRoles`, `Permissions`):
- `Users`: `Id` (Guid), `Email`, `PasswordHash`, `FirstName`, `LastName`, `JobTitle`, `PhoneNumber`, `IsActive`, `IsDeleted`, `CreatedAt`, `LastLoginAt`.
- `Roles`: `Id` (Guid), `Name`, `NormalizedName`, `Description`.
- `Permissions`: جدول الصلاحيات الدقيقة (مثل `Projects.Create`, `Documents.Approve`, `Reports.Review`, إلخ).
- `UserDevices`: `Id`, `UserId`, `DeviceToken` (FCM), `DevicePlatform` (Android/iOS/Web), `IsActive`, `LastSeenAt`.

### 2. جدول المشاريع والمواقع (`Projects`, `Sites`, `ProjectMembers`, `SiteAssignments`):
- `Projects`: `Id` (Guid), `Name`, `Code`, `Description`, `Budget`, `ActualCost`, `Status` (`Active`, `Planning`, `OnHold`, `Completed`, `Cancelled`), `StartDate`, `ExpectedEndDate`, `ActualEndDate`, `CoverImageUrl`, `CompanyId`, `CreatedBy`.
- `Sites`: `Id` (Guid), `ProjectId` (FK), `Name`, `Code`, `Location`, `Latitude`, `Longitude`, `Status`, `IsActive`.
- `ProjectMembers`: `ProjectId` (FK), `UserId` (FK), `RoleInProject`, `JoinedAt`.
- `SiteAssignments`: `Id`, `SiteId` (FK), `UserId` (FK), `AssignedAt`, `RemovedAt`.

### 3. المعالم والجدول الزمني (`ProjectMilestones`, `MilestoneDependencies`):
- `ProjectMilestones`: `Id`, `ProjectId`, `SiteId` (Nullable), `Title`, `Description`, `DueDate`, `CompletionPercentage`, `Status` (`Pending`, `InProgress`, `Completed`, `Delayed`), `WeightPercentage`.

### 4. المهام والتكليفات (`TaskItems`, `TaskAssignments`):
- `TaskItems`: `Id`, `ProjectId`, `SiteId`, `MilestoneId`, `Title`, `Description`, `Priority` (`Low`, `Medium`, `High`, `Urgent`, `Critical`), `Status` (`Pending`, `InProgress`, `Review`, `Completed`, `Cancelled`), `ProgressPercentage`, `DueAt`, `CreatedByUserId`, `AssignedToUserId`, `IsOverdue`.

### 5. ملفات الميديا والتخزين السحابي (`MediaFiles`):
- `MediaFiles`: `Id`, `EntityType` (Document, DailySiteReport, Chat, Drawing, etc.), `EntityId`, `OwnerUserId`, `StorageProvider` (`BackblazeB2`), `BucketName` (`MTIGroup`), `ObjectKey`, `OriginalFileName`, `StoredFileName`, `ContentType`, `MediaType` (Image, Video, Audio, Document, DataSheet, Other), `FileSize`, `Checksum` (SHA256), `Status` (`Uploaded`, `Processing`, `Active`).

### 6. المستندات الهندسية والإصدارات (`Documents`, `DocumentVersions`, `DocumentTypes`):
- `Documents`: `Id`, `ProjectId`, `SiteId`, `DocumentTypeId`, `Title`, `Code`, `Category` (`SiteDocuments`, `TechnicalOffice`, `Accounting`, `Drawings`, `General`), `CurrentVersionId`, `IsLocked`, `EditableUntil`.
- `DocumentVersions`: `Id`, `DocumentId`, `VersionNumber` (1, 2, 3), `FileId` (FK MediaFiles), `UploadedBy`, `UploadedAt`, `Status` (`PendingReview`, `Approved`, `Rejected`), `ChangeReason`.

### 7. المخططات الهندسية (`Drawings`, `DrawingRevisions`):
- `Drawings`: `Id`, `ProjectId`, `SiteId`, `DrawingNumber`, `Title`, `Discipline` (`Architectural`, `Structural`, `Mechanical`, `Electrical`, `Plumbing`, `Civil`), `CurrentRevision`.

### 8. التقارير اليومية وسجلات المواقع (`DailySiteReports`, `ProjectDataRecords`):
- `DailySiteReports`: `Id`, `ProjectId`, `SiteId`, `ReportDate`, `Weather`, `WorkersCount`, `Manpower`, `WorkCompleted`, `WorkInProgress`, `Problems`, `Delays`, `MaterialsReceived`, `MaterialsUsed`, `Equipment`, `SafetyNotes`, `TomorrowPlan`, `Status` (`Draft`, `Submitted`, `Approved`, `Rejected`), `CreatedBy`.
- `ProjectDataRecords`: السجل الأرشيفي التوثيقي المحصن للبيانات الميدانية وجداول الكميات والحصريات.

### 9. الشات والرسائل الفورية (`Conversations`, `Messages`, `ConversationMembers`, `MessageReadStates`, `MessageReactions`):
- `Conversations`: `Id`, `Title`, `IsGroup`, `Type` (`Direct`, `Project`, `Site`, `CustomGroup`), `ProjectId`, `SiteId`, `DirectConversationKey` (مفتاح فريد يمنع تكرار المحادثات بين الطرفين), `CreatedBy`, `CreatedAt`.
- `Messages`: `Id`, `ConversationId`, `SenderUserId`, `Content`, `MessageType` (`Text`, `Image`, `Voice`, `Video`, `Document`), `ReplyToMessageId`, `ClientMessageId`, `IsEdited`, `SentAt`.
- `ConversationMembers`: `ConversationId`, `UserId`, `Role` (Admin, Member), `JoinedAt`, `LastReadMessageId`, `UnreadCount`.

### 10. الإشعارات وسجل التدقيق (`Notifications`, `AuditLogs`):
- `Notifications`: `Id`, `UserId`, `Title`, `Body`, `Type` (NotificationType), `IsRead`, `ReadAt`, `DataJson` (Deep link navigation), `CreatedAt`.
- `AuditLogs`: `Id`, `UserId`, `Action`, `EntityType`, `EntityId`, `OldValues`, `NewValues`, `IpAddress`, `Timestamp`.

---

## 4. هيكلية شاشات وصفحات الويب (Web App Modules & Views)

تعتمد المنصة على معمارية متطورة تدعم واجهة رئيسية ديناميكية مع قائمة جانبية (Sidebar)، شريط علوي (Topbar)، ومنطقة محتوى رئيسية (Main Workspace) تتغير بحسب التبويب النشط (`activeTab`):

```
┌────────────────────────────────────────────────────────────────────────┐
│ Topbar: الشعار | البحث الشامل | اللغات (AR/EN) | الإشعارات | الشات | الملف الشخصي │
├──────────────┬─────────────────────────────────────────────────────────┤
│ Sidebar      │ Main Content View:                                      │
│ - Dashboard  │ [ يتم عرض الشاشة أو التبويب المختار ديناميكياً ]        │
│ - Projects   │                                                         │
│ - Sites      │                                                         │
│ - Tasks      │                                                         │
│ - Docs/CAD   │                                                         │
│ - Org / HR   │                                                         │
└──────────────┴─────────────────────────────────────────────────────────┘
```

---

### 4.1 صفحة تسجيل الدخول (Authentication Screen)
* **المسار:** تظهر تلقائياً عندما يكون المستخدم غير مسجل.
* **العناصر والمدخلات:**
  - حقل البريد الإلكتروني (`email`).
  - حقل كلمة المرور (`password`) مع زر إظهار/إخفاء كلمة المرور.
  - خيار تذكرني (`Remember Me`).
  - زر تبديل اللغة الفوري (عربي / English).
  - زر تسجيل الدخول (`Sign In`).
* **السلوك البرمجي:**
  - استدعاء `POST /api/auth/login`.
  - عند النجاح، يتم تخزين التوكنات، وتشغيل اتصال SignalR، وجلب بيانات المستخدم، ونقله فوراً لشاشة الـ Dashboard.

---

### 4.2 لوحة التحكم الرئيسية (Dashboard Hub)
* **المسار في الويب:** `activeTab = 'dashboard'`
* **العناصر المعروضة بحسب الدور الوظيفي:**
  1. **لوحة تحكم الإدارة (Admin Dashboard):**
     - عدادات سريعة: إجمالي المشاريع النشطة، المواقع الميدانية، المهام المتأخرة والحرجة، والتقارير بانتظار الاعتماد.
     - رسوم بيانية: نسب الإنجاز التراكمية، ومتابعة ميزانيات المشاريع.
     - شريط أنشطة النظام اللحظي (Audit Timeline).
  2. **لوحة تحكم المهندس الميداني (Engineer Dashboard):**
     - بطاقة الموقع الميداني الحالي للمهندس وحالة الطقس.
     - مهام اليوم الموكلة للمهندس وتواريخ الاستحقاق.
     - زر سريع لرفع تقرير يومي فوري مع التقاط صور من الكاميرا.
  3. **لوحة المكتب الفني (Technical Office Dashboard):**
     - مستندات وعروض ومخططات بانتظار المراجعة والاعتماد.
     - فواتير ومطالبات المشاريع.

---

### 4.3 مساحة عملي الشخصية (My Workspace Cockpit)
* **المسار في الويب:** `activeTab = 'my-workspace'`
* **التبويبات الفرعية:**
  - `my-ws-home`: لوحة مجمعة تضم كل ما يخص المهندس الحالي فقط.
  - `my-ws-projects`: قائمة المشاريع التي ينتمي لها المستخدم كعضو.
  - `my-ws-sites`: المواقع الميدانية المكلف بها.
  - `my-ws-tasks`: مهام المستخدم الشخصية مع إمكانية تحديث نسبة الإنجاز ورفع إثباتات العمل.
  - `my-ws-data`: الأرشيف الخاص بالتقارير والصور التي قام المستخدم برفعها وتاريخ اعتمادها.

---

### 4.4 مركز الاعتمادات والموافقات (Approvals Center)
* **المسار في الويب:** `activeTab = 'approvals'`
* **الوصف:** مخصص للإدارة العليا ومديري المشاريع والمكتب الفني لتدقيق ما يتم رفعه من الميدان.
* **العناصر والوظائف:**
  - جدول بالتقارير والمستندات المعلقة (`Pending Approvals`).
  - نافذة فحص التقرير (`ReportDetailsModal`): استعراض بيانات الطقس، العمالة، المعدات، الملاحظات، ومعاينة الصور والملفات المرفقة بجودة عالية.
  - أزرار الاعتماد:
    - **موافقة واعتماد (`Approve`):** استدعاء `POST /api/dailysitereports/{id}/review` بحالة `Approved`.
    - **رفض أو طلب تعديل (`Reject`):** مع إدخال سبب الرفض وملاحظات التوجيه.

---

### 4.5 إدارة المشاريع والمعالم (Projects & Milestones Workspace)
* **المسارات:** `activeTab = 'projects'`, `'milestones'`, `'governance'`
* **الوظائف:**
  - استعراض قائمة المشاريع في هيئة كروت بطاقات أنيقة (Project Cards) أو جدول، مع صورة الغلاف، الكود، نسبة الإنجاز، والميزانية.
  - نافذة إنشاء/تعديل مشروع: إدخال الاسم، الكود، التاريخ، الميزانية، وصورة الغلاف.
  - مخطط المعالم والجدول الزمني (`MilestonesRoadmap`): تمثيل مرئي لمسار المشروع والتبعيات (`Dependencies`) بين المعالم ونسب الإنجاز.
  - حوكمة ومخاطر المشروع (`Governance`): سجل المخاطر (`ProjectRisks`)، المعوقات (`ProjectIssues`)، ومحاضر الاستلام النهائي والضمان (`ProjectHandover`).

---

### 4.6 إدارة المواقع الميدانية والعمليات (Sites & Operations Hub)
* **المسارات:** `activeTab = 'sites'`, `'operations'`, `'project-data'`
* **الوظائف:**
  - خريطة المواقع الجغرافية وبيانات خطوط الطول والعرض.
  - نافذة إضافة موقع ميداني جديد وربطه بالمشروع.
  - تعيين المهندسين والمشرفين للموقع (`SiteAssignments`).
  - العمليات الميدانية (`SiteOperationsManager`): توثيق صب الخرسانة، أعمال الحفر، التوريدات، واختبارات الجودة.

---

### 4.7 التقارير اليومية للمواقع (Daily Site Reports Manager)
* **المسار في الويب:** `activeTab = 'daily-reports'`
* **الوظائف الأساسية:**
  - نموذج إدخال التقرير اليومي الشامل للموقع:
    - بيانات الطقس والحرارة.
    - تعداد العمالة وتوزيع التخصصات (حدادين، نجارين، عمال، مساحين).
    - الأعمال المنفذة خلال اليوم (`workCompleted`).
    - الأعمال الجارية والمستمرة (`workInProgress`).
    - المواد المستلمة والمستهلكة والمعدات المستخدمة.
    - ملاحظات السلامة والصحة المهنية ومخطط عمل الغد.
    - إرفاق صور وفيديوهات من الموقع (مع دعم التصوير المباشر بالكاميرا).
  - إمكانية حفظ التقرير كمسودة (`Draft`) أو إرساله للاعتماد (`Submit`).

---

### 4.8 مركز المهام والتكليفات (Tasks Center)
* **المسارات:** `activeTab = 'tasks'`, `'my-tasks'`
* **طرق العرض:**
  - **عرض القوائم / الجدول:** فرز المهام حسب الأولوية، تاريخ الاستحقاق، والحالة.
  - **عرض كانبان (Kanban Board):** أعمدة للمهام (`Pending`, `InProgress`, `Review`, `Completed`).
* **الوظائف:**
  - إنشاء مهمة جديدة وتحديد المسؤول عنها وتاريخ التسليم ومستوى الخطورة.
  - تحديث نسبة الإنجاز مع شريط تقدم تفاعلي.
  - إمكانية كتابة ملاحظات ومحادثة خاصة بداخل كل مهمة.

---

### 4.9 المكتب الفني والمخططات الهندسية (Technical Office & CAD Drawings)
* **المسارات:** `activeTab = 'technical-office'`, `'drawings'`, `'datasheets'`
* **الوظائف:**
  - عارض المخططات الهندسية (`DrawingViewer`): معاينة مخططات الـ PDF وملفات الـ CAD والتكبير/التصغير ومراجعة طبقات الرسم.
  - لوحة البيانات الفنية المعتمدة (`DataSheetsWorkspace`): كتالوج المواصفات والمواد المعتمدة من الاستشاري.
  - إدارة جداول الكميات (`BOQ`) ومطابقتها بالتنفيذ الفعلي.

---

### 4.10 إدارة المواد والمستودعات وأصول الشركة (Materials & Assets)
* **المسار:** `activeTab = 'materials-assets'`
* **الوظائف:**
  - دليل المواد والمخزون في مستودعات الشركة والمواقع.
  - دورة طلب مواد للموقع (`SiteMaterialRequest`): طلب المهندس كميات محددة، مراجعة مسؤول المشتريات، والموافقة على الصرف.
  - تتبع أصول ومعدات الشركة الثقيلة (اللوادر، الحفارات، خلاطات الخرسانة، أجهزة المساحة) ومواعيد صيانتها الدورية.

---

### 4.11 الإدارة المالية والحسابات (Accounting Workspace)
* **المسار:** `activeTab = 'accounting'`
* **الوظائف:**
  - فواتير ومستخلصات المشاريع (`ProjectInvoices`): ربط الفواتير بنسب الإنجاز الميدانية المعتمدة.
  - تتبع العروض الفنية والمالية (`CommercialOffers`).
  - متابعة التدفقات النقدية والمصروفات الميدانية.

---

### 4.12 الأرشيف السحابي والمستندات (Cloud Documents Manager - B2)
* **المسار:** `activeTab = 'documents'`
* **المميزات المعمارية:**
  - تقسيم المستندات إلى تبويبات وتصنيفات (`SiteDocuments`, `TechnicalOffice`, `Accounting`, `General`).
  - نظام الإصدارات المتعددة (`Version 1`, `Version 2`): كل تعديل ينشئ إصداراً جديداً مع الاحتفاظ بسجل التغييرات الكامل واسم القائم بالتعديل.
  - قفل التعديل التلقائي بعد 24 ساعة من الرفع لضمان موثوقية المستندات ومنع التلاعب.
  - أزرار التحميل المباشر الآمن عبر روابط مؤقتة مشفرة (Pre-Signed URLs).

---

### 4.13 التقارير والتحليلات المتقدمة (Reports & Analytics Hub)
* **المسار:** `activeTab = 'reports'`, `'reports-archive'`
* **الوظائف:**
  - محرك فلترة متقدم متعدد المعايير (بحث بالكلمة، المشروع، الموقع، التاريخ، القائم بالرفع، والتصنيف).
  - تصدير التقارير إلى Excel و PDF.
  - رسوم بيانية ومؤشرات أداء KPI لكل مشروع وموقع.

---

### 4.14 المحادثات الفورية المباشرة والقنوات (Chat & Messaging Hub)
* **المسار:** `activeTab = 'chat'`
* **المميزات:**
  - محادثات فردية مباشرة مفتوحة بين أي مستخدمين بالشركة (`Open Direct Chat`).
  - قنوات مخصصة لكل مشروع ولكل موقع ميداني.
  - إرسال النصوص، الصور الملتقطة بالكاميرا، الملفات، التسجيلات الصوتية وملاحظات الصوت.
  - مؤشرات قراءة الرسائل وتأكيد التسليم (علامتي الصح الزرقاء).
  - تفاعلات الإيموجي على الرسائل (`Reactions`).
  - مؤشر الكتابة اللحظي (`User is typing...`).

---

### 4.15 مركز الإشعارات اللحظية (Notifications Center)
* **المسار:** `activeTab = 'notifications'`
* **المميزات:**
  - قائمة لحظية بجميع الإشعارات (تكليفات المهام، استلام تقارير جديدة، رسائل الشات، وتنبيهات مواعيد التسليم).
  - عداد غير المقروء في شريط التنقل العلوي.
  - عند النقر على أي إشعار، يتم التوجيه التلقائي المباشر (Deep Navigation) إلى الشاشة المحددة (المهمة أو التقرير أو المحادثة).

---

### 4.16 الهيكل التنظيمي وفرق العمل ومصفوفة RACI (Organization & HR)
* **المسار:** `activeTab = 'organization'`
* **التبويبات:**
  - `structure`: شجرة الأقسام والإدارات بالشركة.
  - `teams`: فرق العمل ومديرو كل فريق.
  - `users`: دليل الموظفين والمهندسين.
  - `raci`: مصفوفة توزيع المسؤوليات والصلاحيات (Responsible, Accountable, Consulted, Informed).
  - `workload`: متابعة حجم العمل والضغط على كل مهندس لتوزيع المهام بعدالة.
  - `batch-assignment`: أداة سريعة لتعيين مجموعة من المهندسين لمشروع أو موقع بنقرة واحدة.

---

### 4.17 إدارة النظام والمستخدمين والبيانات المرجعية (Administration & Master Data)
* **المسار:** `activeTab = 'settings'`, `'audit'`
* **الوظائف:**
  - إنشاء وتعديل بيانات المستخدمين وتعيين الأدوار والصلاحيات.
  - مركز البيانات المرجعية (`MasterDataCenterTab`): تعريف أنواع المشاريع، أنواع المواقع، تصنيفات المستندات، ووحدات القياس.
  - سجل الرقابة والتدقيق الشامل (`Audit Logs`): تسجيل كامل لكل عملية إضافة، تعديل، حذف، أو اعتماد مع IP وتاريخ العملية.
  - إعدادات النظام العامة وتعديل بيانات الاتصال بالسحابة والـ CORS.

---

## 5. توثيق نقاط النهاية الكامل للـ API (Complete API Endpoints Reference)

### 🔑 المصادقة والحسابات (`/api/auth`):
| المسار | الطريقة | الوصف | Request Body | Response |
| :--- | :--- | :--- | :--- | :--- |
| `/api/auth/login` | `POST` | تسجيل دخول المستخدم والحصول على التوكنات | `{"email": "", "password": ""}` | `{accessToken, refreshToken, user}` |
| `/api/auth/refresh-token` | `POST` | تجديد الـ AccessToken عند انتهائه | `{"refreshToken": ""}` | `{accessToken, refreshToken}` |
| `/api/auth/me` | `GET` | جلب بيانات المستخدم الحالي وصلاحياته | - | `{user}` |
| `/api/auth/change-password` | `POST` | تغيير كلمة المرور | `{"currentPassword": "", "newPassword": ""}` | `{success: true}` |

---

### 📂 المشاريع (`/api/projects`):
| المسار | الطريقة | الوصف | Request Body / Query |
| :--- | :--- | :--- | :--- |
| `/api/projects` | `GET` | جلب قائمة المشاريع المصرح للمستخدم برؤيتها | `?status=&search=` |
| `/api/projects/{id}` | `GET` | جلب تفاصيل المشروع مع المواقع والمعالم | - |
| `/api/projects` | `POST` | إنشاء مشروع جديد (Admin / PM) | `{name, code, description, budget, startDate, expectedEndDate}` |
| `/api/projects/{id}` | `PUT` | تعديل بيانات المشروع | `{name, description, budget, status, ...}` |
| `/api/projects/{id}` | `DELETE` | أرشفة / حذف المشروع | - |
| `/api/projects/{id}/sites` | `GET` | جلب المواقع التابعة للمشروع | - |
| `/api/projects/{id}/members` | `GET` | قائمة أعضاء فريق المشروع | - |
| `/api/projects/{id}/members` | `POST` | إضافة عضو لفريق المشروع | `{"userId": "guid", "roleInProject": ""}` |

---

### 📍 المواقع الميدانية (`/api/sites`):
| المسار | الطريقة | الوصف | Request Body / Query |
| :--- | :--- | :--- | :--- |
| `/api/sites` | `GET` | جلب جميع المواقع المصرح بها | `?projectId=` |
| `/api/sites/{id}` | `GET` | جلب تفاصيل موقع محدد | - |
| `/api/sites` | `POST` | إنشاء موقع ميداني جديد | `{projectId, name, code, location, latitude, longitude}` |
| `/api/sites/{id}` | `PUT` | تعديل بيانات الموقع الميداني | `{name, location, status, ...}` |
| `/api/sites/{id}/assignments`| `POST` | تعيين مهندس للموقع | `{"userId": "guid"}` |

---

### 📝 التقارير اليومية للمواقع (`/api/dailysitereports`):
| المسار | الطريقة | الوصف | Request Body / Query |
| :--- | :--- | :--- | :--- |
| `/api/dailysitereports` | `GET` | استعراض التقارير اليومية | `?projectId=&siteId=&startDate=&endDate=&status=` |
| `/api/dailysitereports/{id}` | `GET` | جلب التقرير بكامل مرفقاته وصوره | - |
| `/api/dailysitereports` | `POST` | إنشاء تقرير موقع يومي جديد | `{projectId, siteId, reportDate, weather, workersCount, manpower, workCompleted, workInProgress, problems, delays, materialsReceived, materialsUsed, equipment, safetyNotes, tomorrowPlan, mediaFileIds: []}` |
| `/api/dailysitereports/{id}` | `PUT` | تعديل مسودة التقرير قبل الإرسال | نفس حقول الإنشاء |
| `/api/dailysitereports/{id}/submit` | `POST` | إرسال التقرير للاعتماد | - |
| `/api/dailysitereports/{id}/review` | `POST` | اعتماد أو رفض التقرير (Admin/PM) | `{"status": "Approved" / "Rejected", "reviewNotes": ""}` |

---

### 📌 المهام والتكليفات (`/api/tasks`):
| المسار | الطريقة | الوصف | Request Body / Query |
| :--- | :--- | :--- | :--- |
| `/api/tasks` | `GET` | جلب المهام | `?projectId=&siteId=&status=&priority=&assignedToUserId=` |
| `/api/tasks/{id}` | `GET` | تفاصيل المهمة وتاريخها وملاحظاتها | - |
| `/api/tasks` | `POST` | إنشاء تكليف / مهمة جديدة | `{projectId, siteId, milestoneId, title, description, priority, dueAt, assignedToUserId}` |
| `/api/tasks/{id}` | `PUT` | تعديل بيانات المهمة | نفس حقول الإنشاء |
| `/api/tasks/{id}/status` | `PUT` | تحديث نسبة الإنجاز وحالة المهمة | `{"status": "InProgress", "progressPercentage": 80, "notes": ""}` |
| `/api/tasks/{id}` | `DELETE` | حذف المهمة | - |

---

### 💬 الشات والمراسلات الفورية (`/api/chat`):
| المسار | الطريقة | الوصف | Request Body / Query |
| :--- | :--- | :--- | :--- |
| `/api/chat/conversations` | `GET` | جلب قائمة محادثات المستخدم والرسائل الأخيرة | - |
| `/api/chat/contacts` | `GET` | جلب دليل مستخدمي الشركة لبدء محادثة جديدة | `?search=` |
| `/api/chat/conversations/direct` | `POST` | فتح أو إنشاء محادثة مباشرة مع أي مستخدم | `{"otherUserId": "guid"}` |
| `/api/chat/conversations/project` | `POST` | فتح أو إنشاء قناة للمشروع | `{"projectId": "guid"}` |
| `/api/chat/conversations/site` | `POST` | فتح أو إنشاء قناة للموقع الميداني | `{"siteId": "guid"}` |
| `/api/chat/conversations/{id}/messages` | `GET` | جلب رسائل المحادثة بترقيم الصفحات | `?page=1&pageSize=50&before=` |
| `/api/chat/conversations/{id}/messages` | `POST` | إرسال رسالة جديدة (نص / مرفقات) | `{"content": "", "clientMessageId": "", "attachmentMediaIds": [], "replyToMessageId": null}` |
| `/api/chat/conversations/{id}/read` | `POST` | تأكيد قراءة المحادثة وتصفير العداد | - |
| `/api/chat/messages/{id}/delivered` | `POST` | تأكيد وصول الرسالة للموبايل/الويب | - |
| `/api/chat/messages/{id}/reactions` | `POST` | إضافة تفاعل على رسالة | `{"reaction": "👍"}` |
| `/api/chat/messages/{id}/reactions` | `DELETE` | إزالة التفاعل | `?reaction=👍` |

---

### 📷 وسائط وميديا التخزين السحابي (`/api/media`):
| المسار | الطريقة | النوع | الوصف |
| :--- | :--- | :--- | :--- |
| `/api/media/upload` | `POST` | `multipart/form-data` | **الرفع المباشر البسيط للصور والمستندات (حتى 100MB)** |
| `/api/media/authorize-upload` | `POST` | `application/json` | طلب رابط رفع Pre-Signed مباشر لسحابة B2 للملفات الكبيرة |
| `/api/media/finalize-upload` | `POST` | `application/json` | تثبيت واعتماد الملف بعد انتهاء رفعه المباشر |
| `/api/media/{id}/url` | `GET` | - | الحصول على رابط تحميل مؤقت موقع وآمن للملف |
| `/api/media/{id}/download` | `GET` | - | تحميل الملف عبر السيرفر مباشرة |

---

### 📄 المستندات والمخططات (`/api/documents` & `/api/drawings`):
| المسار | الطريقة | الوصف |
| :--- | :--- | :--- |
| `/api/documents` | `GET` | جلب المستندات مع إمكانية الفلترة بحسب المشروع والتصنيف |
| `/api/documents/{id}` | `GET` | تفاصيل المستند وسجل إصداراته الكامل |
| `/api/documents/{id}/versions` | `POST` | رفع إصدار جديد لمستند موجود |
| `/api/drawings` | `GET` | جلب المخططات الهندسية للمشروع |
| `/api/drawings/{id}` | `GET` | تفاصيل المخطط وطبقات الـ CAD |

---

### 🔔 الإشعارات وسجل العمليات (`/api/notifications` & `/api/audit`):
| المسار | الطريقة | الوصف |
| :--- | :--- | :--- |
| `/api/notifications` | `GET` | جلب إشعارات المستخدم وقوائم غير المقروء |
| `/api/notifications/{id}/read` | `POST` | تعليم الإشعار كمقروء |
| `/api/notifications/read-all` | `POST` | تعليم كافة الإشعارات كمقروءة |
| `/api/notifications/device-token` | `POST` | تسجيل FCM Device Token لاستلام الإشعارات الخارجية |
| `/api/audit` | `GET` | سجل حركات النظام وعمليات المستخدمين (Admin) |

---

## 6. أحداث الاتصال اللحظي SignalR (WebSocket Events)

يتم الاتصال عبر الـ Hub الموحد:
`https://mtiapi.runasp.net/hubs/project`

يجب إرفاق توكن الدخول عبر الـ Query String أو Authorization Header:
`?access_token=<JWT_TOKEN>`

### أ. الأحداث التي يستمع إليها العميل (Server-to-Client Events):
1. **أحداث الشات اللحظي:**
   - `ReceiveMessage`: استلام رسالة شات جديدة في المحادثة.
   - `MessageDelivered`: إشعار بوصول رسالة للطرف الآخر.
   - `MessageRead`: إشعار بقراءة الطرف الآخر للرسالة.
   - `ReactionAdded` / `ReactionRemoved`: تحديث التفاعلات على الرسائل.
   - `UserTyping`: إشعار بأن الطرف الآخر يقوم بالكتابة حالياً.
   - `ConversationCreated`: إشعار بإنشاء محادثة جديدة.
2. **أحداث التواجد (Presence):**
   - `UserOnline`: إشعار بأن مستخدماً أصبح متاحاً الآن.
   - `UserOffline`: إشعار بمغادرة مستخدم مع إرسال آخر ظهور (`lastSeen`).
3. **أحداث العمليات والمشاريع والمهام:**
   - `TaskCreated` / `TaskUpdated` / `TaskDeleted`: تحديث فوري لقائمة المهام.
   - `ProjectCreated` / `ProjectUpdated`: تحديث فوري للمشاريع.
   - `SiteCreated` / `SiteUpdated`: تحديث فوري للمواقع الميدانية.
   - `ReportSubmitted` / `ReportReviewed`: إشعار لحظي للمدير باعتماد أو رفع تقرير يومي.
   - `NotificationReceived`: إشعار فوري جديد منبثق للمستخدم.

---

## 7. دليل رفع ومعالجة الوسائط وسحابة Backblaze B2

### أ. طريقة الرفع المباشر الأكثر بساطة وكفاءة في Flutter:
```dart
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

Future<String?> uploadMediaFile({
  required XFile file,
  required String entityType, // "DailySiteReport", "ChatMessage", "Document", "Drawing"
  String? projectId,
  String? siteId,
  required String userToken,
}) async {
  final dio = Dio();
  final formData = FormData.fromMap({
    'file': await MultipartFile.fromFile(
      file.path,
      filename: file.name,
    ),
    'entityType': entityType,
    if (projectId != null) 'projectId': projectId,
    if (siteId != null) 'siteId': siteId,
  });

  final response = await dio.post(
    'https://mtiapi.runasp.net/api/media/upload',
    data: formData,
    options: Options(headers: {
      'Authorization': 'Bearer $userToken',
    }),
  );

  if (response.statusCode == 200) {
    // يعيد الـ ID الخاص بالملف لربطه بالتقرير أو الرسالة
    return response.data['id'];
  }
  return null;
}
```

---

## 8. توصيات بناء تطبيق Flutter Web الاحترافي (State Management & Architecture)

لضمان تقديم أداء يضاهي منصة الويب الحالية:
1. **معمارية إدارة الحالة (State Management):**
   - يوصى باستخدام `flutter_bloc` أو `flutter_riverpod` للفصل التام بين واجهة المستخدم (UI) والبيانات (Data/Domain).
2. **التصميم المتجاوب (Responsive Web Layouts):**
   - استخدم `LayoutBuilder` أو مكتبة `responsive_builder` للتبديل السلس بين:
     - **شاشات الديسكتوب واللابتوب:** عرض القائمة الجانبية الثابتة (Sidebar) مع شاشات ثنائية الأعمدة (Master-Detail View).
     - **شاشات التابلت والموبايل:** استخدام Navigation Drawer سفلي أو جانبي قابل للطي.
3. **التوجيه والروابط (Web Routing):**
   - استخدم حزمة `go_router` لدعم مسارات الويب الحقيقية في المتصفح (مثل `/projects`, `/tasks`, `/chat/conv_123`) لتمكين زر الرجوع وتحديث الصفحة دون فقدان المسار.
4. **دعم اللغة العربية والإنجليزية (Localization):**
   - ضبط اتجاه النصوص `Directionality` ديناميكياً (`TextDirection.rtl` للعربية و `TextDirection.ltr` للإنجليزية).
5. **التعامل مع ملفات المخططات والصور الكبيرة:**
   - استخدم `cached_network_image` للصور و `syncfusion_flutter_pdfviewer` لمعاينة ملفات الـ PDF والمستندات الهندسية مباشرة داخل متصفح الويب.

================================================================================
**هذه الوثيقة جاهزة ومعتمدة ومرجعية شاملة لأي مطور فلاتر لبناء التطبيق بالكامل.**
================================================================================
