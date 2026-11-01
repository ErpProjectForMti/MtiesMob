# 📘 MTI Enterprise Solutions - المرجع الهندسي الشامل للمنظومة المتكاملة
## (Backend API · Next.js Web Platform · Flutter Web & Mobile Application)

> **وثيقة المواصفات الفنية الشاملة، معمارية الباك أند، بنية قاعدة البيانات الكاملة، توثيق مسارات الـ API بالـ DTOs، إعدادات السحابة وSignalR وFirebase، ودليل بناء تطبيق الفلاتر للويب والموبايل.**

---

* **الإصدار:** 2.0 (Master Unified Edition) - نوفمبر 2026
* **المستودع الرئيسي (GitHub):** [ahmedmahmoud951/MTICompant](https://github.com/ahmedmahmoud951/MTICompant.git)
* **سيرفر الـ API الحي (Production):** `https://mtiapi.runasp.net`
* **منصة الويب الحالية للمطابقة والمعاينة:** `https://mticompany.runasp.net`
* **بوابة الاتصال اللحظي (SignalR WebSocket Hub):** `https://mtiapi.runasp.net/hubs/project`
* **سحابة تخزين الملفات (Backblaze B2 S3):** باكت `MTIGroup` على النطاق `https://s3.us-east-005.backblazeb2.com`
* **مشروع Firebase للإشعارات (FCM):** `mties-436e6`

---

## 📑 فهرس المحتويات الشامل

1. [المنظومة الثلاثية المتكاملة (The Triad Ecosystem)](#1-المنظومة-الثلاثية-المتكاملة-the-triad-ecosystem)
2. [معمارية الباك أند والبنية التحتية (ASP.NET Core 8 Backend Architecture)](#2-معمارية-الباك-أند-والبنية-التحتية-aspnet-core-8-backend-architecture)
   - [2.1 طبقات الحل الهندسية (Clean Architecture Structure)](#21-طبقات-الحل-الهندسية-clean-architecture-structure)
   - [2.2 دورة حياة الطلب والـ Middleware Pipeline](#22-دورة-حياة-الطلب-والـ-middleware-pipeline)
   - [2.3 نظام المصادقة، الأمان، وسياسات الـ CORS](#23-نظام-المصادقة-الأمان-وسياسات-الـ-cors)
   - [2.4 الخدمات الخلفية المستمرة (Hosted Services) ونمط الـ Outbox](#24-الخدمات-الخلفية-المستمرة-hosted-services-ونمط-الـ-outbox)
3. [مخطط قاعدة البيانات والكيانات بالكامل (Database Schema & 70+ Entities)](#3-مخطط-قاعدة-البيانات-والكيانات-بالكامل-database-schema--70-entities)
   - [3.1 جداول الهوية والأمان والصلاحيات والأجهزة](#31-جداول-الهوية-والأمان-والصلاحيات-والأجهزة)
   - [3.2 جداول المشاريع والمواقع والميدان](#32-جداول-المشاريع-والمواقع-والميدان)
   - [3.3 جداول المعالم والمهام والجدول الزمني](#33-جداول-المعالم-والمهام-والجدول-الزمني)
   - [3.4 جداول التقارير اليومية والعمليات الميدانية](#34-جداول-التقارير-اليومية-والعمليات-الميدانية)
   - [3.5 جداول المستندات والمخططات الهندسية والمكتب الفني](#35-جداول-المستندات-والمخططات-الهندسية-والمكتب-الفني)
   - [3.6 جداول المواد والمستودعات وأصول الشركة والمحاسبة](#36-جداول-المواد-والمستودعات-وأصول-الشركة-والمحاسبة)
   - [3.7 جداول الشات والمحادثات والإشعارات والتخزين السحابي](#37-جداول-الشات-والمحادثات-والإشعارات-والتخزين-السحابي)
   - [3.8 جداول الهيكل التنظيمي وفرق العمل ومصفوفة RACI](#38-جداول-الهيكل-التنظيمي-وفرق-العمل-ومصفوفة-raci)
   - [3.9 الحسابات الافتراضية وبيانات التهيئة الأولية (Seeded Data & Master Data)](#39-الحسابات-الافتراضية-وبيانات-التهيئة-الأولية-seeded-data--master-data)
4. [توثيق الـ 30 Controller ونقاط النهاية بالـ DTOs الكاملة](#4-توثيق-الـ-30-controller-ونقاط-النهاية-بالـ-dtos-الكاملة)
5. [سحابة التخزين Backblaze B2 ومعالجة الملفات والـ CAD](#5-سحابة-التخزين-backblaze-b2-ومعالجة-الملفات-والـ-cad)
6. [نظام الإشعارات اللحظية Firebase Cloud Messaging (FCM)](#6-نظام-الإشعارات-اللحظية-firebase-cloud-messaging-fcm)
7. [بوابة الاتصال اللحظي SignalR WebSockets](#7-بوابة-الاتصال-اللحظي-signalr-websockets)
8. [منصة الويب الحالية (Next.js 14) وتشريح واجهاتها](#8-منصة-الويب-الحالية-nextjs-14-وتشريح-واجهاتها)
9. [الدليل الهندسي الكامل لصديقك مطور الفلاتر (Flutter Blueprint)](#9-الدليل-الهندسي-الكامل-لصديقك-مطور-الفلاتر-flutter-blueprint)
   - [9.1 المعمارية وهيكل المشروع الموصى به](#91-المعمارية-وهيكل-المشروع-الموصى-به)
   - [9.2 إعداد الـ Dio Client وإدارة التوكن التلقائية](#92-إعداد-الـ-dio-client-وإدارة-التوكن-التلقائية)
   - [9.3 كود اتصال ومزامنة الـ SignalR في الفلاتر](#93-كود-اتصال-ومزامنة-الـ-signalr-في-الفلاتر)
   - [9.4 كود تسجيل واستقبال إشعارات FCM الخارجية](#94-كود-تسجيل-واستقبال-إشعارات-fcm-الخارجية)
   - [9.5 كود رفع الوسائط والصور الميدانية مباشرة للسحابة](#95-كود-رفع-الوسائط-والصور-الميدانية-مباشرة-للسحابة)
   - [9.6 التصميم المتجاوب للويب (Responsive Web UX) وعرض المخططات](#96-التصميم-المتجاوب-للويب-responsive-web-ux-وعرض-المخططات)
   - [9.7 خطة ومراحل التنفيذ المقترحة للمطور](#97-خطة-ومراحل-التنفيذ-المقترحة-للمطور)
10. [منظومة تخطيط موارد المؤسسة الميدانية الشاملة (Enterprise ERP Upgrade - V3.0)](#10-منظومة-تخطيط-موارد-المؤسسة-الميدانية-الشاملة-enterprise-erp-upgrade---v30)
    - [10.1 سياسة إنشاء المستخدمين والمصادقة متعددة المعرّفات (Multi-Identifier Auth)](#101-سياسة-إنشاء-المستخدمين-والمصادقة-متعددة-المعرفات-multi-identifier-auth)
    - [10.2 استعادة كلمة المرور عبر كود واتساب (WhatsApp OTP via Authevo)](#102-استعادة-كلمة-المرور-عبر-كود-واتساب-whatsapp-otp-via-authevo)
    - [10.3 الأداور ونطاقات التحقق خماسية الأبعاد (5D Authorization Scopes)](#103-الأداور-ونطاقات-التحقق-خماسية-الأبعاد-5d-authorization-scopes)
    - [10.4 التقارير اليومية الميدانية بنمط المستندات والوسائط أولاً (Media-First Daily Reports)](#104-التقارير-اليومية-الميدانية-بنمط-المستندات-والوسائط-أولا-media-first-daily-reports)
    - [10.5 جلسات العمل الميدانية (Work Sessions)](#105-جلسات-العمل-الميدانية-work-sessions)
    - [10.6 منظومة الحضور والانصراف (Attendance Management)](#106-منظومة-الحضور-والانصراف-attendance-management)
    - [10.7 منظومة الوقت الإضافي (Overtime Management)](#107-منظومة-الوقت-الإضافي-overtime-management)
    - [10.8 المنظومة المالية ومصروفات المواقع (ERP Accounting & Expenses)](#108-المنظومة-المالية-ومصروفات-المواقع-erp-accounting--expenses)
    - [10.9 بوابة العملاء المعزولة (Customer Portal & Isolation)](#109-بوابة-العملاء-المعزولة-customer-portal--isolation)
    - [10.10 منظومة التذاكر والدعم الفني للمشاريع الأمنية (Enterprise Ticketing)](#1010-منظومة-التذاكر-والدعم-الفني-للمشاريع-الأمنية-enterprise-ticketing)
    - [10.11 قنوات ومجموعات SignalR المؤسسية (ERP Real-Time Groups)](#1011-قنوات-ومجموعات-signalr-المؤسسية-erp-real-time-groups)

---

## 1. المنظومة الثلاثية المتكاملة (The Triad Ecosystem)

تم بناء منظومة **MTI Engineering Solutions** لتعمل كبيئة واحدة متناغمة تعتمد على قاعدة بيانات مركزية وسحابة واحدة، تخدم ثلاث واجهات تكاملية:

```
                           ┌─────────────────────────────────────────────────────────┐
                           │               Microsoft SQL Server Enterprise           │
                           │                    (RunASP Cloud Database)              │
                           └────────────────────────────┬────────────────────────────┘
                                                        │
                                                        ▼
                           ┌─────────────────────────────────────────────────────────┐
                           │          MTI.ProjectManagement.Api (ASP.NET Core 8)     │
                           │  - JWT Bearer Authentication & 36+ Granular Permissions │
                           │  - SignalR Real-Time Gateway (/hubs/project)            │
                           │  - Backblaze B2 S3 Storage Engine (Bucket: MTIGroup)    │
                           │  - Firebase FCM Admin Push Engine (mties-436e6)         │
                           └───────────────┬─────────────────────────┬───────────────┘
                                           │                         │
                 HTTPS REST & WSS SignalR  │                         │  HTTPS REST & WSS SignalR
                                           ▼                         ▼
┌──────────────────────────────────────────────────┐   ┌──────────────────────────────────────────────────┐
│             الويب الحالي (Next.js 14)             │   │            تطبيق الفلاتر (Flutter Web & Mobile)   │
│   - لوحة قيادة الإدارة والمكتب الفني والحسابات   │   │   - تطبيق المهندسين الميدانيين والإدارة المتنقلة │
│   - مراجعة واعتماد التقارير والمستندات والمخططات │   │   - رفع التقارير اليومية وتصوير المواقع بالكاميرا│
│   - شات لحظي ومتابعة الأنشطة وسجلات الرقابة      │   │   - شات فوري، مهام كانبان، وإشعارات FCM خارجية   │
└──────────────────────────────────────────────────┘   └──────────────────────────────────────────────────┘
```

### 🔗 روابط وبيانات الاتصال المركزية:
* **Production API Base URL:** `https://mtiapi.runasp.net`
* **Production Web Platform:** `https://mticompany.runasp.net`
* **Swagger Documentation:** `https://mtiapi.runasp.net/swagger`
* **SignalR WebSocket Hub:** `https://mtiapi.runasp.net/hubs/project`
* **Health Check Endpoint:** `https://mtiapi.runasp.net/health`
* **Backblaze S3 Service URL:** `https://s3.us-east-005.backblazeb2.com`
* **Backblaze Download URL:** `https://f005.backblazeb2.com`
* **Backblaze Bucket Name:** `MTIGroup`
* **Backblaze Key ID:** `0056700c40b7b100000000002`

---

## 2. معمارية الباك أند والبنية التحتية (ASP.NET Core 8 Backend Architecture)

### 2.1 طبقات الحل الهندسية (Clean Architecture Structure)
يتكون المشروع من أربعة مشاريع (Projects) مبنية وفق نمط **Clean Architecture**:
1. **`MTI.ProjectManagement.Domain`**:
   - يحتوي على الكيانات النقية (`Entities`)، الأنواع المعددة (`Enums`)، كائنات القيمة (`Value Objects`)، والأحداث الأساسية دون أي اعتماديات خارجية على مكتبات أو قواعد بيانات.
2. **`MTI.ProjectManagement.Application`**:
   - يحتوي على عقود الخدمات (`Contracts/Interfaces`)، نماذج نقل البيانات (`DTOs`)، ثوابت الصلاحيات (`Permissions`)، قواعد التحقق من العمليات، وخدمات الترخيص والحماية.
3. **`MTI.ProjectManagement.Infrastructure`**:
   - يحوي التنفيذ الفعلي للعقود:
     - `Persistence/AppDbContext.cs`: سياق EF Core الذي يضم أكثر من 70 DbSet وقواعد الربط وفهارس الأداء.
     - `Persistence/DatabaseSeeder.cs`: بذر الأدوار، الصلاحيات، المستخدمين الافتراضيين، والمشاريع التجريبية.
     - `Services/BackblazeB2StorageService.cs`: الربط مع سحابة B2 باستخدام `AWSSDK.S3`.
     - `Services/FirebasePushNotificationService.cs`: إرسال إشعارات الـ FCM للهواتف والويب.
     - `SignalR/ProjectHub.cs`: خادم الـ WebSockets وإدارة المجموعات وغرف المحادثات وتواجد المستخدمين.
4. **`MTI.ProjectManagement.Api`**:
   - طبقة العرض والـ Controllers الـ 30، إعدادات الـ Middleware، إعدادات `Program.cs`، توثيق الـ Swagger، وخدمات الخلفية `IHostedService`.

---

### 2.2 دورة حياة الطلب والـ Middleware Pipeline
تتتابع العمليات داخل الباك أند بالترتيب التالي داخل `Program.cs`:
1. **SecurityHeadersMiddleware**: حقن ترويسات الأمان (X-Frame-Options, X-Content-Type-Options, Content Security Policy).
2. **ExceptionHandlingMiddleware**: التقاط أي استثناء غير معالج وإرجاع استجابة JSON موحدة:
   ```json
   {
     "error": "وصف الخطأ باللغة المناسبة",
     "statusCode": 500,
     "traceId": "00-123456789..."
   }
   ```
3. **StaticFiles**: لخدمة ملفات الشعار والملفات العامة في `wwwroot`.
4. **Swagger & SwaggerUI**: متاح في مسار `/swagger` مع حقل إدخال توكن الـ JWT (`Bearer <token>`).
5. **SignalR Browser Inspector**: فحص ذكي للمسارات `/hubs/*` في حال فتحها من المتصفح عبر طلب GET مباشر، حيث يعيد JSON يوضح حالة الـ Hub والأحداث المدعومة بدلاً من ظهور خطأ 401.
6. **CORS Pipeline**: تطبيق سياسات السماح للمتصفحات وتطبيقات الفلاتر.
7. **Authentication & Authorization**: التحقق من صحة توكن الـ JWT واستخراج الصلاحيات.
8. **Controllers & SignalR Hubs**: توجيه الطلبات إلى الـ Endpoints والـ WebSockets.

#### حدود حجم الملفات (Request Size Limits):
تم رفع الحد الأقصى لجسم الطلب إلى **100 ميجابايت (104,857,600 Bytes)** على مستوى Kestrel و FormOptions و IIS لتوفير رفع سلس لملفات المخططات الهندسية CAD الكبيرة والمستندات ذات الدقة العالية والصور المتعددة.

---

### 2.3 نظام المصادقة، الأمان، وسياسات الـ CORS

#### أ. آلية توكن الـ JWT وإصلاحه للويب والفلاتر:
* **مفتاح التشفير (Secret Key):** محمي ومخزن في المتغيرات البيئية أو ملف الإعدادات.
* **صلاحية الـ Access Token:** 120 دقيقة (2 Hours).
* **صلاحية الـ Refresh Token:** 7 أيام، ويتم حفظه في جدول `RefreshTokens` مشفراً ومربوطاً بـ Device/IP.
* **توافق الـ Claims مع معايير JWT:**
  - يتم ضبط `MapInboundClaims = false` في الـ JwtBearer لمنع تشويه أسماء الـ Claims.
  - يقوم السيرفر بنسخ `sub` إلى `ClaimTypes.NameIdentifier` تلقائياً لضمان قراءة معرّف المستخدم بدقة في كافة الـ Controllers وداخل الـ Hub.
* **دعم SignalR WebSocket Authentication:**
  - نظراً لأن بروتوكول الـ WebSocket في المتصفحات لا يدعم إرسال ترويسات مخصصة (Custom Headers) أثناء المصافحة الأولى (Handshake)، فإن الـ Middleware يستخرج التوكن تلقائياً من الـ Query String:
    `options.Events.OnMessageReceived = context => { if (context.Request.Path.StartsWithSegments("/hubs")) context.Token = context.Request.Query["access_token"]; }`

#### ب. سياسة الـ CORS:
يسمح السيرفر بالاتصال من المصادر التالية مع دعم الـ Credentials (`AllowCredentials`):
- `https://mticompany.runasp.net` (منصة الويب الحالية)
- `https://mtiapi.runasp.net`
- منافذ التطوير المحلي: `http://localhost:3000`, `http://localhost:3001`, `http://localhost:5000`, `http://localhost:5173`, `http://localhost:8080`, `http://localhost:4200`.
- أي تطبيق موبايل فلاتر أو تطبيق محلي (Loopback / Localhost).

---

### 2.4 الخدمات الخلفية المستمرة (Hosted Services) ونمط الـ Outbox

1. **`NotificationSchedulerHostedService`**:
   - يعمل في الخلفية دورياً لفحص المهام التي اقترب موعد تسليمها (`TaskDueSoon`) أو التي تجاوزت موعدها المحدد (`TaskOverdue`) وتنبيهات انتهاء فترات الضمان (`WarrantyExpiring`) وإرسال إشعارات FCM فورية للمهندسين ومديري المشاريع.
2. **`BackgroundMaintenanceHostedService`**:
   - يقوم بتحرير أقفال المستندات التي تجاوزت نافذة التعديل (24 ساعة) تلقائياً لمنع أي تلاعب.
   - تنظيف الملفات المؤقتة غير المكتملة في الرفع وفحص سلامة التخزين في سحابة Backblaze B2.
3. **نمط الـ Transactional Outbox Pattern (`OutboxMessage` / `OutboxDispatcher`)**:
   - عند إنشاء أي حدث حرج (إشعار جديد، تغيير حالة تقرير، رسالة شات)، يتم حفظ الحدث أولاً في جدول `OutboxMessages` كجزء من نفس الـ Database Transaction، ثم يقوم مرسل الـ Outbox ببثه لحظياً عبر SignalR و Firebase FCM لضمان عدم ضياع أي تنبيه حتى لو انقطع الاتصال الخارجي لحظياً.

---

## 3. مخطط قاعدة البيانات والكيانات بالكامل (Database Schema & 70+ Entities)

تم تصميم قاعدة البيانات على Microsoft SQL Server وتضم أكثر من 70 جدولاً متكاملاً:

### 3.1 جداول الهوية والأمان والصلاحيات والأجهزة
1. **`Users`**: جدول المستخدمين المركزي.
   - `Id` (Guid, PK), `Email` (nvarchar 256), `PasswordHash` (nvarchar max), `FirstName` (nvarchar 100), `LastName` (nvarchar 100), `PhoneNumber` (nvarchar 50), `JobTitle` (nvarchar 150), `IsActive` (bit), `IsDeleted` (bit), `CreatedAt` (datetime2), `LastLoginAt` (datetime2).
2. **`Roles`**: الأدوار الوظيفية في المنظومة.
   - `Id` (Guid, PK), `Name` (nvarchar 100), `Description` (nvarchar 500), `IsSystemRole` (bit), `CreatedAt` (datetime2).
3. **`Permissions`**: الصلاحيات التفصيلية الدقيقة (36+ صلاحية).
   - `Id` (Guid, PK), `Code` (nvarchar 100, Unique Index), `Name` (nvarchar 150), `Module` (nvarchar 100), `Description` (nvarchar 500).
4. **`UserRoles`**: الربط متعدد-إلى-متعدد بين المستخدمين والأدوار (`UserId`, `RoleId`).
5. **`RolePermissions`**: ربط الصلاحيات بالأدوار (`RoleId`, `PermissionId`).
6. **`RefreshTokens`**: توكنات تجديد الجلسة (`Id`, `UserId`, `Token`, `ExpiresAt`, `IsRevoked`, `ReplacedByToken`, `CreatedByIp`).
7. **`UserDevices`**: تسجيل أجهزة الهواتف والويب لاستقبال إشعارات FCM.
   - `Id` (Guid, PK), `UserId` (Guid, FK Users), `DeviceToken` (nvarchar 500, Unique Index), `Platform` (nvarchar 50: `Android`/`iOS`/`Web`), `DeviceName` (nvarchar 200), `IsActive` (bit), `LastSeenAt` (datetime2), `CreatedAt` (datetime2).
8. **`SystemSettings`**: إعدادات النظام العامة (`Category`, `Key`, `Value`, `DataType`, `Description`).
9. **`AuditLogs`**: سجل الرقابة والتدقيق لكل العمليات الحساسة في المنظومة (`Id`, `UserId`, `Action`, `EntityType`, `EntityId`, `OldValues`, `NewValues`, `IpAddress`, `Timestamp`).

---

### 3.2 جداول المشاريع والمواقع والميدان
10. **`Projects`**: المشاريع الهندسية.
    - `Id` (Guid, PK), `Code` (nvarchar 50, Unique), `Name` (nvarchar 250), `Description` (nvarchar max), `ClientName` (nvarchar 250), `Status` (Enum: `Planning`, `Active`, `OnHold`, `Completed`, `Cancelled`), `Type` (Enum: `GeneralEngineering`, `Infrastructure`, `Integration`, `Maintenance`), `ProgressPercentage` (decimal 5,2), `StartDate` (datetime2), `EndDate` (datetime2), `CoverImageUrl` (nvarchar max), `CreatedAt` (datetime2).
11. **`Sites`**: المواقع الميدانية التابعة للمشروع.
    - `Id` (Guid, PK), `ProjectId` (Guid, FK Projects), `Code` (nvarchar 50), `Name` (nvarchar 250), `Description` (nvarchar max), `Address` (nvarchar 500), `Latitude` (decimal 18,10), `Longitude` (decimal 18,10), `Status` (Enum: `Pending`, `Active`, `Suspended`, `Closed`), `CreatedAt` (datetime2).
12. **`SiteAssignments`**: تعيين المهندسين للمواقع.
    - `Id` (Guid, PK), `SiteId` (Guid, FK Sites), `UserId` (Guid, FK Users), `Role` (nvarchar 100), `IsPrimary` (bit), `AssignedAt` (datetime2).
13. **`ProjectMembers`**: أعضاء فريق المشروع (`ProjectId`, `UserId`, `Role`, `JoinedAt`).
14. **`SiteMembers`**: أعضاء المواقع (`SiteId`, `UserId`, `Role`, `JoinedAt`).
15. **`EngineerProfiles`**: الملف المهني للمهندسين (`UserId`, `Specialization`, `LicenseNumber`, `Bio`).

---

### 3.3 جداول المعالم والمهام والجدول الزمني
16. **`ProjectMilestones`**: المعالم الرئيسية للمشروع والجدول الزمني.
    - `Id` (Guid, PK), `ProjectId` (Guid, FK), `SiteId` (Guid, Nullable), `Title` (nvarchar 250), `Description` (nvarchar max), `DueDate` (datetime2), `CompletionPercentage` (decimal), `Status` (Enum: `Pending`, `InProgress`, `Completed`, `Delayed`), `WeightPercentage` (decimal).
17. **`ProjectMilestoneDependencies`**: التبعيات بين المعالم (`MilestoneId`, `DependsOnMilestoneId`, `DependencyType`).
18. **`Tasks` (TaskItems)**: جدول المهام والتكليفات.
    - `Id` (Guid, PK), `ProjectId` (Guid, FK), `SiteId` (Guid, Nullable), `MilestoneId` (Guid, Nullable), `Title` (nvarchar 250), `Description` (nvarchar max), `Priority` (Enum: `Low`, `Medium`, `High`, `Urgent`, `Critical`), `Status` (Enum: `Pending`, `InProgress`, `Review`, `Completed`, `Cancelled`), `ProgressPercentage` (decimal), `StartAt` (datetime2), `DueAt` (datetime2), `CompletedAt` (datetime2), `AssignedToUserId` (Guid, Nullable), `AssignedToTeamId` (Guid, Nullable), `CreatedBy` (Guid).
19. **`TaskComments`**: التعليقات والملاحظات على المهام (`Id`, `TaskId`, `AuthorUserId`, `Content`, `CreatedAt`).
20. **`TaskAttachments`**: مرفقات المهام (`Id`, `TaskId`, `MediaFileId`, `CreatedAt`).
21. **`TaskStatusHistories`**: سجل التغيير في حالات المهام ونسب إنجازها.

---

### 3.4 جداول التقارير اليومية والعمليات الميدانية
22. **`DailySiteReports`**: التقارير اليومية الشاملة المرفوعة من الميدان.
    - `Id` (Guid, PK), `ProjectId` (Guid, FK), `SiteId` (Guid, FK), `ReportDate` (datetime2), `EngineerUserId` (Guid, FK), `Weather` (nvarchar 100), `WorkersCount` (int), `Manpower` (nvarchar max), `WorkCompleted` (nvarchar max), `WorkInProgress` (nvarchar max), `Problems` (nvarchar max), `Delays` (nvarchar max), `MaterialsReceived` (nvarchar max), `MaterialsUsed` (nvarchar max), `Equipment` (nvarchar max), `SafetyNotes` (nvarchar max), `TomorrowPlan` (nvarchar max), `Status` (Enum: `Draft`, `Submitted`, `Reviewed`, `Approved`, `Rejected`), `RevisionNumber` (int), `IsImmutable` (bit), `CreatedAt` (datetime2), `ReviewedAt` (datetime2), `ReviewedByUserId` (Guid), `ReviewNotes` (nvarchar max).
23. **`DailyReportAttachments`**: مرفقات وصور وفيديوهات التقارير اليومية (`Id`, `DailySiteReportId`, `MediaFileId`, `Caption`, `CreatedAt`).
24. **`SiteOperations`**: العمليات الميدانية النوعية (صب خرسانة، حفر، توريد) (`Id`, `ProjectId`, `SiteId`, `OperationType`, `Title`, `Description`, `Status`, `Priority`, `Progress`, `StartDate`, `DueDate`).
25. **`OperationWorkLogs`**: سجل ساعات العمل التفصيلي للعملية (`OperationId`, `UserId`, `Description`, `Hours`).
26. **`OperationPhotos`**: صور توثيق العملية الميدانية المربوطة بسحابة B2.

---

### 3.5 جداول المستندات والمخططات الهندسية والمكتب الفني
27. **`Documents`**: سجل المستندات الهندسية المحصنة.
    - `Id` (Guid, PK), `ProjectId` (Guid, FK), `SiteId` (Guid, Nullable), `DocumentTypeId` (Guid, FK), `Title` (nvarchar 250), `Code` (nvarchar 100), `Category` (Enum: `SiteDocuments`, `TechnicalOffice`, `Accounting`, `Drawings`, `General`), `IsLocked` (bit), `EditableUntil` (datetime2), `CreatedAt` (datetime2).
28. **`DocumentVersions`**: إصدارات المستندات (`Id`, `DocumentId`, `VersionNumber`, `MediaFileId`, `UploadedBy`, `UploadedAt`, `Status`, `ChangeReason`).
29. **`DocumentTypes`**: تصنيفات المستندات (`Id`, `Code`, `NameAr`, `NameEn`, `Description`).
30. **`DocumentApprovals`**: سجل اعتمادات ومراجعات المستندات من المكتب الفني والإدارة.
31. **`Drawings`**: المخططات الهندسية.
    - `Id` (Guid, PK), `ProjectId` (Guid, FK), `SiteId` (Guid, Nullable), `DrawingNumber` (nvarchar 100), `Title` (nvarchar 250), `Discipline` (Enum: `Architectural`, `Structural`, `Mechanical`, `Electrical`, `Plumbing`, `Civil`), `CurrentRevision` (nvarchar 20).
32. **`DrawingRevisions`**: مراجعات وإصدارات المخططات وملفات الـ CAD/PDF المرفوعة في سحابة B2.
33. **`BoqItems`**: بنود جداول الكميات والمواصفات المعتمدة وأسعار البنود.
34. **`TechnicalOffers`**: العروض والمواصفات الفنية المعتمدة.
35. **`CommercialOffers`**: العروض التجارية وجداول التكاليف.

---

### 3.6 جداول المواد والمستودعات وأصول الشركة والمحاسبة
36. **`Materials`**: دليل المواد والمخزون ومواصفاتها القياسية.
37. **`SiteMaterialRequests`**: طلبات التوريد الميدانية من المهندسين.
38. **`SiteMaterialRequestItems`**: بنود المواد المطلوبة والكميات المصروفة والمتبقية.
39. **`CompanyAssets`**: الآليات والمعدات الثقيلة وأجهزة المساحة وتواريخ صيانتها الدورية وموقع تواجدها.
40. **`ProjectInvoices`**: فواتير ومستخلصات المشاريع، قيمتها، الضرائب، وحالة السداد.

---

### 3.7 جداول الشات والمحادثات والإشعارات والتخزين السحابي
41. **`Conversations`**: قنوات وغرف المحادثة.
    - `Id` (Guid, PK), `Title` (nvarchar 250, Nullable), `IsGroup` (bit), `Type` (`Direct`, `Project`, `Site`, `CustomGroup`), `ProjectId` (Guid, Nullable), `SiteId` (Guid, Nullable), `DirectConversationKey` (nvarchar 150, يضمن عدم تكرار المحادثات الثنائية بين نفس المستخدمين), `CreatedBy` (Guid), `CreatedAt` (datetime2).
42. **`ConversationMembers`**: أعضاء المحادثة وحالة التواجد وعدد الرسائل غير المقروءة.
43. **`Messages`**: رسائل الشات.
    - `Id` (Guid, PK), `ConversationId` (Guid, FK), `SenderUserId` (Guid, FK), `Content` (nvarchar max), `MessageType` (Enum: `Text`, `Image`, `Voice`, `Video`, `Document`), `ReplyToMessageId` (Guid, Nullable), `ClientMessageId` (nvarchar 100, لمنع تكرار الرسائل أثناء ضعف الاتصال), `IsEdited` (bit), `CreatedAt` (datetime2).
44. **`MessageAttachments`**: ملفات وسائط الرسالة المربوطة بسحابة B2.
45. **`MessageReactions`**: تفاعلات الإيموجي على الرسائل (`MessageId`, `UserId`, `Reaction`, `ReactedAt`).
46. **`MessageReadStates`**: سجل قراءة الرسائل وتاريخ القراءة.
47. **`MessageReceipts`**: تأكيد وصول الرسائل لأجهزة الهواتف والويب (علامتي الصح).
48. **`Notifications`**: جدول الإشعارات المركزي.
    - `Id` (Guid, PK), `UserId` (Guid, FK), `Title` (nvarchar 250), `Body` (nvarchar max), `Type` (Enum: `TaskAssigned`, `TaskDueSoon`, `TaskOverdue`, `ReportSubmitted`, `ReportApproved`, `ChatMessage`, etc.), `EntityType` (nvarchar 100), `EntityId` (nvarchar 100), `IsRead` (bit), `CreatedAt` (datetime2), `ReadAt` (datetime2), `DataJson` (بيانات التوجيه المباشر في التطبيق).
49. **`MediaFiles`**: السجل المركزي لجميع الملفات المخزنة في سحابة Backblaze B2.
    - `Id` (Guid, PK), `OwnerUserId` (Guid, FK), `StorageProvider` (`BackblazeB2`), `BucketName` (`MTIGroup`), `ObjectKey` (nvarchar 500), `OriginalFileName` (nvarchar 255), `StoredFileName` (nvarchar 255), `ContentType` (nvarchar 150), `MediaType` (Enum: `Image`, `Video`, `Audio`, `Document`, `DataSheet`, `Other`), `FileSize` (bigint), `Checksum` (nvarchar 128), `Status` (nvarchar 50), `CreatedAt` (datetime2).

---

### 3.8 جداول الهيكل التنظيمي وفرق العمل ومصفوفة RACI
50. **`Departments`**: الأقسام والإدارات بالشركة (`Id`, `Code`, `Name`, `NameAr`, `NameEn`, `ManagerUserId`, `ParentDepartmentId`).
51. **`Teams`**: فرق العمل المتخصصة ومديرو الفرق.
52. **`TeamMembers`**: أعضاء كل فريق.
53. **`ResourceResponsibilities`**: مصفوفة RACI لتوزيع المسؤوليات في كل مرحلة.
54. **`MasterDataItems`**: الأكواد والبيانات المرجعية للنظام (أنواع المشاريع، وحدات القياس، تصنيفات البنود).

---

### 3.9 الحسابات الافتراضية وبيانات التهيئة الأولية (Seeded Data & Master Data)

تحتوي قاعدة البيانات على حسابات افتراضية مجهزة مسبقاً بكامل الصلاحيات لاختبار جميع السيناريوهات في الويب والفلاتر:

| البريد الإلكتروني (Email) | كلمة المرور (Password) | الدور (Role) | الصلاحيات والوظيفة |
| :--- | :--- | :--- | :--- |
| `admin` أو `admin@mti.com` | `admin` | **SuperAdmin / Admin** | تحكم كامل في كل موديولات النظام، المستخدمين، والمشاريع |
| `pm@mti.com` | `Pm@MTI2026!` | **ProjectManager** | إدارة المشاريع، المواقع، التكليفات، واعتماد التقارير |
| `engineer@mti.com` | `Engineer@MTI2026!` | **Engineer / SiteEngineer**| مهندس موقع مكلف بمشروع أبراج النرجس ومول العاصمة |
| `tech@mti.com` | `Tech@MTI2026!` | **TechnicalOffice** | المكتب الفني، مراجعة المخططات الهندسية وجداول الكميات |
| `accountant@mti.com` | `Accountant@MTI2026!` | **Accountant** | إدارة الحسابات والفواتير والمستخلصات |

#### المشاريع والمواقع المزروعة للاختبار الميداني:
1. **مشروع أبراج النرجس الجديدة (`PRJ-NRG-001`):**
   - **الموقع 1:** موقع البرج السكني A (`SITE-NRG-01`) - شارع التسعين، التجمع الخامس.
   - **الموقع 2:** موقع البرج الإداري B (`SITE-NRG-02`) - شارع التسعين، التجمع الخامس.
2. **مشروع مول العاصمة الطبي (`PRJ-CAP-002`):**
   - **الموقع 1:** موقع العيادات التخصصية (`SITE-CAP-01`) - منطقة MU-23، العاصمة الإدارية.
   - **الموقع 2:** موقع مركز العمليات والجراحة (`SITE-CAP-02`) - منطقة MU-23، العاصمة الإدارية.

---

## 4. توثيق الـ 30 Controller ونقاط النهاية بالـ DTOs الكاملة

### 1. `AuthController` (`/api/auth`)
* `POST /api/auth/login`: تسجيل الدخول.
  - **Request Body (`LoginRequest`):** `{ "email": "string", "password": "string" }`
  - **Response (`LoginResponse`):** `{ "accessToken": "string", "refreshToken": "string", "expiresAt": "2026-11-01T...", "user": { "id": "guid", "email": "string", "firstName": "string", "lastName": "string", "fullName": "string", "jobTitle": "string", "roles": ["string"], "permissions": ["string"] }, "assignedProjects": ["guid"], "assignedSites": ["guid"] }`
* `POST /api/auth/refresh-token`: تجديد التوكن تلقائياً.
  - **Request Body (`RefreshTokenRequest`):** `{ "refreshToken": "string" }`
  - **Response:** نفس كائن `LoginResponse`.
* `GET /api/auth/me`: جلب بيانات المستخدم الحالي وصلاحياته ومواقعه المعين بها.
* `POST /api/auth/change-password`: تغيير كلمة المرور (`currentPassword`, `newPassword`).

---

### 2. `ProjectsController` (`/api/projects`)
* `GET /api/projects`: جلب قائمة المشاريع المصرح للمستخدم بها مع البحث وحالة المشروع (`?status=&search=`).
* `GET /api/projects/{id}`: جلب تفاصيل المشروع مع المواقع التابعة له ونسب الإنجاز.
* `POST /api/projects`: إنشاء مشروع جديد.
  - **Request Body (`CreateProjectRequest`):** `{ "code": "PRJ-01", "name": "اسم المشروع", "description": "...", "clientName": "العميل", "startDate": "2026-11-01", "endDate": "2027-11-01", "status": "Active", "type": "GeneralEngineering", "progressPercentage": 0, "memberUserIds": ["guid"], "coverImageUrl": "url" }`
* `PUT /api/projects/{id}`: تعديل بيانات المشروع (`UpdateProjectRequest`).
* `DELETE /api/projects/{id}`: أرشفة أو حذف المشروع.
* `GET /api/projects/{id}/members`: قائمة أعضاء فريق المشروع.
* `POST /api/projects/{id}/members`: إضافة عضو لفريق المشروع (`userId`, `roleInProject`).

---

### 3. `SitesController` (`/api/sites`)
* `GET /api/sites`: جلب جميع المواقع المصرح بها للمستخدم مع فلترة بحسب المشروع (`?projectId=`).
* `GET /api/sites/{id}`: جلب تفاصيل موقع ميداني كاملة بالإحداثيات والمهندسين المعينين.
* `POST /api/sites`: إنشاء موقع جديد تابع لمشروع.
  - **Request Body (`CreateSiteRequest`):** `{ "code": "SITE-01", "name": "اسم الموقع", "description": "...", "address": "العنوان", "latitude": 30.0123, "longitude": 31.2345, "status": "Active" }`
* `PUT /api/sites/{id}`: تعديل الموقع (`UpdateSiteRequest`).
* `POST /api/sites/{id}/assignments`: تعيين مهندس للموقع (`AssignEngineerRequest`: `{ "userId": "guid", "role": "SiteEngineer", "isPrimary": true }`).
* `DELETE /api/sites/{id}/assignments/{userId}`: إلغاء تعيين مهندس من الموقع.

---

### 4. `DailySiteReportsController` (`/api/dailysitereports`)
* `GET /api/dailysitereports`: استعراض التقارير اليومية مع فلترة متقدمة (`?projectId=&siteId=&startDate=&endDate=&status=`).
* `GET /api/dailysitereports/{id}`: جلب التقرير اليومي بكامل أقسامه، أعداد العمالة، المعدات، ومرفقات الصور ذات الجودة العالية.
* `POST /api/dailysitereports`: إنشاء تقرير يومي جديد.
  - **Request Body (`CreateDailyReportRequest`):**
    ```json
    {
      "projectId": "guid",
      "siteId": "guid",
      "reportDate": "2026-11-01T00:00:00Z",
      "manpower": "10 حدادين، 8 نجارين، 12 عامل، 2 مساحين",
      "weather": "معتدل 24°C",
      "workersCount": 32,
      "workCompleted": "تم استكمال صب أعمدة الدور الأول بالكامل وتجهيز الشدات الخشبية",
      "workInProgress": "أعمال حدادة السقف",
      "problems": "تأخر وصول سيارة خرسانة لمدة ساعة",
      "delays": "لا توجد معوقات حرجة",
      "materialsReceived": "15 طن حديد تسليح 16مم",
      "materialsUsed": "8 طن حديد",
      "equipment": "مضخة خرسانة، لودر، هزاز خرسانة",
      "safetyNotes": "تم إلزام جميع العمال بارتداء الخوذ والسترات الواقية",
      "tomorrowPlan": "استكمال تسليح سقف الدور الأول",
      "mediaFileIds": ["guid1", "guid2"]
    }
    ```
* `PUT /api/dailysitereports/{id}`: تعديل مسودة التقرير قبل الإرسال.
* `POST /api/dailysitereports/{id}/submit`: إرسال التقرير للمراجعة والاعتماد (يطلق حدث SignalR `ReportSubmitted`).
* `POST /api/dailysitereports/{id}/review`: اعتماد أو رفض التقرير من المدير أو المكتب الفني.
  - **Request Body (`ReviewDailyReportRequest`):** `{ "status": "Approved" / "Rejected", "notes": "تمت المراجعة والاعتماد بعد مطابقة نسب الصب" }`
* `POST /api/dailysitereports/{id}/revisions`: إنشاء نسخة منقحة (Revision) من التقرير في حال طلب التعديل.

---

### 5. `TasksController` (`/api/tasks`)
* `GET /api/tasks`: جلب قائمة المهام مع الفلترة حسب المشروع، الموقع، المهندس المسند إليه، الأولوية، والحالة (`TaskFilterParams`).
* `GET /api/tasks/{id}`: تفاصيل المهمة وتاريخ التغييرات والتعليقات والمرفقات.
* `POST /api/tasks`: إنشاء تكليف جديد (`CreateTaskDto`).
* `PUT /api/tasks/{id}`: تعديل بيانات التكليف (`UpdateTaskDto`).
* `PUT /api/tasks/{id}/status`: تحديث حالة المهمة ونسبة إنجازها الميداني.
  - **Request Body (`UpdateTaskStatusDto`):** `{ "status": "InProgress", "progressPercentage": 75, "notes": "تم إنجاز 75% من أعمال التمديدات", "attachmentMediaIds": ["guid"] }`
* `POST /api/tasks/{id}/complete`: تأكيد إتمام المهمة وإرسالها للفحص.
* `POST /api/tasks/{id}/comments`: إضافة تعليق وملاحظة على المهمة.

---

### 6. `ChatController` (`/api/chat`)
* `GET /api/chat/conversations`: قائمة محادثات المستخدم والرسائل الأخيرة ومؤشرات غير المقروء.
* `GET /api/chat/contacts`: دليل المستخدمين بالشركة لبدء محادثة مباشرة جديدة.
* `POST /api/chat/conversations/direct`: فتح أو إنشاء محادثة ثنائية مباشرة (`CreateDirectConversationDto`: `{ "otherUserId": "guid" }`).
* `POST /api/chat/conversations/project`: فتح أو إنشاء قناة المشروع للمناقشات الجماعية.
* `POST /api/chat/conversations/site`: فتح أو إنشاء قناة الموقع الميداني.
* `GET /api/chat/conversations/{id}/messages`: جلب سجل الرسائل بترقيم الصفحات (`?page=1&pageSize=50&before=`).
* `POST /api/chat/conversations/{id}/messages`: إرسال رسالة شات جديدة (نص / مرفقات صور / صوت).
  - **Request Body (`SendMessageDto`):** `{ "content": "نص الرسالة", "clientMessageId": "uuid-v4", "replyToMessageId": null, "attachmentMediaIds": ["guid"] }`
* `POST /api/chat/conversations/{id}/read`: تأكيد قراءة المحادثة وتصفير العداد للمستخدم.
* `POST /api/chat/messages/{id}/delivered`: إشعار بوصول الرسالة لجهاز المستخدم (Double-Check).
* `POST /api/chat/messages/{id}/reactions`: إضافة تفاعل إيموجي على رسالة (`ToggleReactionDto`: `{ "reaction": "👍" }`).
* `DELETE /api/chat/messages/{id}/reactions`: إزالة التفاعل.

---

### 7. `MediaController` (`/api/media`)
* `POST /api/media/upload`: **الرفع المباشر البسيط لملفات الصور والمستندات حتى 100MB (`multipart/form-data`)**.
  - **FormData:** `file` (ملف الميديا), `entityType` (نوع الكيان: DailySiteReport / Chat / Document / Drawing), `projectId` (اختياري), `siteId` (اختياري).
  - **Response (`MediaFileDto`):** يعيد بيانات الملف ورقم `id` ورابط `downloadUrl`.
* `POST /api/media/authorize-upload`: طلب رابط رفع مباشر موقّع (Pre-Signed URL) لسحابة B2 للملفات الكبيرة جداً.
* `POST /api/media/finalize-upload`: تثبيت الملف واعتماده بعد اكتمال رفعه المباشر إلى B2.
* `GET /api/media/{id}/url`: الحصول على رابط تحميل مؤقت موقع وآمن لملف مخزن.
* `GET /api/media/{id}/download`: تحميل الملف عبر مسار تدفق السيرفر.

---

### 8. `DocumentsController` & `DrawingsController`
* `GET /api/documents`: استعراض المستندات الهندسية مع فلترة حسب المشروع، الموقع، والنوع.
* `GET /api/documents/{id}`: جلب تفاصيل المستند وسجل الإصدارات الكاملة.
* `POST /api/documents`: تسجيل مستند هندسي جديد.
* `POST /api/documents/{id}/versions`: رفع إصدار جديد لمستند هندسي (`VersionNumber`, `MediaFileId`, `ChangeReason`).
* `GET /api/drawings`: قائمة المخططات الهندسية وتصنيفاتها المعمارية والإشائية والميكانيكية.
* `GET /api/drawings/{id}`: تفاصيل المخطط الهندسي وطبقات الرسم وملفات الـ CAD المرتبطة به.

---

### 9. باقي الـ Controllers (نظرة سريعة على الوظائف):
* **`DashboardController` (`/api/dashboard`)**: إحصائيات لوحة التحكم للإدارة والمهندسين.
* **`MilestonesController` (`/api/milestones`)**: إدارة معالم المشروع، التبعيات، والجداول الزمنية.
* **`SiteOperationsController` (`/api/site-operations`)**: إدارة وتتبع العمليات الميدانية والصب والحفر.
* **`TechnicalOfficeController` (`/api/technical-office`)**: مراجعة عروض الأسعار، جداول الكميات، والمخططات.
* **`MaterialsAndAssetsController` (`/api/materials-assets`)**: إدارة المواد، طلبات الصرف، والمعدات الثقيلة.
* **`AccountingController` (`/api/accounting`)**: فواتير المشاريع، المستخلصات، والتقارير المالية.
* **`GovernanceController` (`/api/governance`)**: مصفوفة المخاطر والمعوقات ومحاضر الاستلام.
* **`OrganizationController` (`/api/organization`)**: الأقسام، الموظفين، الفرق، ومصفوفة RACI.
* **`NotificationsController` (`/api/notifications`)**: قائمة الإشعارات، تعيين كمقروء، وتسجيل Device Token لـ FCM.
* **`AdminController` & `UsersController`**: إدارة الحسابات، الصلاحيات، وإعادة تعيين كلمات المرور.
* **`MasterDataController` (`/api/master-data`)**: البيانات المرجعية وأكواد القياس والتصنيفات.
* **`AuditController` (`/api/audit`)**: سجل الرقابة وتتبع العمليات المنفذة على النظام.
* **`LanguagesController` (`/api/languages`)**: اللغات المدعومة وقواميس الترجمة.
* **`SyncController` (`/api/sync`)**: مزامنة البيانات للعمل في وضع عدم الاتصال (Offline-First).

---

## 5. سحابة التخزين Backblaze B2 ومعالجة الملفات والـ CAD

تعتمد المنصة على سحابة **Backblaze B2** المتوافقة مع معايير AWS S3 SDK v4:
* **اسم الباكت (Bucket Name):** `MTIGroup`
* **المسار الأساسي:** `https://s3.us-east-005.backblazeb2.com`
* **معرف التطبيق (Key ID):** `0056700c40b7b100000000002`

### هيكل مسارات تخزين الملفات في السحابة (Object Key Structure):
يتم تنظيم الملفات تلقائياً داخل مجلدات هرمية آمنة تمنع تداخل الملفات أو استبدالها بالخطأ:
```
MTIGroup/
├── documents/{projectId}/{documentId}/v{versionNumber}_{fileHash}.pdf
├── drawings/{projectId}/{discipline}/{drawingNumber}_{revision}.dwg
├── reports/{projectId}/{siteId}/{reportDate}_{reportId}/{fileId}.jpg
├── chat/{conversationId}/{messageId}_{fileId}.jpg
└── assets/{assetId}/{fileId}.png
```

### صيغ الملفات الهندسية المدعومة ومعالجتها:
1. **المخططات الهندسية CAD:** ملفات `.dwg`, `.dxf` ويتم فحص الترويسة ورفعها كـ `application/acad` أو `image/vnd.dwg`.
2. **المستندات الهندسية وجداول الكميات:** `.pdf`, `.xlsx`, `.csv`, `.docx`.
3. **صور الميدان والكاميرا:** `.jpg`, `.jpeg`, `.png`, وصور آيفون الحديثة `.heic` (يتم قبولها وتوليد معاينات سريعة لها).
4. **الفيديوهات الميدانية وملاحظات الصوت:** `.mp4`, `.mov`, `.m4a`, `.aac`, `.mp3`.

---

## 6. نظام الإشعارات اللحظية Firebase Cloud Messaging (FCM)

يتم إرسال إشعارات الـ Push Notification تلقائياً عند وقوع أي حدث حرج عبر مكتبة `FirebaseAdmin.Messaging`:

### أ. تسجيل جهاز المستخدم في الفلاتر (Device Registration):
عند فتح التطبيق لأول مرة أو تسجيل الدخول، يستخرج تطبيق الفلاتر الـ FCM Token ويرسله للسيرفر عبر المسار:
```http
POST /api/notifications/device-token
Authorization: Bearer <JWT_ACCESS_TOKEN>
Content-Type: application/json

{
  "deviceToken": "cK8J...fcm_token_string...",
  "platform": "Android", // أو iOS أو Web
  "deviceName": "Samsung Galaxy S23 Ultra"
}
```

### ب. بنية رسالة الـ FCM المرسلة من السيرفر (Backend FCM Payload):
لضمان ظهور وقت الإشعار بتوقيت "الآن" الفعلي وتجنب تاريخ 0001:
```csharp
var message = new Message
{
    Token = deviceToken,
    Notification = new Notification
    {
        Title = title,
        Body = body
    },
    Data = new Dictionary<string, string>
    {
        { "type", notificationType.ToString() },
        { "entityType", entityType ?? "" },
        { "entityId", entityId ?? "" },
        { "deepLink", deepLink ?? "" },
        { "click_action", "FLUTTER_NOTIFICATION_CLICK" }
    },
    Android = new AndroidConfig
    {
        Priority = Priority.High,
        Notification = new AndroidNotification
        {
            ChannelId = "mti_notifications",
            Sound = "default",
            ClickAction = "FLUTTER_NOTIFICATION_CLICK"
            // تم حذف EventTimestamp لضمان اعتماد التوقيت اللحظي للهاتف تلقائياً
        }
    },
    Apns = new ApnsConfig
    {
        Aps = new Aps
        {
            Sound = "default",
            Badge = unreadCount
        }
    }
};
```

---

## 7. بوابة الاتصال اللحظي SignalR WebSockets

الـ Hub المركزي: `https://mtiapi.runasp.net/hubs/project`  
يتم التوصيل بإرفاق التوكن في الـ Query Parameter: `?access_token=<JWT_TOKEN>`

### أ. المجموعات والغرف (Hub Groups):
* `user:{userId}`: غرفة خاصة بالمستخدم لاستقبال الإشعارات والرسائل الفردية الموجهة له فقط.
* `global`: قناة عامة لجميع المتصلين لتحديثات النظام العامة والتواجد.
* `admins`: قناة خاصة بالمدراء والإدارة العليا لتنبيهات الاعتماد والرقابة.
* `conversation:{conversationId}`: غرفة المحادثة المفتوحة لمزامنة رسائل الشات ومؤشرات الكتابة وقراءة الرسائل.
* `project:{projectId}`: غرفة المشروع لمزامنة تحديثات المواقع والمهام والمعالم.
* `site:{siteId}`: غرفة الموقع لمتابعة تقارير الميدان والعمليات الجارية.

### ب. الدوال التي يستدعيها العميل (Client-to-Server Methods):
* `JoinProject(string projectId)`: الانضمام لتحديثات المشروع.
* `LeaveProject(string projectId)`: مغادرة تحديثات المشروع.
* `JoinSite(string siteId)`: الانضمام لتحديثات الموقع.
* `LeaveSite(string siteId)`: مغادرة تحديثات الموقع.
* `JoinConversation(string conversationId)`: الانضمام لغرفة المحادثة.
* `LeaveConversation(string conversationId)`: مغادرة غرفة المحادثة.
* `StartTyping(string conversationId)`: إشعار بأن المستخدم يكتب الآن.
* `StopTyping(string conversationId)`: إشعار بتوقف المستخدم عن الكتابة.
* `AcknowledgeDelivery(string messageId, string conversationId)`: تأكيد وصول الرسالة.

### ج. الأحداث التي يبثها السيرفر ويستمع إليها العميل (Server-to-Client Events):
* `ReceiveChatMessage`: استلام كائن رسالة جديد بالكامل (`MessageDto`).
* `MessageDelivered`: تأكيد وصول الرسالة لجهاز المستلم.
* `MessageRead`: تأكيد قراءة المستلم للرسالة.
* `ReactionAdded` / `ReactionRemoved`: تحديث تفاعلات الإيموجي على الرسالة.
* `TypingStarted` / `TypingStopped`: مؤشر الكتابة الفوري.
* `UserOnline` / `UserOffline`: حالة الاتصال اللحظية لأعضاء الفريق مع تاريخ آخر ظهور.
* `TaskCreated` / `TaskUpdated` / `TaskStatusChanged`: تحديث فوري للمهام في لوحة كانبان.
* `ReportSubmitted` / `ReportReviewed`: إشعار فوري برفع تقرير موقع أو اعتماده من الإدارة.
* `NotificationReceived`: استلام إشعار جديد منبثق للمستخدم.

---

## 8. منصة الويب الحالية (Next.js 14) وتشريح واجهاتها

تتكون منصة الويب الحالية (`mti-project-management-web`) من 17 موديولاً رئيساً مدمجاً في لوحة قيادة احترافية:

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│ Topbar: الشعار | البحث الشامل (Ctrl+K) | مبدل اللغات (AR/EN) | التنبيهات | الشات | المستخدم │
├──────────────┬──────────────────────────────────────────────────────────────────────────┤
│ القائمة       │ منطقة العمل الرئيسية (Workspace View):                                  │
│ الجانبية     │ - 4.1 شاشة الدخول (Login & Session Restoration)                          │
│ (Sidebar):   │ - 4.2 لوحة التحكم (Dashboard Hub: الإدارة / المهندس / المكتب الفني)      │
│              │ - 4.3 مساحة عملي (My Workspace Cockpit: مشروعاتي / مهامي / تقاريري)       │
│ • Dashboard  │ - 4.4 مركز الاعتمادات (Approvals Center: فحص واعتماد التقارير)            │
│ • Projects   │ - 4.5 المشاريع والمعالم (Projects, Roadmap, Milestones)                 │
│ • Sites      │ - 4.6 المواقع الميدانية (Sites & Field Operations)                       │
│ • Daily Rep  │ - 4.7 التقارير اليومية (Daily Site Reports Manager & Photos)             │
│ • Tasks      │ - 4.8 المهام وكانبان (Tasks Center & Kanban Board)                       │
│ • TechOffice │ - 4.9 المكتب الفني والمخططات (CAD Drawing Viewer & BOQ)                  │
│ • Materials  │ - 4.10 المواد والمستودعات والآليات (Materials & Heavy Assets)             │
│ • Accounting │ - 4.11 الحسابات والمستخلصات (Project Invoices & Commercial)              │
│ • Documents  │ - 4.12 الأرشيف السحابي (Documents Manager - 24h Lock Window)             │
│ • Reports    │ - 4.13 التقارير المتقدمة والتحليلات (Reports & Export Engine)            │
│ • Chat       │ - 4.14 الشات اللحظي (Chat Hub: مباشر / قنوات مشاريع / قنوات مواقع)        │
│ • Org / HR   │ - 4.15 الهيكل التنظيمي والموظفين ومصفوفة RACI (Organization & HR)        │
│ • Settings   │ - 4.16 إدارة النظام والمستخدمين والبيانات المرجعية (System Admin)         │
│ • Audit Logs │ - 4.17 سجل التدقيق والرقابة (Audit Logs Timeline)                        │
└──────────────┴──────────────────────────────────────────────────────────────────────────┘
```

### معمارية استدعاء الـ API في الويب:
يحتوي مجلد `src/services/` على 25 خدمة مخصصة (مثل `auth.service.ts`, `daily-reports.service.ts`, `signalr.service.ts`, `documents.service.ts`) تستخدم Axios مع Interceptors مدمجة:
1. إضافة ترويسة `Authorization: Bearer <token>` تلقائياً لكل طلب.
2. اعتراض أخطاء `401 Unauthorized` واستدعاء `POST /api/auth/refresh-token` لتجديد التوكن في الخلفية وإعادة إطلاق الطلب الأصلي دون أن يشعر المستخدم بأي انقطاع.
3. التخزين المؤقت وحفظ التوكن في الـ LocalStorage والتخزين الآمن.

---

## 9. الدليل الهندسي الكامل لصديقك مطور الفلاتر (Flutter Blueprint)

هذا الجزء مخصص وموجه بالكامل لصديقك المطور لبناء تطبيق **Flutter Web & Mobile** يضاهي منصة الويب الحالية بدقة متناهية.

### 9.1 المعمارية وهيكل المشروع الموصى به
يوصى بتطبيق نمط **Clean Architecture (Feature-First)**:
```
lib/
├── core/
│   ├── api/             # Dio client, Interceptors, API Endpoints constants
│   ├── storage/         # Flutter Secure Storage (Tokens, User Preferences)
│   ├── realtime/        # SignalR client service & presence manager
│   ├── push/            # Firebase Messaging service & Local Notifications
│   ├── theme/           # Enterprise Color Palette, Typography, Dark/Light modes
│   └── utils/           # Date formatters, Validators, File upload helpers
├── features/
│   ├── auth/            # Login screen, Auth Bloc/Cubit, Models, Repository
│   ├── dashboard/       # Role-based dashboard widgets, KPI cards, charts
│   ├── my_workspace/    # My projects, my sites, my assigned tasks
│   ├── projects/        # Project list, Project details, Milestone roadmap
│   ├── sites/           # Site cards, Map view (lat/long), Engineers assignment
│   ├── daily_reports/   # Daily report form, photo camera picker, approvals
│   ├── tasks/           # Tasks list view, Kanban board drag & drop, Task details
│   ├── chat/            # Chat list, Message bubbles, Audio recorder, Emoji reactions
│   ├── documents/       # Documents list, PDF viewer, Version history, 24h timer
│   ├── drawings/        # CAD/Drawing viewer with zoom/pan
│   ├── accounting/      # Invoice list, Status badges, BOQ summary
│   └── notifications/   # Notifications center, Deep link router
└── main.dart
```

#### حزم الـ `pubspec.yaml` الأساسية الموصى بها:
```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter

  # Architecture & State Management
  flutter_bloc: ^8.1.3
  get_it: ^7.6.0
  equatable: ^2.0.5

  # Networking & Real-Time
  dio: ^5.4.1
  signalr_netcore: ^1.3.9
  jwt_decoder: ^2.0.1

  # Local Storage & Security
  flutter_secure_storage: ^9.0.0
  shared_preferences: ^2.2.2

  # Firebase & Push Notifications
  firebase_core: ^2.27.0
  firebase_messaging: ^14.7.19
  flutter_local_notifications: ^17.0.0

  # Routing & Responsive Web
  go_router: ^13.2.0
  responsive_framework: ^1.1.1

  # Media & PDF
  image_picker: ^1.0.7
  file_picker: ^8.0.0
  syncfusion_flutter_pdfviewer: ^25.1.38
  cached_network_image: ^3.3.1
  intl: ^0.19.0
```

---

### 9.2 إعداد الـ Dio Client وإدارة التوكن التلقائية
هذا الكلاس يتعامل مع السيرفر الحي، يضيف التوكن لكل طلب، ويقوم بتجديد التوكن تلقائياً عند انتهائه (`Token Refresh Loop`):

```dart
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiClient {
  static const String baseUrl = 'https://mtiapi.runasp.net';
  final Dio dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 60),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));

  final FlutterSecureStorage storage = const FlutterSecureStorage();

  ApiClient() {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await storage.read(key: 'accessToken');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (DioException error, handler) async {
        // تجديد التوكن تلقائياً عند استلام 401
        if (error.response?.statusCode == 401) {
          final refreshToken = await storage.read(key: 'refreshToken');
          if (refreshToken != null) {
            try {
              final refreshResponse = await Dio().post(
                '$baseUrl/api/auth/refresh-token',
                data: {'refreshToken': refreshToken},
              );

              if (refreshResponse.statusCode == 200) {
                final newAccessToken = refreshResponse.data['accessToken'];
                final newRefreshToken = refreshResponse.data['refreshToken'];

                await storage.write(key: 'accessToken', value: newAccessToken);
                await storage.write(key: 'refreshToken', value: newRefreshToken);

                // إعادة محاولة الطلب الأصلي بالتوكن الجديد
                error.requestOptions.headers['Authorization'] = 'Bearer $newAccessToken';
                final retryResponse = await dio.fetch(error.requestOptions);
                return handler.resolve(retryResponse);
              }
            } catch (e) {
              // إذا فشل التجديد، يتم تسجيل الخروج
              await storage.deleteAll();
            }
          }
        }
        return handler.next(error);
      },
    ));
  }
}
```

---

### 9.3 كود اتصال ومزامنة الـ SignalR في الفلاتر
يربط التطبيق بـ SignalR Hub مع إعادة الاتصال التلقائي (`Automatic Reconnect`):

```dart
import 'package:signalr_netcore/signalr_netcore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class RealtimeService {
  HubConnection? _hubConnection;
  final storage = const FlutterSecureStorage();

  Future<void> initSignalR({
    required Function(Map<String, dynamic>) onChatMessageReceived,
    required Function(Map<String, dynamic>) onTaskUpdated,
    required Function(Map<String, dynamic>) onReportReviewed,
    required Function(Map<String, dynamic>) onUserPresenceChanged,
  }) async {
    final token = await storage.read(key: 'accessToken');
    if (token == null) return;

    final hubUrl = 'https://mtiapi.runasp.net/hubs/project?access_token=$token';

    _hubConnection = HubConnectionBuilder()
        .withUrl(hubUrl)
        .withAutomaticReconnect()
        .build();

    // الاستماع لأحداث الشات
    _hubConnection?.on('ReceiveChatMessage', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        onChatMessageReceived(Map<String, dynamic>.from(arguments[0] as Map));
      }
    });

    // الاستماع لتحديثات المهام الميدانية وكانبان
    _hubConnection?.on('TaskStatusChanged', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        onTaskUpdated(Map<String, dynamic>.from(arguments[0] as Map));
      }
    });

    // الاستماع لاعتماد التقارير اليومية
    _hubConnection?.on('ReportReviewed', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        onReportReviewed(Map<String, dynamic>.from(arguments[0] as Map));
      }
    });

    // الاستماع لتواجد المستخدمين
    _hubConnection?.on('UserOnline', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        onUserPresenceChanged(Map<String, dynamic>.from(arguments[0] as Map));
      }
    });

    await _hubConnection?.start();
    print('⚡ تم الاتصال بـ SignalR Hub بنجاح!');
  }

  Future<void> joinConversation(String conversationId) async {
    await _hubConnection?.invoke('JoinConversation', args: [conversationId]);
  }

  Future<void> startTyping(String conversationId) async {
    await _hubConnection?.invoke('StartTyping', args: [conversationId]);
  }

  Future<void> stopTyping(String conversationId) async {
    await _hubConnection?.invoke('StopTyping', args: [conversationId]);
  }

  Future<void> disconnect() async {
    await _hubConnection?.stop();
  }
}
```

---

### 9.4 كود تسجيل واستقبال إشعارات FCM الخارجية

```dart
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:dio/dio.dart';

class PushNotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  Future<void> initialize(Dio dio) async {
    // 1. طلب صلاحيات الإشعارات
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      // 2. جلب التوكن وتسجيله في الباك أند
      String? token = await _fcm.getToken();
      if (token != null) {
        await _registerDeviceWithBackend(dio, token);
      }

      // 3. الاستماع لتحديث التوكن
      _fcm.onTokenRefresh.listen((newToken) async {
        await _registerDeviceWithBackend(dio, newToken);
      });

      // 4. معالجة الإشعار أثناء فتح التطبيق في المقدمة (Foreground)
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print('🔔 إشعار مستلم في المقدمة: ${message.notification?.title}');
      });

      // 5. معالجة النقر على الإشعار للانتقال المباشر (Deep Navigation)
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _handleDeepNavigation(message.data);
      });
    }
  }

  Future<void> _registerDeviceWithBackend(Dio dio, String token) async {
    try {
      await dio.post('/api/notifications/device-token', data: {
        'deviceToken': token,
        'platform': 'Android',
        'deviceName': 'Flutter Client'
      });
      print('✅ تم تسجيل Device Token بنجاح في قاعدة البيانات.');
    } catch (e) {
      print('⚠️ فشل تسجيل Device Token: $e');
    }
  }

  void _handleDeepNavigation(Map<String, dynamic> data) {
    // توجيه المستخدم للمحادثة أو المهمة المحددة بناءً على البيانات القادمة من السيرفر
    final type = data['type'];
    final entityId = data['entityId'];
    print('توجيه المستخدم إلى: $type مع المعرف: $entityId');
  }
}
```

---

### 9.5 كود رفع الوسائط والصور الميدانية مباشرة للسحابة

كود دارت معتمد لرفع صور الكاميرا والمستندات ذات الحجم الكبير:

```dart
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

class MediaUploadService {
  final Dio dio;

  MediaUploadService(this.dio);

  Future<String?> uploadFieldPhoto({
    required XFile photoFile,
    required String entityType, // "DailySiteReport", "ChatMessage", "Document", "Drawing"
    String? projectId,
    String? siteId,
    Function(int sent, int total)? onProgress,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          photoFile.path,
          filename: photoFile.name,
        ),
        'entityType': entityType,
        if (projectId != null) 'projectId': projectId,
        if (siteId != null) 'siteId': siteId,
      });

      final response = await dio.post(
        '/api/media/upload',
        data: formData,
        onSendProgress: onProgress,
      );

      if (response.statusCode == 200) {
        // يعيد معرّف الملف MediaFileId المسجل في سحابة B2 لربطه بالتقرير
        return response.data['id'];
      }
    } catch (e) {
      print('❌ خطأ أثناء رفع الملف للسحابة: $e');
    }
    return null;
  }
}
```

---

### 9.6 التصميم المتجاوب للويب (Responsive Web UX) وعرض المخططات

1. **دعم الشاشات المزدوجة (Desktop vs Mobile):**
   - استخدام `LayoutBuilder` في شاشة المشاريع والمهام والشات:
     - **عرض الشاشة > 900 بكسل (Flutter Web Desktop):** تظهر القائمة والمحادثة جنباً إلى جنب (Split View).
     - **عرض الشاشة < 900 بكسل (Mobile App):** تظهر القائمة أولاً، وعند النقر تنتقل لصفحة المحادثة الكاملة.
2. **عارض المخططات الهندسية والمستندات:**
   - استخدام `SfPdfViewer.network(downloadUrl)` لعرض ملفات الـ PDF وجداول الكميات المعتمدة مباشرة دون تحميل خارجي.
   - دعم التكبير والتدوير (Zoom & Pan) للرسومات المعمارية.
3. **دعم اللغة العربية والـ RTL:**
   - تطبيق `Directionality(textDirection: TextDirection.rtl, child: ...)` لكافة عناصر الواجهة العربية لضمان محاذاة القوائم والأيقونات بدقة كما في منصة الويب الحالية.

---

### 9.7 خطة ومراحل التنفيذ المقترحة للمطور

* **المرحلة 1 (الإعداد والمصادقة):** إعداد المشروع، طبقة Dio، شاشة تسجيل الدخول، وحفظ التوكنات، وفحص تسجيل الدخول بحساب `engineer@mti.com`.
* **المرحلة 2 (مساحة العمل والمشاريع والمواقع):** استعراض كروت المشاريع والمواقع المكلف بها المهندس، وجلب إحصائيات لوحة التحكم.
* **المرحلة 3 (المهام ولوحة كانبان):** سحب المهام وتحديث نسب الإنجاز وإرفاق صور الإثبات الميداني.
* **المرحلة 4 (التقارير اليومية والكاميرا):** بناء شاشة إدخال التقرير اليومي الشامل للموقع، والتقاط الصور بالكاميرا ورفعها لسحابة B2 وإرسال التقرير للاعتماد.
* **المرحلة 5 (الاتصال اللحظي SignalR والشات):** تشغيل الشات المباشر والقنوات ومؤشرات القراءة والتفاعلات.
* **المرحلة 6 (الإشعارات الخارجية FCM):** استقبال التنبيهات في الخلفية وتوجيه المستخدم للنقر على الإشعار.
* **المرحلة 7 (المستندات والمكتب الفني وعارض المخططات):** تصفح الأرشيف السحابي ومعاينة ملفات PDF والمخططات الهندسية.

---

## 10. منظومة تخطيط موارد المؤسسة الميدانية الشاملة (Enterprise ERP Upgrade - V3.0)

> **تحويل المنظومة من مجرد منصة إدارة مشاريع إلى نظام ERP مؤسسي متكامل لشركات الأنظمة الأمنية المتخصصة في كاميرات المراقبة (CCTV)، أنظمة إدارة الفيديو (VMS)، أجهزة التسجيل (NVR)، التحكم في الدخول (Access Control)، والشبكات.**

### 10.1 سياسة إنشاء المستخدمين والمصادقة متعددة المعرّفات (Multi-Identifier Auth)

1. **إنشاء المستخدمين مقتصر حصراً على Web Admin:**
   - يمنع منعاً باتاً وجود شاشة تسجيل حساب عام (Public Sign-up) في تطبيق الموبايل (Flutter) أو الويب العام.
   - يتم إنشاء كافة الحسابات المركزية (مهندسين، مديري مواقع، عملاء، محاسبين، موارد بشرية) من لوحة تحكم الأدمن حصراً عبر المسار:
     `POST /api/users`
   - **الحقول الإلزامية لإنشاء المستخدم:**
     - `username` (اسم المستخدم الفريد)
     - `fullName` (الاسم الثلاثي/الرباعي بالكامل)
     - `phoneNumber` (رقم الهاتف المعتمد بصيغة E.164 الدولية: e.g., `+201012345678`)
     - `email` (البريد الإلكتروني المعتمد)
     - `password` (كلمة المرور المشفرة بـ BCrypt/PBKDF2)
     - `departmentId` (القسم التابع له: هندسي، مكتب فني، صيانة، حسابات، HR)
     - `jobTitle` (المسمى الوظيفي الدقيق)
     - `roles` (مصفوفة الأدوار مثل: `SuperAdmin`, `Engineer`, `SiteManager`, إلخ)
     - `permissions` (الصلاحيات المباشرة الممنوحة)
     - `isActive` (حالة تفعيل الحساب: نشط/معطل)

2. **تسجيل الدخول الذكي متعدد المعرّفات (Triple-Identifier Login):**
   - يدعم مسار `POST /api/auth/login` استقبال أحد المعرّفات الثلاثة في الحقل `usernameOrEmail` أو `identifier`:
     1. **اسم المستخدم + كلمة المرور** (`username` + `password`)
     2. **رقم الهاتف + كلمة المرور** (`phoneNumber` + `password`)
     3. **البريد الإلكتروني + كلمة المرور** (`email` + `password`)
   - لا حاجة لتغيير هيكل استدعاء الفلاتر؛ السيرفر يتعرف تلقائياً على طبيعة المدخل (تطابق بريد `@`، أو أرقام هاتف بصيغة دولية، أو اسم مستخدم نقي).

---

### 10.2 استعادة كلمة المرور عبر كود واتساب (WhatsApp OTP via Authevo)

تعتمد المنظومة على بوابة **Authevo Dev API** لإرسال رموز التحقق لمرة واحدة (OTP) عبر واتساب، مع حماية أمنية مشددة وسرية تامة:

```
┌─────────────────┐         ┌──────────────────────┐         ┌──────────────────────┐         ┌───────────────────────┐
│ Flutter Mobile  │ ──────> │   MTI Backend API    │ ──────> │   Authevo Provider   │ ──────> │  Engineer WhatsApp    │
│  (No API Keys!) │         │ (AUTHEVO_KEY Server) │         │ (https://api.authevo)│         │ (6-Digit OTP Code)    │
└─────────────────┘         └──────────────────────┘         └──────────────────────┘         └───────────────────────┘
```

* **قواعد الأمان الصارمة:**
  1. مفتاح الربط `sk_72db3e20d69ea2c7f2b14a312395d8c45619fb645326b65712f91dbb2023eac6` مخزن فقط في متغيرات بيئة السيرفر (`AUTHEVO_KEY`) ولا يظهر في تطبيق الفلاتر أو الويب إطلاقاً.
  2. منع حصر الحسابات (Anti-Enumeration): يرد السيرفر بنجاح وهمي حتى لو لم يكن الرقم مسجلاً، لمنع المهاجمين من استكشاف أرقام هواتف موظفي الشركة.
  3. صلاحية الكود: 10 دقائق (600 ثانية)، استخدام لمرة واحدة، وبحد أقصى 5 محاولات إدخال خاطئة.

* **مسارات الـ API الثلاثة:**
  1. **طلب كود التحقق:**
     `POST /api/auth/forgot-password-otp`
     ```json
     { "phoneNumber": "+201012345678" }
     ```
  2. **التحقق من الكود وإصدار توكن إعادة التعيين:**
     `POST /api/auth/verify-otp`
     ```json
     { "phoneNumber": "+201012345678", "code": "849201" }
     ```
     - الرد الناجح:
     ```json
     {
       "verified": true,
       "resetToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
       "expiresInSeconds": 900
     }
     ```
  3. **تعيين كلمة المرور الجديدة:**
     `POST /api/auth/reset-password-otp`
     ```json
     {
       "phoneNumber": "+201012345678",
       "resetToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
       "newPassword": "NewStrongPassword2026@"
     }
     ```

---

### 10.3 الأداور ونطاقات التحقق خماسية الأبعاد (5D Authorization Scopes)

لا تعتمد المنظومة على التحقق السطحي من واجهة المستخدم، بل تطبق أماناً صارماً عبر المعادلة:

$$\text{Authorization} = \text{Role} + \text{Granular Permission} + \text{Project Scope} + \text{Site Scope} + \text{Customer Scope}$$

* **قائمة الأدوار المعتمدة:**
  - `SuperAdmin`: تحكم مطلق في جميع الإعدادات والمؤسسات والمشاريع.
  - `DepartmentAdmin`: إدارة الفريق والقسم والمهام الخاصة به.
  - `ProjectManager`: إدارة المشروع، المواقع، اعتماد التقارير، وجداول الكميات.
  - `SiteManager`: الإشراف الميداني على الموقع، المهندسين الميدانيين، وجلسات العمل.
  - `Engineer`: مهندس موقع ميداني ينفذ المهام ويرفع التقارير اليومية وجلسات الحضور.
  - `TechnicalOffice`: المكتب الفني، مخططات الـ CAD، الـ BOQs، وعروض الأسعار الفنية.
  - `HR`: الموارد البشرية، مراجعة واعتماد شيتات الحضور وساعات العمل الإضافي (Overtime).
  - `Accountant`: الإدارة المالية، فواتير المشاريع، سندات الصرف، ومصروفات المواقع.
  - `CustomerAdmin`: مدير شركة العميل، يتابع تذاكر ومشاريع شركته فقط.
  - `CustomerUser`: مستخدم لدى العميل، لرفع تذاكر الدعم ومتابعة المواقع المصرح له بها.
  - `Viewer`: صلاحية قراءة واطلاع فقط دون تعديل.

* **الحفاظ على الأرشيف التاريخي (Historical Assignments):**
  - عند إزالة مهندس من موقع أو مشروع، يتم ضبط `RemovedAt` دون مسح السجل (`Soft Delete`).
  - جميع التقارير اليومية، تذاكر الدعم، وجلسات العمل التي نفذها المهندس أثناء تكليفه تظل مرتبطة باسمه وسجله التاريخي ولا تتأثر بإلغاء تكليفه المستقبلي.

---

### 10.4 التقارير اليومية الميدانية بنمط المستندات والوسائط أولاً (Media-First Daily Reports)

* **فلسفة تجربة المستخدم الميدانية (UX):**
  - المهندس يعمل في مواقع إنشائية وأماكن تركيب كاميرات صعبة؛ تم إلغاء إلزامية الحقول النصية الطويلة وتفاصيل العمالة المعقدة.
  - **التدفق الميداني فائق السرعة:**
    اختيار المشروع ➔ اختيار الموقع ➔ نوع العمل ➔ ساعات العمل ➔ التقاط الصور والمستندات بالكاميرا ➔ ملاحظة سريعة اختيارية ➔ إرسال للاعتماد.

* **أنواع الأعمال المدعومة (`WorkTypes`):**
  - `Camera Installation` (تركيب كاميرات مراقبة)
  - `Camera Programming` (برمجة وضبط زوايا الكاميرات والـ IP)
  - `NVR Configuration` (تهيئة أجهزة التسجيل الشبكية والتخزين)
  - `VMS Configuration` (تهيئة أنظمة إدارة الفيديو مثل Milestone / Genetec / HikCentral)
  - `Network Configuration` (سويتشات، راوترات، كابلات الألياف والـ UTP، والـ VLANs)
  - `Access Control` (أبواب التحكم في الدخول، أجهزة البصمة، والـ Magnetic Locks)
  - `Maintenance` (صيانة دورية أو طارئة)
  - `Troubleshooting` (فحص وتشخيص الأعطال الأمنية)
  - `Testing` (اختبارات التشغيل وفحص استقرار البث)
  - `Commissioning` (التسليم الابتدائي والنهائي للمشروع)
  - `Other` (أعمال مساعدة وتمديدات مواسير/ترانكات)

* **مسار الإرسال السريع:**
  `POST /api/daily-reports`
  ```json
  {
    "projectId": "9c1a5e20-7856-4770-b1ea-a422df539a2b",
    "siteId": "2f4b8a10-3321-419b-a010-bb92019c43a1",
    "reportDate": "2026-11-01T00:00:00Z",
    "workType": "Camera Programming",
    "workStatus": "InProgress",
    "workingHours": 7.5,
    "shortNote": "تم ضبط وتوجيه 24 كاميرا خارجية بمبنى الإدارة الرئيسي واختبار البث الليلي.",
    "problem": null,
    "mediaFileIds": [
      "d9a8b1c2-3e4f-5a6b-7c8d-9e0f1a2b3c4d",
      "a1b2c3d4-e5f6-7a8b-9c0d-1e2f3a4b5c6d"
    ]
  }
  ```

---

### 10.5 جلسات العمل الميدانية (Work Sessions)

نظام دقيق لحساب وتتبع ساعات العمل الفعلية للمهندسين في المواقع لمنع التكرار وحساب الساعات العادية والإضافية:

* **المسارات المدعومة (`/api/work-sessions`):**
  1. `POST /api/work-sessions/start`: بدء جلسة العمل (يمنع السيرفر وجود جلستين نشطتين لنفس المهندس).
     ```json
     {
       "projectId": "9c1a5e20-...",
       "siteId": "2f4b8a10-...",
       "notes": "بدء أعمال فحص شبكة السويتشات في مبنى C"
     }
     ```
  2. `POST /api/work-sessions/{id}/end`: إنهاء جلسة العمل، تسجيل وقت الراحة، وحساب الساعات الإضافية آلياً.
     ```json
     {
       "breakMinutes": 45,
       "notes": "تم إنهاء العمل وتأمين كبائن السيرفرات."
     }
     ```
  3. `GET /api/work-sessions/active`: جلب الجلسة الحالية الفعالة للمهندس لعرض العداد اللحظي في تطبيق الفلاتر.
  4. `GET /api/work-sessions/my-sessions`: استعراض سجل الجلسات السابقة.

---

### 10.6 منظومة الحضور والانصراف (Attendance Management)

نظام متكامل يتيح للمهندس تسجيل الحضور اللحظي، وللإدارة والموارد البشرية (HR) مراجعة واعتماد شيتات الحضور:

* **المسارات المدعومة (`/api/attendance`):**
  1. `POST /api/attendance/check-in`: تسجيل حضور سريع بالموقع مع الموقع الجغرافي (`Latitude`, `Longitude`).
  2. `POST /api/attendance/check-out`: تسجيل انصراف مع حساب الفارق الزمني.
  3. `POST /api/attendance/sheets`: رفع شيت حضور موقع كامل (PDF, XLSX, DOCX, صور) من قبل مدير الموقع أو المشرف.
  4. `POST /api/attendance/sheets/{id}/approve`: اعتماد شيت الحضور من قبل الموارد البشرية (HR).
  5. `POST /api/attendance/sheets/{id}/reject`: رفض الشيت مع بيان سبب الرفض وإشعار المرسل.
  6. `GET /api/attendance/sheets/export`: تصدير تقارير الحضور بترميز **UTF-8 with BOM CSV** يدعم اللغة العربية تماماً في برامج Excel.

---

### 10.7 منظومة الوقت الإضافي (Overtime Management)

دورة عمل واضحة وموثقة تبدأ من تقديم الطلب من المهندس الميداني حتى الاعتماد المالي:

$$\text{Submitted} \longrightarrow \text{UnderReview} \longrightarrow \text{Approved / Rejected} \longrightarrow \text{Processed}$$

* **المسارات المدعومة (`/api/overtime`):**
  1. `POST /api/overtime/submit`: تقديم طلب عمل إضافي مع الساعات والسبب وإرفاق صور/مستندات الإثبات الميداني.
     ```json
     {
       "projectId": "9c1a5e20-...",
       "siteId": "2f4b8a10-...",
       "overtimeDate": "2026-11-01",
       "hours": 3.5,
       "reason": "استكمال برمجة الـ Core Switch لغرفة المراقبة المركزية بعد ساعات العمل الرسمية.",
       "mediaFileIds": ["e8d7c6b5-a4f3-2e1d-0c9b-8a7f6e5d4c3b"]
     }
     ```
  2. `POST /api/overtime/{id}/review`: نقل الطلب لحالة المراجعة والتدقيق الميداني.
  3. `POST /api/overtime/{id}/approve`: اعتماد الطلب من مدير المشروع أو HR.
  4. `POST /api/overtime/{id}/reject`: رفض الطلب وتحديد السبب في سجل الرقابة (`Audit Log`).
  5. `POST /api/overtime/{id}/process`: تأكيد إدراج الساعات المعتمدة في كشف المرتبات بواسطة المحاسب.

---

### 10.8 المنظومة المالية ومصروفات المواقع (ERP Accounting & Expenses)

إدارة نفقات المواقع والفواتير والمشتريات الطارئة للمهندسين في الميدان:

* **المسارات المدعومة (`/api/expenses` & `/api/accounting`):**
  1. `POST /api/expenses`: تسجيل مصروف موقع (معدات تركيب، كابلات طارئة، نقل، ضيافة موقع) مع ربطه المباشر بسحابة B2 لصور الفواتير والإيصالات.
  2. `POST /api/expenses/{id}/review`: مراجعة المصروف وتدقيقه.
  3. `POST /api/expenses/{id}/approve`: اعتماد صرف المبلغ للمهندس.
  4. `POST /api/expenses/{id}/reject`: رفض المصروف مع المبررات.

---

### 10.9 بوابة العملاء المعزولة (Customer Portal & Isolation)

تضمن المنظومة عزلاً برمجياً وأمنياً صارماً لمنع أي عميل من الوصول لبيانات عملاء آخرين أو المستندات الداخلية الحساسة:

* **المحددات الأمنية لبيانات العملاء:**
  - مستخدم العميل (`CustomerUser`) لا يصل إلا إلى المشاريع والمواقع المخصصة لشركته عبر جدول `CustomerProjectAccess` و`CustomerSiteAccess`.
  - **يمنع مستخدم العميل منعاً باتاً من الوصول إلى:**
    - بيانات الموارد البشرية والرواتب (HR & Salaries).
    - سجلات الحضور والانصراف (Attendance).
    - المحاسبة وتكاليف المشاريع الداخلية ونسب الأرباح.
    - الشات المباشر الداخلي بين مهندسي الشركة.
    - أي مشاريع أو تذاكر تابعة لشركات أخرى.
    - الملاحظات الداخلية للتذاكر (`IsInternal = true`).

* **مسارات إدارة العملاء (`/api/customers` & `/api/customer-users`):**
  - إنشاء وتعديل بيانات العملاء وتخصيص المشاريع والمواقع لهم.
  - إنشاء حسابات ممثلي العميل عبر الأدمن مع تفعيل وإلغاء تفعيل الدخول.

---

### 10.10 منظومة التذاكر والدعم الفني للمشاريع الأمنية (Enterprise Ticketing)

نظام خدمة عملاء ذكي يربط بلاغ العميل بمهندسي الموقع المسؤولين تلقائياً:

* **مواصفات فتح التذكرة:**
  - العنوان (`Subject`): إلزامي ومحدد (e.g., "توقف بث كاميرات البوابة الجنوبية 3 و4").
  - التصنيف (`CategoryId`): مثل كاميرات المراقبة، التسجيل، الشبكات، التحكم في الدخول، عقود الصيانة.
  - الأولوية (`Priority`): منخفضة، عادية، مرتفعة، طارئة حرجة (`Urgent`).
  - الوصف (`Description`): **اختياري**؛ يمكن للعميل الاكتفاء بالعنوان والصور الميدانية.
  - المرفقات: صور ومقاطع فيديو الأعطال عبر سحابة B2.
  - الموقع والمشروع المرتبط بالبلاغ.

* **الحل التلقائي للمسؤوليات والتنبيه الفوري (Auto-Resolution of Responsibility):**
  - بمجرد قيام العميل بإنشاء تذكرة مرتبطة بموقع معين، يقوم السيرفر آلياً بتحديد المسؤولين وتوجيه الإشعارات لهم:
    1. **مهندس الموقع الرئيسي (`Primary Site Engineer`):** المسؤول المباشر عن حل العطل.
    2. **المهندسون الثانويون المخصصون للموقع (`Secondary Engineers`).**
    3. **مدير الموقع (`Site Manager`).**
    4. **مدير المشروع (`Project Manager`).**
    5. **مدير القسم الهندسي المعني (`Department Admin`).**
  - يتم إرسال تنبيه رباعي القنوات:
    - إشعار قاعدة بيانات دائم (`Notification`).
    - حدث لحظي في SignalR للمتصلين حالياً.
    - إشعار خارجي `Firebase FCM` للهواتف المحمولة.
    - إشعار بريد إلكتروني في حال تفعيله للنظام.

---

### 10.11 قنوات ومجموعات SignalR المؤسسية (ERP Real-Time Groups)

تم توسيع بوابة الاتصال اللحظي `ProjectHub` على المسار `/hubs/project` لتشمل مجموعات أمان دقيقة يتم التحقق من أحقية الانضمام إليها من السيرفر حصراً:

| اسم المجموعة | الغرض والاستخدام | سياسة الأمان والتحقق بالسيرفر |
| :--- | :--- | :--- |
| `user:{userId}` | إشعارات وتنبيهات المستخدم الشخصية اللحظية | يطابق معرّف التوكن `ClaimTypes.NameIdentifier` |
| `project:{projectId}` | تحديثات المشروع، التقارير اليومية، التذاكر | التحقق من عضوية المستخدم أو صلاحيات الأدمن |
| `site:{siteId}` | تحديثات الموقع الميداني، الحضور، جلسات العمل | التحقق من التكليف الميداني الحالي للمهندس بالموقع |
| `admins` | إشعارات الطوارئ، التذاكر الحرجة، والمصروفات | محصورة على `SuperAdmin`, `SystemAdmin`, `Admin` |
| `department:{departmentId}` | تنبيهات وتكليفات القسم الداخلي | محصورة على موظفي ورؤساء ذلك القسم فقط |
| `customer:{customerId}` | تحديثات خاصة بتذاكر ومشاريع شركة العميل | محصورة على مسؤولي العميل المصرح لهم |
| `ticket:{ticketId}` | المحادثة والمرفقات اللحظية لتذكرة معينة | التحقق من كون المستخدم صاحب التذكرة أو فريق الموقع المكلف |

---

### 10.12 وحدة الموارد البشرية وإدارة الموظفين والوقت الإضافي المتسلسل (HR & Overtime Enterprise Module)

تم تطوير وحدة HR متكاملة داخل منظومة MTI ERP تعتمد على العزل التام للخوادم (Server-Side Isolation):

#### 1. إدارة الموظفين (`/api/hr/employees`):
- يربط كل موظف بـ:
  - حساب المستخدم (`User`).
  - القسم (`Department`).
  - المسمى الوظيفي (`JobTitle`).
  - كود الموظف الفريد (`EmployeeCode`).
  - المدير المباشر (`ManagerId`).
  - الحالة الوظيفية (`EmploymentStatus`: `Active`, `Probation`, `OnLeave`, `Suspended`, `Terminated`, `Resigned`).
  - الراتب الأساسي وسعر الساعة (`BasicSalary`, `HourlyRate`).
- **المسارات:**
  - `GET /api/hr/employees`: استعراض وبحث الموظفين مع فلترة القسم والحالة الوظيفية.
  - `POST /api/hr/employees`: إنشاء ملف موظف جديد وربطه بحساب النظام.
  - `GET /api/hr/employees/{id}`: جلب التفاصيل الكاملة للموظف.
  - `PUT /api/hr/employees/{id}`: تعديل بيانات الموظف والراتب والمدير.

#### 2. شيتات وسجلات الحضور والانصراف (`AttendanceSheets & Records`):
- دعم 5 حالات معتمدة: `Draft`, `Submitted`, `UnderReview`, `Approved`, `Rejected`.
- دعم المرفقات بأنواعها: JPG, PNG, PDF, XLSX, DOCX عبر سحابة Backblaze B2.
- مرونة تامة: لا يشترط إدخال نصوص إجبارية؛ يمكن الاعتماد مباشرة على شيت الإكسيل أو الملف المرفوع.
- **تصدير التقارير (`GET /api/hr/attendance/export`):**
  - يدعم التصدير بترميز UTF-8 مع BOM لضمان قراءة اللغة العربية بامتياز في Excel وCSV.
  - فلترة دقيقة: حسب الموظف، القسم، المشروع، الموقع، التاريخ (من/إلى)، والحالة.

#### 3. مسار اعتماد الوقت الإضافي المتسلسل (Multi-Stage Overtime Workflow):
- البيانات الأساسية: `Employee`, `Project`, `Site`, `Date`, `RegularHours`, `OvertimeHours`, `Reason` (اختياري)، والمرفقات.
- **مسار الاعتماد التتابعي (`POST /api/overtime/{id}/stage-review`):**
  1. **تقديم الطلب (`Submitted`)** من قبل المهندس أو الموظف.
  2. **مراجعة مدير الموقع (`SiteManagerReview`)** -> التحقق من إنجاز العمل بالموقع.
  3. **مراجعة مدير القسم (`DepartmentReview`)** -> التحقق من أحقية الساعات حسب طبيعة العمل.
  4. **مراجعة الموارد البشرية (`HRReview`)** -> اعتماد الساعات واحتساب معدل الأجر.
  5. **مراجعة الحسابات (`AccountingReview`)** -> اعتماد الصرف المالي وإصدار الدفعة.
  6. **الاعتماد النهائي (`Approved`)** أو **الرفض (`Rejected`)** في أي مرحلة مع تسجيل سبب الرفض واسم المسؤول.

#### 4. لوحة تحكم الموارد البشرية (`GET /api/hr/dashboard`):
- شيتات الحضور المعلقة والمفقودة والمعتمدة والمرفوضة.
- طلبات الإضافي المعلقة بحسب كل مرحلة.
- إحصائيات حضور الموظفين ومشاريع ومواقع العمل.
- تنبيهات رباعية القنوات لحظية (SignalR, FCM, Database, Email).

---

### 10.13 بوابة العملاء والتذاكر الميدانية (Customer Portal & Ticketing Endpoints)

بوابة عزل أمني صارم (Server-Side Multi-Tenancy) تضمن عدم اطلاع أي عميل على بيانات عميل آخر أو أي بيانات داخلية:

#### 1. لوحة تحكم العميل (`GET /api/customer-portal/dashboard`):
- `MyProjects`: المشاريع المصرح للعميل بالاطلاع عليها فقط.
- `MySites`: المواقع التابعة لتلك المشاريع مع بيان المهندس الرئيسي ومدير الموقع.
- `ProjectStatus`: نسب الإنجاز وحالات المشاريع.
- `RecentDocuments`: المخططات ومحاضر التسليم المعتمدة المفتوحة للعميل (مع حجب المستندات المالية والمحاسبية الداخلية).
- `OpenTickets` & `ClosedTickets`: التذاكر المفتوحة والمغلقة الخاصة بشركة العميل فقط.
- `RecentNotifications`: إشعارات العميل اللحظية.

#### 2. فتح ومتابعة تذاكر الدعم الفني:
- `POST /api/customer-portal/tickets`: فتح تذكرة جديدة.
  - الوصف اختياري (Attachment-First)، ويمكن إرفاق صور وفيديوهات ومستندات الأعطال.
  - **الحل التلقائي للمسؤوليات:** بمجرد اختيار الموقع، يعيّن النظام المهندس الميداني الرئيسي آلياً، ويخطر مدير الموقع ومدير المشروع لحظياً عبر SignalR وFCM وDatabase وEmail.
- `GET /api/customer-portal/tickets/{id}`: عرض تفاصيل التذكرة للعميل (مع حجب الملاحظات الداخلية `IsInternalNote` تماماً).
- `POST /api/customer-portal/tickets/{id}/reply`: رد العميل على التذكرة ورفع مرفقات إضافية (يحدّث التذكرة تلقائياً إلى `InProgress` أو يعيد فتحها إن كانت مغلقة).

#### 3. واجهة الإدارة والمهندسين للتذاكر (`Admin & Staff View`):
- `GET /api/tickets/{id}/admin-view`:
  - رؤية العميل، المشروع، الموقع، المهندسين المسؤولين، سجل التكليفات (`AssignmentHistory`)، الملاحظات الداخلية والعلنية، المخطط الزمني الكامل، وتاريخ الـ SLA.
- `POST /api/tickets/{id}/assign`:
  - إعادة تعيين التذكرة لمهندس أو فريق فني محدد مع إشعار فوري لحظي.

---

### 10.14 مصفوفة تدقيق الباك أند المتكاملة (14-Step Backend Integration Audit)

تم إجراء تدقيق برمجي وأمني شامل لجميع طبقات الـ Backend لبيان درجة الجاهزية والتوافق التام مع تطبيق Flutter:

| الخطوة (Step) | المجال (Domain) | مسارات الباك أند المعتمدة (Endpoints) | حالة التنفيذ | ملاحظات التكامل لمطور الفلاتر |
| :--- | :--- | :--- | :--- | :--- |
| **Step 1** | **Authentication** | `/api/auth/login`, `/api/auth/refresh-token`, `/api/auth/logout`, `/api/auth/me`, `/api/auth/change-password`, `/api/auth/forgot-password/send-otp`, `/api/auth/forgot-password/verify-otp`, `/api/auth/forgot-password/reset` | `IMPLEMENTED` | دعم JWT مع Access & Refresh Tokens، وتكامل مع واتساب Authevo للتحقق من كلمة المرور عبر الـ OTP. |
| **Step 2** | **Users & Security** | `/api/users`, `/api/users/{id}`, `/api/users/roles`, `/api/users/permissions`, `/api/users/departments`, `/api/users/profile`, `/api/users/devices` | `IMPLEMENTED` | عزل الصلاحيات وحسابات الأجهزة والمواقع، وصلاحيات هرمية (SuperAdmin, Admin, ProjectManager, Engineer, Customer). |
| **Step 3** | **Projects & Sites** | `/api/projects`, `/api/projects/{id}`, `/api/projects/{id}/sites`, `/api/sites`, `/api/sites/{id}`, `/api/sites/{id}/assignments`, `/api/projects/{id}/members` | `IMPLEMENTED` | قيود النطاق البرمجي (Project & Site Scope)، وحساب نسب الإنجاز التلقائية، وتحديد المهندسين المسؤولين عن الموقع. |
| **Step 4** | **Field Engineering** | `/api/work-sessions`, `/api/daily-site-reports`, `/api/daily-site-reports/{id}/submit`, `/api/daily-site-reports/{id}/correction`, `/api/daily-site-reports/{id}/review`, `/api/daily-site-reports/{id}/attachments`, `/api/site-operations` | `IMPLEMENTED` | تجربة Mobile-First & Media-First، قفل التقرير المعتمد (Immutable)، دعم التعديل عبر مسار الإصدارات (Revisions)، وIdempotency Key (`ClientReportId`). |
| **Step 5** | **HR & Attendance** | `/api/hr/employees`, `/api/hr/employees/{id}`, `/api/hr/attendance-sheets`, `/api/hr/attendance/export`, `/api/hr/dashboard`, `/api/overtime`, `/api/overtime/{id}/stage-review` | `IMPLEMENTED` | شيتات الحضور وسجلاتها، وتصدير Excel/CSV بترميز UTF-8-BOM، ومسار اعتماد الإضافي المتسلسل (خماسي المراحل). |
| **Step 6** | **Accounting & Finance** | `/api/accounting/invoices`, `/api/accounting/expenses`, `/api/accounting/costs`, `/api/overtime/{id}/process-payment` | `IMPLEMENTED` | قيود مشددة: محجوبة بالكامل عن بوابة العملاء ومحصورة بفرق المحاسبة والإدارة المالية. |
| **Step 7** | **Customers & Portal** | `/api/customers`, `/api/customers/{id}/users`, `/api/customer-documents/publish`, `/api/customer-documents/unpublish`, `/api/customer-portal/dashboard`, `/api/customer-portal/projects`, `/api/customer-portal/sites`, `/api/customer-portal/documents` | `IMPLEMENTED` | كيان مستقل معزول (`CustomerUser`). القاعدة الصارمة: وصول العميل للمشروع لا يعني رؤية المستندات إلا بنشر صريح (`CustomerDocumentAccess`). |
| **Step 8** | **Ticketing System** | `/api/customer-portal/tickets`, `/api/customer-portal/tickets/{id}`, `/api/customer-portal/tickets/{id}/messages`, `/api/tickets/{id}/admin-view`, `/api/tickets/{id}/assign` | `IMPLEMENTED` | الحل التلقائي للتكليف بناءً على موقع التذكرة، إخفاء الملاحظات الداخلية (`IsInternalNote`) عن العميل، وسجل تتبع الحالات. |
| **Step 9** | **Notifications** | `/api/notifications`, `/api/notifications/{id}/read`, `/api/notifications/unread-count`, `/api/notifications/fcm-token` | `IMPLEMENTED` | إشعارات رباعية القنوات (SignalR, FCM, Database, Email) مع روابط عميقة (Deep-Links) لكل كيان. |
| **Step 10** | **SignalR Hubs** | `/hubs/project`, `/hubs/chat` | `IMPLEMENTED` | قنوات لحظية مشفرة ومحمية سيرفراتياً: `user:{id}`, `project:{id}`, `site:{id}`, `ticket:{id}`, `customer:{id}`. |
| **Step 11** | **Files & Media Pipeline** | `/api/media/upload`, `/api/media/presigned-upload`, `/api/media/finalize`, `/api/customer-portal/documents/{id}/download` | `IMPLEMENTED` | تكامل Backblaze B2، للملفات الصغيرة (API المباشر) والكبيرة (Presigned URLs)، وروابط تحميل موقوتة مؤمنة للعملاء (15 دقيقة). |
| **Step 12** | **Swagger / OpenAPI** | `/swagger/v1/swagger.json`, `/swagger/index.html` | `IMPLEMENTED` | توثيق كامل لكافة المسارات مع مخططات الـ DTOs ورموز الردود HTTP. |
| **Step 13** | **Flutter API Contract** | عقود الـ JSON، الترويسات (Headers)، ورموز الأخطاء | `IMPLEMENTED` | انظر القسم 10.17 أدناه. |
| **Step 14** | **Final Report** | تقرير الجاهزية الشامل والـ REDMA | `IMPLEMENTED` | جاهزية بنسبة 100% لبناء شاشات الموبايل في Flutter. |

---

### 10.15 إعادة تصميم تجربة الهندسة الميدانية (Mobile-First & Media-First Field Engineering)

تمت إعادة هيكلة تجربة مهندس الموقع بالكامل لإلغاء النماذج الطويلة والمعقدة:

#### 1. مسار العمل الميداني السريع (Quick Field Workflow):
```text
My Work (مهامي)
    ↓
Select Project (المشروع)
    ↓
Select Site (الموقع)
    ↓
[▶ Start Work] (بدء العمل ومؤقت الساعات)
    ↓
Select Work Type (اختيار نوع العمل الميداني)
    ↓
Capture Evidence (التقاط الأدلة المباشرة)
    ↓
[⏹ End Work] (إنهاء العمل واحتساب الساعات)
    ↓
[🚀 Submit Report] (الإرسال المباشر أو الحفظ في طابور الأوفلاين)
```

#### 2. قائمة أنواع العمل الميداني المعتمدة (Work Types):
- `Camera Installation` (تركيب كاميرات)
- `Camera Programming` (برمجة وضبط كاميرات)
- `NVR` (تسجيل وضبط NVR/DVR)
- `VMS` (منظومة إدارة الفيديو VMS)
- `Networking` (الشبكات والسويتشات والبنية التحتية)
- `Access Control` (أنظمة التحكم بالدخول والأبواب)
- `Maintenance` (الصيانة الدورية)
- `Troubleshooting` (فحص ومعالجة الأعطال)
- `Testing` (الاختبارات والفحص الفني)
- `Commissioning` (التشغيل والتسليم)
- `Other` (أعمال أخرى)

#### 3. كروت الإدخال السريع بدون كتابة نصوص إجبارية (Card-Driven UX):
- **البيانات الإلزامية فقط:** المشروع (`ProjectId`)، الموقع (`SiteId`)، التاريخ (`ReportDate`)، نوع العمل (`WorkType`)، الحالة (`WorkStatus`)، ساعات العمل (`WorkingHours`).
- **البيانات الاختيارية:** ملاحظة سريعة (`ShortNote`)، مشكلة مرصودة (`Problems`).
- **كروت الوسائط والأدلة:**
  - `[📷 Add Photos]`: التقاط صورة بالكاميرا أو اختيار صور متعددة من الاستوديو مع المعاينة والحذف قبل الرفع.
  - `[🎥 Add Video]`: تصوير فيديو قصير لحالة الموقع.
  - `[📐 Add Drawing]`: إرفاق مخططات هندسية أو رسومات CAD/PDF.
  - `[📄 Add Document]`: إرفاق مستندات، تقارير فحص، شيتات إكسيل، أو Word.
  - `[⏱ Work Hours]`: تحديد ساعات العمل بضغطة زر (+ / -).
  - `[📝 Add Note]`: كتابة ملاحظة صوتية أو نصية موجزة.

#### 4. إدارة عدم الاتصال والمزامنة الذكية (Offline Queue & Idempotency):
- في حال انقطاع الشبكة: يُحفظ التقرير والملفات محلياً في SQLite/Hive.
- يعتمد النظام **Client-Generated IDs / Idempotency Keys** (`ClientReportId` بتنسيق UUID).
- عند عودة الاتصال: يتم المزامنة التلقائية مع الخادم. إذا كان الـ `ClientReportId` مسجلاً مسبقاً، لا يتم تكرار السجل نهائياً.
- شريط تقدم رفع الوسائط: `Uploading 5/18`، `Uploaded`، `Failed`، `Retry Failed Uploads`.

#### 5. دورة حياة التقرير ومنع التعديل (Immutability & Revisions):
- الحالات: `Draft` → `Submitted` → `Reviewed` → `Approved` / `Rejected`.
- بمجرد اعتماد التقرير (`Approved`): يصبح غير قابل للتعديل نهائياً (`IsImmutable = true`).
- في حال الرفض (`Rejected`): لا يتم حذف الأدلة التاريخية مطلقاً، بل يتم إنشاء إصدار تصحيحي جديد (`Create Revision`) مع الاحتفاظ بالنسخة الأصلية وملاحظات الرفض.

---

### 10.16 ضوابط النشر وحجب المستندات لبوابة العميل (Customer Document Visibility)

تم تطبيق قاعدة الأمان الذهبية على الخادم (Server-Side Isolation):

```text
Customer Project Access = YES
        ≠
Document Visibility = YES (Default is NO / Hidden)
```

1. **العزل الافتراضي:** العميل المصرح له بمشروع لا يرى أي مستند داخلي أو مخطط أو تقرير مالي أو محاسبي.
2. **كيان النشر الصريح (`CustomerDocumentAccess`):**
   - لا يظهر أي ملف للعميل إلا إذا قام مستخدم إداري أو مهندس مكتب فني مخول بعمل **Publish to Customer** وتحديد نطاق العميل والمشروع والموقع الاختياري.
   - يتضمن الكيان: `CustomerId`, `ProjectId`, `SiteId`, `DocumentId`, `PublishedByUserId`, `PublishedAt`, `RevokedAt`, `IsVisible`.
3. **التسليم النهائي للمشروع (`Project Handover`):**
   - وصول المشروع لحالة `HandedOver` لا يفتح جميع الملفات تلقائياً.
   - يختار الأدمن صراحة حزمة التسليم (Final As-Built Drawings, Operation Manual, Warranty) ونشرها للعميل بضغطة واحدة، بينما تظل تقارير التكاليف وحسابات الربحية والمذكرات الداخلية محجوبة للأبد.
4. **أمان تحميل الملفات (Backblaze B2 Security):**
   - لا يحصل العميل على روابط B2 دائمة أو عامة مطلقاً.
   - يمر طلب التحميل عبر `GET /api/customer-portal/documents/{id}/download` ليقوم الخادم بفحص جدول `CustomerDocumentAccesses`. وبعد التحقق، يُنشئ رابط تحميل موقّعاً ينتهي بعد 15 دقيقة فقط.

---

### 10.17 عقود الـ APIs الكاملة لمطور الفلاتر (Complete Flutter Contract)

#### 1. تسجيل الدخول والمصادقة (Authentication):
- **`POST /api/auth/login`**
  - **Headers:** `Content-Type: application/json`
  - **Request Body:**
    ```json
    {
      "usernameOrEmail": "engineer@mti.com",
      "password": "Password123!",
      "fcmToken": "fcm_device_token_here",
      "deviceInfo": "Samsung Galaxy S24 Ultra"
    }
    ```
  - **Response (200 OK):**
    ```json
    {
      "accessToken": "eyJhbGciOi...",
      "refreshToken": "d8f4e2...",
      "expiresAt": "2026-11-01T18:00:00Z",
      "user": {
        "id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
        "email": "engineer@mti.com",
        "fullName": "Eng. Ahmed Mahmoud",
        "roles": ["Engineer", "SiteEngineer"],
        "permissions": ["DailyReports.Create", "DailyReports.View", "CustomerDocuments.View"]
      }
    }
    ```

#### 2. التقارير الميدانية السريعة (Field Engineering - Mobile):
- **`POST /api/daily-site-reports`**
  - **Headers:** `Authorization: Bearer <Token>`, `Content-Type: application/json`
  - **Request Body:**
    ```json
    {
      "projectId": "1a2b3c4d-...",
      "siteId": "5e6f7a8b-...",
      "reportDate": "2026-11-01",
      "workType": "Camera Installation",
      "workStatus": "InProgress",
      "workingHours": 5.5,
      "manpower": "Ahmed Mahmoud (1)",
      "workCompleted": "Installed 8 IP Cameras in Main Lobby.",
      "shortNote": "All cable terminations labeled.",
      "problems": "Need additional RJ45 connectors tomorrow.",
      "mediaFileIds": ["9f8e7d6c-...", "8b7a6c5d-..."],
      "clientReportId": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d"
    }
    ```
  - **Response (201 Created):**
    ```json
    {
      "id": "c1a2b3c4-...",
      "reportNumber": "DSR-2026-0042",
      "projectId": "1a2b3c4d-...",
      "siteId": "5e6f7a8b-...",
      "status": "Draft",
      "isImmutable": false,
      "revisionNumber": 1
    }
    ```
- **`POST /api/daily-site-reports/{id}/submit`**: نقل التقرير من مسودة إلى تقديم للاعتماد.

#### 3. رفع ملفات الوسائط (Media Upload):
- **`POST /api/media/upload` (Multipart)**
  - **Form Data:**
    - `File`: [ملف الصورة أو الفيديو]
    - `ProjectId`: `1a2b3c4d-...`
    - `SiteId`: `5e6f7a8b-...`
    - `EntityType`: `DailyReport`
  - **Response (200 OK):**
    ```json
    {
      "id": "9f8e7d6c-...",
      "originalFileName": "camera_box_installation.jpg",
      "fileSize": 3412580,
      "contentType": "image/jpeg"
    }
    ```

#### 4. بوابة العملاء - تصفح المستندات المنشورة فقط:
- **`GET /api/customer-portal/documents?projectId={projectId}`**
  - يعيد حصراً المستندات المعتمدة والمنشورة صراحة للعميل عبر `CustomerDocumentAccesses`.
- **`GET /api/customer-portal/documents/{documentId}/download`**
  - يعيد رابط B2 موقّعاً وموقوتاً لمدة 15 دقيقة:
    ```json
    {
      "downloadUrl": "https://f002.backblazeb2.com/file/mti-vault/docs/final_as_built.pdf?X-Amz-Signature=...",
      "expiresAt": "2026-11-01T15:35:00Z",
      "fileName": "final_as_built.pdf",
      "isB2Authorized": true
    }
    ```

#### 5. فتح ومتابعة التذاكر (Customer Ticketing):
- **`POST /api/customer-portal/tickets`**
  - **Request Body:**
    ```json
    {
      "projectId": "1a2b3c4d-...",
      "siteId": "5e6f7a8b-...",
      "categoryId": "cctv-cat-id-...",
      "subject": "Camera 04 in Entrance is offline",
      "description": "Video stream dropped after power fluctuation.",
      "priority": "High",
      "attachmentMediaFileIds": ["media-id-1"]
    }
    ```
  - يقوم الخادم بربط التذكرة بالمهندس المسؤول عن الموقع فورياً، وإرسال تنبيهات لحظية لمدير الموقع والمهندس عبر SignalR وFCM وEmail.

---

## 🏁 الخلاصة واعتماد الوثيقة

> **بهذا التحديث الشامل (V4.0)، أصبحت منظومة MTI Enterprise Solutions منصة ERP هندسية متكاملة للأنظمة الأمنية تغطي دورة العمل من الألف إلى الياء: إدارة المستخدمين والأمان، المصادقة المتعددة واستعادة الحساب بالواتساب (Authevo OTP)، التقارير الميدانية السريعة بالوسائط (Mobile & Media-First بدون نماذج طويلة)، طابور الأوفلاين الذكي ومفتاح الـ Idempotency، جلسات العمل وساعات الإنجاز، الحضور والانصراف وشيتات Excel/PDF، مسار الوقت الإضافي خماسي المراحل، وبوابة العملاء المعزولة والتذاكر الذكية، مع مصفوفة حجب ونشر المستندات الصارمة.**



