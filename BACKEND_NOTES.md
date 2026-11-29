# ملاحظات الباك إند — تطبيق MtiesMob

> **ملاحظة:** تم مسح الملاحظات السابقة بعد إغلاقها، وهذه القائمة تحتوي فقط على المشاكل الجديدة المكتشفة أثناء الاختبار الفعلي.

---

## 1. فشل تعديل بيانات وصلاحيات المستخدم (`PUT /api/Users/{id}`)

* **الوصف:** عند إرسال طلب تعديل بيانات مستخدم (`UpdateUserRequest`) إلى `PUT /api/Users/{id}`، يرد الخادم بخطأ **`500 Internal Server Error`** مع الرسالة:
  > `حدث خطأ داخلي أثناء معالجة الطلب`
* **مثال الـ Payload المُرسل من التطبيق:**
  ```json
  {
    "firstName": "...",
    "lastName": "...",
    "phoneNumber": "...",
    "jobTitle": "...",
    "isActive": true,
    "roles": ["SiteEngineer"],
    "permissions": []
  }
  ```
* **المطلوب من الباك إند:** مراجعة الـ Exception / StackTrace في endpoint `PUT /api/Users/{id}` لمعرفة سبب الفشل الداخلي (سواء في تحديث `roles` أو `permissions` أو حقول المستخدم) وإصلاحه.

---

## 2. خطأ Circular Dependency عند اعتماد التقرير اليومي (`POST /api/daily-site-reports/{id}/review`)

* **الوصف:** عند اعتماد تقرير يومي (`status: "Approved"`), يفشل الحفظ في قاعدة البيانات (Entity Framework Core) بالرسالة التالية:
  > `Error saving review changes: Unable to save changes because a circular dependency was detected in the data to be saved: 'Document [Added] -> ForeignKeyConstraint { 'DocumentId' } DocumentVersion [Added] -> ForeignKeyConstraint { 'CurrentVersionId' } Document [Added]'`
* **السبب:** إضافة `Document` و`DocumentVersion` في `SaveChangesAsync()` واحدة مع وجود `CurrentVersionId` يشير إلى `DocumentVersion` في نفس الوقت الذي يشير فيه `DocumentId` إلى `Document`.
* **المطلوب من الباك إند:** حفظ `Document` أولاً (`CurrentVersionId = null`) مع `DocumentVersion` داخل Transaction، ثم تعيين `Document.CurrentVersionId = version.Id` واستدعاء `SaveChangesAsync()` مرة ثانية.

