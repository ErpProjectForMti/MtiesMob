# 🛠️ MTI Engineering Solutions — Backend Production Requirements Specification
> **المستند الرسمي والمواصفات الفنية الموجهة لفريق الواجهة الخلفية (Backend & DevOps Teams)**  
> يوضح هذا المستند بدقة كل ما يتطلبه تطبيق Flutter Mobile & Web للعمل بكامل طاقته التشغيلية والإنتاجية دون أي عوائق.

---

## 📑 فهرس المحتويات (Table of Contents)
1. [بيئة التشغيل وإعدادات الخادم والشبكة (Server, CORS & SSL)](#1-بيئة-التشغيل-وإعدادات-الخادم-والشبكة)
2. [هيكل الاستجابة الموحد ورموز الأخطاء (Response Envelope & Errors)](#2-هيكل-الاستجابة-الموحد-ورموز-الأخطاء)
3. [نظام المصادقة وعزل صلاحيات المهندسين (Auth & User Scoping)](#3-نظام-المصادقة-وعزل-صلاحيات-المهندسين)
4. [خدمة تسجيل أجهزة الموبايل لـ Firebase (FCM Push Notifications)](#4-خدمة-تسجيل-أجهزة-الموبايل-لـ-firebase)
5. [بوابة SignalR للاتصال اللحظي (`/hubs/project`)](#5-بوابة-signalr-للاتصال-اللحظي)
6. [نقطة المزامنة الذكية المركزية (Centralized Smart Sync API)](#6-نقطة-المزامنة-الذكية-المركزية)
7. [خدمة إدارة المشروعات والمواقع الميدانية (Projects & Sites API)](#7-خدمة-إدارة-المشروعات-والمواقع-الميدانية)
8. [خدمة المهام وتحديث نسب الإنجاز (Field Tasks API)](#8-خدمة-المهام-وتحديث-نسب-الإنجاز)
9. [خدمة التقارير الميدانية اليومية (Daily Site Reports API)](#9-خدمة-التقارير-الميدانية-اليومية)
10. [خدمة وسائط التخزين السحابي (Media & Storage API)](#10-خدمة-وسائط-التخزين-السحابي)
11. [المستندات الهندسية وقاعدة الـ 24 ساعة (Documents & Drawings)](#11-المستندات-الهندسية-وقاعدة-الـ-24-ساعة)
12. [بيانات التهيئة الأولية المطلوبة في قاعدة البيانات (Database Seeding)](#12-بيانات-التهيئة-الأولية-المطلوبة)

---

## 1. بيئة التشغيل وإعدادات الخادم والشبكة

### أ. شهادات الأمان والتشفير (SSL/TLS):
* يجب أن تكون جميع الاتصالات عبر بروتوكول `HTTPS` الآمن (TLS 1.2 أو TLS 1.3).
* لا يسمح بمسارات `HTTP` غير مشفرة لتفادي حظر تطبيقات الموبايل الحديثة (Android Network Security Config & iOS ATS).

### ب. إعدادات مشاركة الموارد عبر الأصول (CORS Policy للويب):
تطبيق الويب (Flutter Web) يتطلب تفعيل CORS بشكل صريح وكامل مع دعم الـ Credentials:
```csharp
// Program.cs في ASP.NET Core
builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowFlutterClients", policy =>
    {
        policy.WithOrigins(
            "https://mticompany.runasp.net",
            "http://localhost:5000",
            "http://localhost:8080",
            "http://localhost:3000"
        )
        .AllowAnyHeader()
        .AllowAnyMethod()
        .AllowCredentials(); // ضروري جداً لـ SignalR و JWT
    });
});
```

---

## 2. هيكل الاستجابة الموحد ورموز الأخطاء

يعتمد تطبيق Flutter على الغلاف الموحد القياسي (Standard Envelope):

### نموذج الاستجابة الناجحة (200 OK / 201 Created):
```json
{
  "success": true,
  "message": "تمت العملية بنجاح.",
  "data": { ... },
  "errors": [],
  "traceId": "00-82baa63f82bcefe9762811220f163338-b13edf3d562dadda-00"
}
```

### نموذج استجابة الخطأ (400 Bad Request / 401 / 403 / 500):
```json
{
  "success": false,
  "message": "بيانات الدخول غير صحيحة أو تم إيقاف الحساب.",
  "data": null,
  "errors": [
    "اسم المستخدم أو كلمة المرور غير صحيحة."
  ],
  "traceId": "00-82baa63f82bcefe9762811220f163338-b13edf3d562dadda-00"
}
```

---

## 3. نظام المصادقة وعزل صلاحيات المهندسين

### أ. تسجيل الدخول (`POST /api/auth/login`):
* **Body:**
```json
{
  "email": "engineer@mti.com",
  "password": "Engineer@MTI2026!"
}
```
* **المطلوب إرجاعه في الـ `data`:**
  - `accessToken`: JWT صالح لمدة **ساعتين** على الأقل لتجنب كثرة التجديد.
  - `refreshToken`: سلسلة عشوائية آمنة صالحة لمدة **30 يوماً**.
  - `expiresAt`: تاريخ ووقت انتهاء الصلاحية بتوقيت UTC ISO-8601.
  - `user`: كائن يحتوي على (`id`, `email`, `firstName`, `lastName`, `fullName`, `phoneNumber`, `roles`, `permissions`).
  - `assignedProjectIds`: مصفوفة معرّفات المشاريع المخصصة للمهندس `List<Guid>`.
  - `assignedSiteIds`: مصفوفة معرّفات المواقع الميدانية المخصصة `List<Guid>`.

### ب. تجديد التوكن التلقائي (`POST /api/auth/refresh-token`):
* **Body:** `{"refreshToken": "string"}`
* **المطلوب:** يعيد نفس هيكل الـ `login` مع توكن جديد دون طلب إعادة تسجيل الدخول.

### ج. تسجيل الخروج (`POST /api/auth/logout`):
* **Body:** `{"refreshToken": "string"}`
* **المطلوب:** إبطال (Revoke) الـ Refresh Token في قاعدة البيانات وجعله غير صالح.

### د. مبدأ العزل على مستوى الخادم (Server-Side Scoping):
* عند استدعاء `GET /api/projects` من قبل حساب يحمل دور `Engineer`، يجب أن يعيد الخادم **المشاريع المسندة له فقط** في `assignedProjectIds`.
* نفس الشيء ينطبق على `GET /api/sites`، و `GET /api/tasks`، و `GET /api/chat/conversations`.

---

## 4. خدمة تسجيل أجهزة الموبايل لـ Firebase (FCM Push Notifications)

> ⚠️ **إضافة ضرورية مطلوبة في الباك أند:**
لإرسال إشعارات الـ Push Notifications للموبايل عند إغلاق التطبيق، يحتاج الباك أند لنقطة اتصال لتسجيل رمز الـ FCM Token الخاص بجهاز المهندس:

### Endpoint مقترح لتسجيل جهاز المهندس:
* **المسار:** `POST /api/notifications/devices` (أو `POST /api/user/device-token`)
* **Headers:** `Authorization: Bearer <TOKEN>`
* **Request Body:**
```json
{
  "deviceToken": "fcm_token_from_flutter_client_string...",
  "platform": "Android", // أو "iOS" أو "Web"
  "deviceName": "CPH2743 / Samsung S24"
}
```
* **السلوك المطلوب في الباك أند:**
  1. حفظ الـ `deviceToken` مرتبطاً بـ `userId`.
  2. إرسال Push Notification عبر مكتبة `FirebaseAdmin` في C# في الحالات التالية:
     - عند تكليف المهندس بمهمة جديدة (`TaskCreated`).
     - عند تجاوز موعد مهمة نهائي (`TaskOverdue`).
     - عند استلام رسالة شات جديدة والمستخدم غير متصل بـ SignalR.
     - عند اعتماد أو رفض تقرير موقع يومي.

---

## 5. بوابة SignalR للاتصال اللحظي (`/hubs/project`)

* **المسار:** `https://mtiapi.runasp.net/hubs/project`
* **المصادقة:** دعم تمرير التوكن عبر الـ Query Parameter لعميل الموبايل والويب:
  `?access_token=<JWT_TOKEN>`

### دوال الـ Hub المطلوبة على الخادم (Client-to-Server):
| الدالة (Method) | المعاملات (Parameters) | الوظيفة |
|---|---|---|
| `JoinConversation` | `string conversationId` | إضافة الـ Connection إلى Group المحادثة. |
| `LeaveConversation`| `string conversationId` | إزالة الـ Connection من Group المحادثة. |
| `StartTyping` | `string conversationId` | إرسال حدث `TypingStarted` لباقي أطراف المحادثة. |
| `StopTyping` | `string conversationId` | إرسال حدث `TypingStopped`. |
| `AcknowledgeDelivery`| `string messageId, string conversationId` | إرسال إشعار بوصول الرسالة للمرسل (`MessageDelivered`). |
| `JoinProject` | `string projectId` | الانضمام لقناة تحديثات المشروع. |
| `JoinSite` | `string siteId` | الانضمام لتحديثات الموقع الميداني. |

### الأحداث التي يجب أن يطلقها الخادم إلى التطبيق (Server-to-Client):
| الحدث (Event) | المعاملات (Payload) | التوقيت |
|---|---|---|
| `MessageCreated` | `MessageDto` كامل | عند إرسال أي رسالة شات جديدة في المحادثة. |
| `MessageRead` | `{ conversationId, userId, readAt }` | عند فتح الطرف الآخر للمحادثة واستدعاء `/read`. |
| `MessageDelivered` | `{ messageId, conversationId, recipientUserId, deliveredAt }` | عند استلام التطبيق للرسالة. |
| `TypingStarted` | `{ conversationId, userId }` | عندما يبدأ الطرف الآخر بالكتابة. |
| `TypingStopped` | `{ conversationId, userId }` | عند توقف الطرف الآخر عن الكتابة. |
| `UserOnline` | `{ userId, timestamp }` | عند اتصال أي مستخدم بالـ Hub. |
| `UserOffline` | `{ userId, timestamp }` | عند انقطاع اتصال المستخدم. |
| `NotificationCreated` | `NotificationDto` | عند إنشاء أي إشعار إداري أو ميداني للمستخدم. |

### إعدادات المهلة وتفادي الانقطاع (Heartbeat & KeepAlive):
```csharp
// Program.cs
builder.Services.AddSignalR(hubOptions =>
{
    hubOptions.KeepAliveInterval = TimeSpan.FromSeconds(15);
    hubOptions.ClientTimeoutInterval = TimeSpan.FromSeconds(60);
    hubOptions.HandshakeTimeout = TimeSpan.FromSeconds(15);
});
```

---

## 6. نقطة المزامنة الذكية المركزية (Centralized Smart Sync API)

صُممت خصيصاً لمعالجة مشكلات انقطاع شبكة الهاتف في المواقع الإنشائية.

* **المسار:** `GET /api/sync?since={isoUtcTimestamp}`
* **مثال الاستدعاء:** `GET /api/sync?since=2026-10-28T14:30:00Z`
* **الاستجابة المطلوبة (200 OK):**
```json
{
  "serverTimestamp": "2026-10-28T16:30:00.000Z",
  "newMessages": [
    { /* جميع الرسائل الواردة أثناء فترة انقطاع الإنترنت */ }
  ],
  "newNotifications": [
    { /* كافة الإشعارات الفائتة */ }
  ],
  "updatedTasks": [
    { /* أي مهام تم تعديل نسب إنجازها أو حالتها */ }
  ],
  "projectChanges": [
    { /* التحديثات في نسب إنجاز المشروعات المخصصة */ }
  ]
}
```

---

## 7. خدمة إدارة المشروعات والمواقع الميدانية

### المشروعات (`/api/projects`):
* `GET /api/projects`: يعيد مشروعات المهندس الحالية بنظام الـ Paging.
* `GET /api/projects/{id}`: تفاصيل المشروع بالكامل.
* `GET /api/projects/{id}/sites`: قائمة المواقع التابعة لهذا المشروع.

### المواقع الميدانية (`/api/sites`):
* `GET /api/sites`: يعيد كافة المواقع التابعة لمشروعات المهندس.
* `GET /api/sites/{id}`: بيانات الموقع وتفاصيل المهندسين المعينين به.

---

## 8. خدمة المهام وتحديث نسب الإنجاز (Field Tasks API)

### أ. استعراض المهام (`GET /api/tasks`):
* يدعم الـ Query Parameters:
  - `status`: (`Pending`, `InProgress`, `Completed`, `Cancelled`)
  - `priority`: (`Low`, `Medium`, `High`, `Urgent`)
  - `projectId`: معرّف المشروع.
  - `siteId`: معرّف الموقع.
* الحقول الإلزامية في كل مهمة:
  - `id`, `title`, `description`, `status`, `priority`, `progressPercentage`, `dueAt`, `isOverdue`, `projectName`, `siteName`.

### ب. تحديث حالة ونسبة إنجاز المهمة الميدانية:
* **المسار:** `PUT /api/tasks/{id}/status`
* **Request Body:**
```json
{
  "status": "InProgress",
  "progressPercentage": 75,
  "notes": "تم الانتهاء من صب خرسانة الأعمدة وجاري المعالجة بالمياه لمدة 7 أيام."
}
```
* **السلوك المطلوب:**
  1. تحديث نسبة الإنجاز وحالة المهمة.
  2. تسجيل الملاحظة في سجل تدقيق المهمة (Task Audit Trail / History).
  3. إطلاق إشعار SignalR لمدير المشروع المسؤول عن هذا الموقع.

---

## 9. خدمة التقارير الميدانية اليومية (Daily Site Reports API)

### أ. إنشاء مسودة التقرير اليومي:
* **المسار:** `POST /api/dailysitereports`
* **Request Body:**
```json
{
  "projectId": "1264f3b2-954e-4c49-a5e9-be85b0c2bd25",
  "siteId": "7bac3b68-cbe7-4c29-a466-63fbaedb2391",
  "reportDate": "2026-10-28T00:00:00Z",
  "weather": "مشمس - معتدل 28° مئوية",
  "workersCount": 25,
  "manpower": "8 حدادين، 10 نجارين، 5 عمال، 2 فنيين",
  "workCompleted": "استكمال حدادة السقف وصب الأعمدة",
  "workInProgress": "تركيب شدات النجارة ومعالجة الخرسانة",
  "materialsReceived": "توريد 10 أطنان حديد عز، 300 شيكارة أسمنت",
  "materialsUsed": "استهلاك 6 أطنان حديد و 150 شيكارة أسمنت",
  "equipment": "خلاطة ميكانيكية، ونش رفع، هزاز خرسانة",
  "safetyNotes": "التزام تام بارتداء مهمات الوقاية الشخصية (PPE)",
  "tomorrowPlan": "استدعاء الاستشاري لاستلام حدادة السقف",
  "problems": "لا توجد معوقات جوهرية",
  "mediaFileIds": [
    "b8c9d0e1-0000-0000-0000-000000000000"
  ]
}
```

### ب. تقديم التقرير للاعتماد الإداري:
* **المسار:** `POST /api/dailysitereports/{id}/submit`
* **السلوك المطلوب:**
  - تحويل حالة التقرير من `Draft` إلى `Submitted`.
  - قفل التقرير لمنع تعديل البيانات الأساسية من قبل المهندس الميداني بعد الإرسال.
  - إرسال إشعار لحظي (In-App + Push Notification) لمدير المشروع والمكتب الفني لمراجعة واعتماد التقرير.

---

## 10. خدمة وسائط التخزين السحابي (Media & Storage API)

* **المسار:** `POST /api/media/upload`
* **نوع المحتوى:** `multipart/form-data`
* **المدخلات:**
  - `file`: الملف الثنائي (File Stream).
  - `entityType`: `"DailySiteReport"` أو `"ChatMessage"` أو `"Document"`.
  - `entityId`: (اختياري) معرّف الكيان المرتبط.
  - `purpose`: `"report_photo"` أو `"chat_media"` أو `"document_attachment"`.
* **الاستجابة المطلوبة (200 OK):**
```json
{
  "id": "b8c9d0e1-0000-0000-0000-000000000000",
  "originalFileName": "site_photo_roof_20261028.jpg",
  "contentType": "image/jpeg",
  "fileSize": 3450200,
  "downloadUrl": "https://f005.backblazeb2.com/file/mti-bucket/reports/site_photo_roof.jpg",
  "createdAt": "2026-10-28T16:40:00Z"
}
```
* **المتطلبات الهندسية:**
  - ضبط حد الرفع الأقصى للملفات (`MaxRequestBodySize`) في ASP.NET Core إلى **100 ميجابايت** لدعم الصور عالية الدقة والمخططات الهندسية.
  - روابط التحميل عبر Backblaze B2 تكون محمية بروابط موقعة مؤقتة (Pre-Signed URLs) تنتهي بعد ساعتين إلى 4 ساعات.

---

## 11. المستندات الهندسية وقاعدة الـ 24 ساعة (Documents & Drawings)

* **جلب المستندات:** `GET /api/documents?projectId={guid}`
* **قاعدة الـ 24 ساعة الهندسية (24-Hour Edit Window):**
  - الخادم يسمح بتعديل أو حذف أو استبدال ملف المستند خلال **24 ساعة فقط** من توقيت الرفع `createdAt`.
  - بعد انقضاء الـ 24 ساعة، يجب أن يعيد الخادم رفضاً بكود `400 Bad Request` بالرسالة: `"انتهت المهلة المسموح بها لتعديل هذا المستند (24 ساعة). يرجى تقديم إصدار جديد v2.0"`.

---

## 12. بيانات التهيئة الأولية المطلوبة في قاعدة البيانات (Database Seeding)

لضمان عمل بيئة الاختبار وتجربة التطبيق بدون شاشات فارغة:
1. **المشاريع والمواقع:**
   - ربط حساب `engineer@mti.com` رسمياً بمشروعين على الأقل (مثلاً: "مشروع أبراج النرجس الجديدة"، "مشروع مول العاصمة الطبي").
   - تخصيص موقعين ميدانيين لكل مشروع بحالة `Active`.
2. **المهام الأولية:**
   - إنشاء مهمتين للمهندس بحالة `InProgress` وواحدة بحالة `Pending` مع تاريخ استحقاق مستقبلي.
3. **قنوات الشات:**
   - توفير محادثة فردية واحدة على الأقل بين المهندس وحساب الإدارة `MTI Administrator` لضمان ظهور الرسائل فور تسجيل الدخول.
4. **تأكيد حسابات الاختبار:**
   - `engineer@mti.com` / `Engineer@MTI2026!` (دور: Engineer)
   - `pm@mti.com` / `Pm@MTI2026!` (دور: ProjectManager)
   - `tech@mti.com` / `Tech@MTI2026!` (دور: TechnicalOffice)
   - `admin@mti.com` / `Admin@MTI2026!` (دور: Admin)

---
**فريق تطوير النظم وتطبيقات الهواتف الذكية — MTI Engineering Solutions © 2026**
