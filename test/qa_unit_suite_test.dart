import 'package:flutter_test/flutter_test.dart';
import 'package:mti_engineering_solution/core/constants/api_constants.dart';
import 'package:mti_engineering_solution/core/utils/date_helper.dart';
import 'package:mti_engineering_solution/features/attendance/data/attendance_models.dart';
import 'package:mti_engineering_solution/features/auth/data/user_model.dart';
import 'package:mti_engineering_solution/features/tasks/data/task_model.dart';
import 'fixtures/qa_test_fixtures.dart';

void main() {
  group('DateHelper — UTC-Naive & Boundary Parsing', () {
    test('treats timezone-naive ISO datetime as UTC and converts to local', () {
      const naiveIso = '2026-12-15T10:30:00';
      const utcIso = '2026-12-15T10:30:00Z';
      final parsedNaive = DateHelper.parseSafeDateTime(naiveIso);
      final parsedUtc = DateHelper.parseSafeDateTime(utcIso);

      expect(parsedNaive, isNotNull);
      expect(parsedUtc, isNotNull);
      expect(parsedNaive, equals(parsedUtc));
    });

    test('handles 7-digit ASP.NET fractional seconds cleanly', () {
      final dt = DateHelper.parseSafeDateTime('2026-12-15T14:56:49.2007167');
      expect(dt, isNotNull);
      expect(dt!.year, 2026);
      expect(dt.month, 12);
    });

    test('rejects null, empty, 0001-01-01, pre-2000, and garbage strings', () {
      expect(DateHelper.parseSafeDateTime(null), isNull);
      expect(DateHelper.parseSafeDateTime(''), isNull);
      expect(DateHelper.parseSafeDateTime('0'), isNull);
      expect(DateHelper.parseSafeDateTime('0001-01-01T00:00:00'), isNull);
      expect(DateHelper.parseSafeDateTime('1999-06-15T12:00:00Z'), isNull);
      expect(DateHelper.parseSafeDateTime('not-a-valid-date'), isNull);
    });

    test('formats 12-hour Arabic time with ص and م', () {
      final morning = DateTime(2026, 12, 15, 9, 5);
      final evening = DateTime(2026, 12, 15, 16, 45);
      expect(DateHelper.formatTime12h(morning), '9:05 ص');
      expect(DateHelper.formatTime12h(evening), '4:45 م');
      expect(DateHelper.formatTime12h('invalid'), '');
    });

    test('parses epoch seconds and epoch milliseconds accurately', () {
      final fromSec = DateHelper.parseSafeDateTime(1765794600);
      final fromMs = DateHelper.parseSafeDateTime(1765794600000);
      expect(fromSec, isNotNull);
      expect(fromMs, equals(fromSec));
    });
  });

  group('UserModel — Roles, Permissions & Avatar URLs', () {
    test('GeneralManager has full admin & delete privileges and relative avatar prefix', () {
      final gm = UserModel.fromJson(QaTestFixtures.generalManagerJson);
      expect(gm.isGeneralManager, isTrue);
      expect(gm.isAdmin, isTrue);
      expect(gm.canDelete, isTrue);
      expect(gm.hasPermission('Any.Permission'), isTrue);
      expect(
        gm.avatarUrl,
        '${ApiConstants.baseUrl}/api/users/qa-user-gm-001/avatar',
      );
    });

    test('SiteEngineer is non-admin and keeps absolute avatar URL intact', () {
      final eng = UserModel.fromJson(QaTestFixtures.siteEngineerJson);
      expect(eng.isEngineer, isTrue);
      expect(eng.isAdmin, isFalse);
      expect(eng.canDelete, isFalse);
      expect(eng.hasPermission('reports.create'), isTrue);
      expect(eng.hasPermission('Invoices.Manage'), isFalse);
      expect(eng.avatarUrl, 'https://cdn.mti-test.local/avatars/eng.jpg');
    });

    test('Accountant has invoice and expense permissions without admin bypass', () {
      final acc = UserModel.fromJson(QaTestFixtures.accountantJson);
      expect(acc.isAccounting, isTrue);
      expect(acc.isAdmin, isFalse);
      expect(acc.hasPermission('Invoices.Manage'), isTrue);
      expect(acc.hasPermission('Expenses.Approve'), isTrue);
      expect(acc.hasPermission('Attendance.Approve'), isFalse);
    });

    test('Customer role routes to customer portal flag', () {
      final cust = UserModel.fromJson(QaTestFixtures.customerJson);
      expect(cust.isCustomer, isTrue);
      expect(cust.isAdmin, isFalse);
      expect(cust.customerId, 'qa-customer-001');
    });
  });

  group('TaskModel — Statuses, Priorities & Malformed Resilience', () {
    test('parses normal High-priority InProgress task', () {
      final task = TaskModel.fromJson(QaTestFixtures.normalTaskJson);
      expect(task.isInProgress, isTrue);
      expect(task.isCompleted, isFalse);
      expect(task.displayStatus, 'قيد التنفيذ');
      expect(task.displayPriority, 'مرتفع');
      expect(task.progressPercentage, 55.0);
    });

    test('parses numeric enum status (4=Review) and priority (4=Critical)', () {
      final task = TaskModel.fromJson(QaTestFixtures.criticalNumericTaskJson);
      expect(task.displayStatus, 'قيد المراجعة');
      expect(task.displayPriority, 'عاجل طارئ');
      expect(task.isOverdue, isTrue);
      expect(task.assignedToTeamId, 'qa-team-juniors');
    });

    test('maps all 4 priority levels accurately', () {
      expect(
        TaskModel(id: '1', title: 't', status: 'ToDo', priority: 'Low').displayPriority,
        'منخفض',
      );
      expect(
        TaskModel(id: '2', title: 't', status: 'ToDo', priority: 'Medium').displayPriority,
        'متوسط',
      );
      expect(
        TaskModel(id: '3', title: 't', status: 'ToDo', priority: 'High').displayPriority,
        'مرتفع',
      );
      expect(
        TaskModel(id: '4', title: 't', status: 'ToDo', priority: 'Critical').displayPriority,
        'عاجل طارئ',
      );
    });

    test('survives completely malformed null JSON without throwing', () {
      final task = TaskModel.fromJson(QaTestFixtures.malformedTaskJson);
      expect(task.id, '');
      expect(task.title, 'مهمة ميدانية');
      expect(task.displayPriority, 'متوسط');
      expect(task.progressPercentage, 0.0);
    });
  });

  group('AttendanceRecordModel — Hours, Overtime & Boundary Cases', () {
    test('computes regular hours from total workingHours - overtimeHours', () {
      final rec = AttendanceRecordModel.fromJson(
        QaTestFixtures.normalAttendanceJson,
      );
      expect(rec.workingHours, 10.0);
      expect(rec.overtimeHours, 2.0);
      expect(rec.regularHours, 8.0);
      expect(rec.checkInTime, isNotNull);
      expect(rec.checkOutTime, isNotNull);
    });

    test('keeps zero hours on Absent records (never defaults to 8h)', () {
      final rec = AttendanceRecordModel.fromJson(
        QaTestFixtures.absentAttendanceJson,
      );
      expect(rec.status, 'Absent');
      expect(rec.workingHours, 0.0);
      expect(rec.regularHours, 0.0);
      expect(rec.overtimeHours, 0.0);
    });

    test('handles inverted overtime and 0001-01-01 date safely', () {
      final rec = AttendanceRecordModel.fromJson(
        QaTestFixtures.invertedOvertimeAttendanceJson,
      );
      expect(rec.date, isNull);
      expect(rec.regularHours, greaterThanOrEqualTo(0.0));
    });
  });
}
