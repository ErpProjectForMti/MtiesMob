/// Isolated, reproducible synthetic test data fixtures for MtiesMob QA Suite.
/// NEVER references production user IDs, tokens, or real customer data.
class QaTestFixtures {
  QaTestFixtures._();

  // ── Users (All 7 Active Roles + Boundary/Inactive) ─────────────────────────
  static Map<String, dynamic> get generalManagerJson => {
        'id': 'qa-user-gm-001',
        'email': 'qa.gm@mti-test.local',
        'firstName': 'أحمد',
        'lastName': 'المنصور',
        'fullName': 'أحمد المنصور',
        'isActive': true,
        'roles': ['GeneralManager'],
        'permissions': <String>[],
        'profilePictureUrl': '/api/users/qa-user-gm-001/avatar',
      };

  static Map<String, dynamic> get projectManagerJson => {
        'id': 'qa-user-pm-002',
        'email': 'qa.pm@mti-test.local',
        'fullName': 'محمود سالم',
        'isActive': true,
        'roles': ['ProjectManager'],
        'permissions': [
          'Attendance.Review',
          'Approvals.View',
          'Projects.Manage',
        ],
      };

  static Map<String, dynamic> get siteEngineerJson => {
        'id': 'qa-user-eng-003',
        'email': 'qa.eng@mti-test.local',
        'fullName': 'كريم طارق',
        'isActive': true,
        'roles': ['SiteEngineer'],
        'permissions': ['Reports.Create', 'Documents.Upload'],
        'profilePictureUrl': 'https://cdn.mti-test.local/avatars/eng.jpg',
      };

  static Map<String, dynamic> get accountantJson => {
        'id': 'qa-user-acc-006',
        'email': 'qa.acc@mti-test.local',
        'fullName': 'سارة علي',
        'isActive': true,
        'roles': ['Accounting'],
        'permissions': [
          'Accounting.ViewInvoices',
          'Invoices.Create',
          'Invoices.Manage',
          'Expenses.Approve',
          'Overtime.Process',
        ],
      };

  static Map<String, dynamic> get customerJson => {
        'id': 'qa-user-cust-007',
        'email': 'qa.client@mti-test.local',
        'fullName': 'شركة النيل للمقاولات',
        'isActive': true,
        'isCustomerUser': true,
        'customerId': 'qa-customer-001',
        'roles': ['Customer'],
        'permissions': <String>[],
      };

  // ── Tasks (Normal, Numeric Enum Boundary, Malformed) ───────────────────────
  static Map<String, dynamic> get normalTaskJson => {
        'id': 'qa-task-001',
        'title': '[QA-SYNTH] تركيب كاميرات البوابة الرئيسية',
        'description': 'تركيب 4 كاميرات IP مع كابلات Cat6',
        'status': 'InProgress',
        'priority': 'High',
        'progressPercentage': 55,
        'dueAt': '2026-12-20T14:00:00Z',
        'isOverdue': false,
        'projectId': 'qa-proj-001',
        'projectName': '[QA-SYNTH] مشروع المحطة المركزية',
        'siteId': 'qa-site-001',
        'siteName': 'الموقع الشمالي',
        'assignedToUserId': 'qa-user-eng-003',
        'assignedToName': 'كريم طارق',
      };

  static Map<String, dynamic> get criticalNumericTaskJson => {
        'id': 'qa-task-002',
        'title': '[QA-SYNTH] إصلاح عطل لوحة التحكم الرئيسية',
        'status': 4, // Review
        'priority': 4, // Critical
        'progressPercentage': 100,
        'isOverdue': true,
        'assignedToTeamId': 'qa-team-juniors',
        'assignedToTeamName': 'juniors',
      };

  static Map<String, dynamic> get malformedTaskJson => {
        'id': null,
        'title': null,
        'status': null,
        'priority': null,
        'progressPercentage': null,
      };

  // ── Attendance (Normal, Zero/Absent Boundary, Edge) ────────────────────────
  static Map<String, dynamic> get normalAttendanceJson => {
        'id': 'qa-att-001',
        'userId': 'qa-user-eng-003',
        'employeeName': 'كريم طارق',
        'date': '2026-12-15T00:00:00',
        'checkIn': '2026-12-15T07:00:00.2007167', // UTC-naive -> 9:00 AM Egypt
        'checkOut': '2026-12-15T17:00:00.422148', // UTC-naive -> 7:00 PM Egypt
        'status': 'Present',
        'workingHours': 10.0,
        'overtimeHours': 2.0,
        'projectId': 'qa-proj-001',
        'projectName': '[QA-SYNTH] مشروع المحطة المركزية',
      };

  static Map<String, dynamic> get absentAttendanceJson => {
        'id': 'qa-att-002',
        'userId': 'qa-user-eng-003',
        'date': '2026-12-14T00:00:00',
        'status': 'Absent',
        'workingHours': 0.0,
        'regularHours': 0.0,
        'overtimeHours': 0.0,
      };

  static Map<String, dynamic> get invertedOvertimeAttendanceJson => {
        'id': 'qa-att-003',
        'userId': 'qa-user-eng-003',
        'date': '0001-01-01T00:00:00',
        'status': 'Present',
        'workingHours': 4.0,
        'overtimeHours': 6.0, // Invalid > workingHours boundary
      };
}
