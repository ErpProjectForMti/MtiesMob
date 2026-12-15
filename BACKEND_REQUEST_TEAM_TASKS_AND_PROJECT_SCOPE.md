# طلب تعديل باك إند: مهام الفرق (`AssignedToTeamId`) ونطاق المشاريع (2026-12-15)

## 1. إسناد المهمة لفريق (`AssignedToTeamId`) لا يظهر لأعضاء الفريق ❌

### المشكلة
عند إنشاء مهمة وإسنادها لفريق (مثلاً فريق `juniors`) عبر `POST /api/tasks` بإرسال `assignedToTeamId` (بدون `assignedToUserId`)، المهمة تُحفظ في قاعدة البيانات، لكن **أعضاء الفريق لا يرون المهمة إطلاقاً** عند فتح شاشة المهام، ولا يصلهم أي إشعار.

### السبب في الكود (`TasksController.cs`)
1. **`GET /api/tasks` (سطر 222–227):**
   الاستعلام للمستخدم غير الأدمن يفلتر فقط على:
   ```csharp
   query = query.Where(t =>
       t.AssignedToUserId == userId
       || managedProjectIds.Contains(t.ProjectId)
       || (t.SiteId.HasValue && authorizedSiteIds.Contains(t.SiteId.Value))
       || t.Assignments.Any(a => a.UserId == userId));
   ```
   ولا يتحقق من `t.AssignedToTeamId` مقابل الفرق النشطة المنتمي لها المستخدم (`TeamMembers`).

2. **`POST /api/tasks` (سطر 78 و 176) و `PUT /api/tasks/{id}` (سطر 448):**
   إضافة `TaskAssignment` و `ProjectMember` و `SiteAssignment`/`SiteMember` وإرسال الإشعار (`NotifyTaskAssignedAsync` + SignalR `BroadcastToUserAsync`) كلها مكتوبة داخل `if (dto.AssignedToUserId.HasValue)` فقط، ولا تُنفَّذ عند إسناد المهمة لفريق (`dto.AssignedToTeamId.HasValue`).

### المطلوب تنفيذه في `TasksController.cs`
1. **في `GET /api/tasks`:**
   جلب الفرق النشطة للمستخدم:
   ```csharp
   var userTeamIds = await _dbContext.TeamMembers
       .Where(tm => tm.UserId == userId && tm.IsActive && tm.LeftAt == null)
       .Select(tm => tm.TeamId)
       .ToListAsync(cancellationToken);
   ```
   وإضافة الشرط في الـ `Where`:
   ```csharp
   || (t.AssignedToTeamId.HasValue && userTeamIds.Contains(t.AssignedToTeamId.Value))
   ```
2. **في `GET /api/tasks/{id}` وتحديث حالة/تقدم المهمة (`PATCH/PUT status`):**
   السماح لعضو الفريق المسندة إليه المهمة بعرض تفاصيلها وتحديث حالتها ونسبة إنجازها بدون `403`.
3. **في `POST /api/tasks` (و `PUT /api/tasks/{id}` عند تغيير `AssignedToTeamId`):**
   إذا كان `dto.AssignedToTeamId.HasValue`:
   - جلب الأعضاء النشطين في الفريق (`TeamMembers` حيث `TeamId == dto.AssignedToTeamId && IsActive && LeftAt == null`).
   - التأكد من عضويتهم في المشروع (`ProjectMembers`) والموقع (`SiteMembers`/`SiteAssignments` إن وجد `SiteId`) مثل الإسناد الفردي.
   - إرسال `NotifyTaskAssignedAsync` + SignalR `TaskAssigned` لكل عضو في الفريق (عدا منشئ المهمة).
   - (اختياري لكن مفيد) إرجاع `assignedToTeamName` مع `assignedToTeamId` في استجابة `GET /api/tasks` و `GET /api/tasks/{id}` لظهور اسم الفريق مباشرة على كارت المهمة.

---

## 2. ملاحظة أمنية على `allActive=true` في `ProjectsController` و `TasksController` ⚠️
- في `ProjectsController.cs` (سطر 79) وفي `TasksController.cs` (سطر 218):
  تمرير `?allActive=true` في الاستعلام يتجاوز فحص `authorizedProjectIds` / `authorizedSiteIds` ويُرجع كل المشاريع أو المهام النشطة لأي مستخدم غير أدمن.
- **المطلوب:** قصر `allActive=true` على المدير العام / الأدمن فقط (أو تطبيقه دائماً **داخل** نطاق `authorizedProjectIds` للمستخدم غير الأدمن).
