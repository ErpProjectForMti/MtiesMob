import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';
import '../../features/attendance/data/attendance_models.dart';
import '../../features/tasks/data/task_model.dart';
import '../constants/api_constants.dart';
import '../network/dio_client.dart';
import '../storage/storage_service.dart';
import '../utils/date_helper.dart';

/// Top-level headless callback triggered when the user taps the ↻ refresh button
/// on any Home Screen Widget — runs WITHOUT opening the app!
@pragma('vm:entry-point')
Future<void> homeWidgetBackgroundCallback(Uri? uri) async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('[HomeWidgetBG] Background callback triggered: $uri');
  await HomeWidgetService.refreshAllFromServerInBackground();
}

/// Bridges Flutter state (SignalR, Cubits, FCM Background, and Widget ↻ Refresh)
/// to the 4 Native Android Home Screen Widgets:
/// 1. MtiAttendanceWidgetProvider (Attendance + Quick Shortcuts)
/// 2. MtiApprovalsWidgetProvider  (Pending Approvals Counters)
/// 3. MtiTasksWidgetProvider      (Scrollable Live Tasks)
/// 4. MtiShortcutsWidgetProvider  (Quick Deep-Link Dock)
class HomeWidgetService {
  HomeWidgetService._();

  static const String _attendanceProvider = 'MtiAttendanceWidgetProvider';
  static const String _approvalsProvider = 'MtiApprovalsWidgetProvider';
  static const String _tasksProvider = 'MtiTasksWidgetProvider';

  static StreamSubscription<Uri?>? _clickSub;

  /// Register headless interactivity callback (must be called once on startup).
  static Future<void> registerBackgroundCallback() async {
    if (kIsWeb) return;
    try {
      await HomeWidget.registerInteractivityCallback(
        homeWidgetBackgroundCallback,
      );
    } catch (e) {
      debugPrint('[HomeWidgetService] registerInteractivityCallback error: $e');
    }
  }

  /// Listen for clicks coming from any Home Screen Widget and forward the Uri.
  static Future<void> initializeDeepLinks(
    void Function(Uri uri) onWidgetUri,
  ) async {
    if (kIsWeb) return;
    try {
      final initialUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      if (initialUri != null) {
        onWidgetUri(initialUri);
      }
      _clickSub?.cancel();
      _clickSub = HomeWidget.widgetClicked.listen((uri) {
        if (uri != null) onWidgetUri(uri);
      });
    } catch (e) {
      debugPrint('[HomeWidgetService] Deep-link init skipped: $e');
    }
  }

  static void disposeDeepLinks() {
    _clickSub?.cancel();
    _clickSub = null;
  }

  static List<dynamic> _extractList(dynamic data) {
    if (data == null) return const [];
    if (data is List) return data;
    if (data is Map) {
      final inner = data['data'] ?? data['items'] ?? data['records'];
      if (inner is List) return inner;
      if (inner is Map) {
        final nested = inner['items'] ?? inner['data'] ?? inner['records'];
        if (nested is List) return nested;
      }
    }
    return const [];
  }

  /// Headless server sync that works even when the app is completely closed
  /// (triggered by FCM background push OR tapping ↻ on any Home Screen Widget).
  /// Returns `true` if tasks were successfully synced from the server.
  static Future<bool> refreshAllFromServerInBackground() async {
    if (kIsWeb) return false;
    bool tasksSynced = false;
    try {
      final token = await StorageService().getAccessToken();
      if (token == null || token.isEmpty) {
        debugPrint('[HomeWidgetBG] No access token found — skipping sync.');
        return false;
      }

      // Use DioClient so expired tokens automatically refresh via /api/auth/refresh
      // and fallback baseUrl is honored even in a headless background isolate.
      final dio = DioClient().dio;

      // 1. Fetch fresh Tasks -> update MtiTasksWidgetProvider
      final tasksFuture = () async {
        try {
          final res = await dio.get(ApiConstants.tasks);
          if (res.statusCode == 200 && res.data != null) {
            final raw = _extractList(res.data);
            final tasks =
                raw
                    .whereType<Map>()
                    .map(
                      (m) => TaskModel.fromJson(Map<String, dynamic>.from(m)),
                    )
                    .toList();
            await syncTasks(tasks);
            tasksSynced = true;
            debugPrint(
              '[HomeWidgetBG] Synced ${tasks.length} tasks to MtiTasksWidgetProvider.',
            );
          }
        } catch (e) {
          debugPrint('[HomeWidgetBG] tasks fetch error: $e');
        }
      }();

      // 2. Fetch fresh Attendance -> update MtiAttendanceWidgetProvider
      final attendanceFuture = () async {
        try {
          final res = await dio.get(ApiConstants.attendanceRecords);
          if (res.statusCode == 200 && res.data != null) {
            final raw = _extractList(res.data);
            final records =
                raw
                    .whereType<Map>()
                    .map(
                      (m) => AttendanceRecordModel.fromJson(
                        Map<String, dynamic>.from(m),
                      ),
                    )
                    .toList();
            final now = DateTime.now();
            AttendanceRecordModel? activeShift;
            AttendanceRecordModel? todayRec;
            for (final r in records) {
              if (r.checkInTime != null &&
                  r.checkOutTime == null &&
                  now.difference(r.checkInTime!).inHours.abs() < 24) {
                activeShift = r;
                break;
              }
            }
            for (final r in records) {
              final d = r.checkInTime ?? r.date;
              if (d != null &&
                  d.year == now.year &&
                  d.month == now.month &&
                  d.day == now.day) {
                todayRec = r;
                break;
              }
            }
            final target = activeShift ?? todayRec;
            final checkedIn =
                activeShift != null ||
                (todayRec != null && todayRec.checkOutTime == null);
            await syncAttendance(
              isCheckedIn: checkedIn,
              checkInTime: target?.checkInTime,
              projectName: target?.projectName,
              workingHours: target?.workingHours ?? 0.0,
            );
          }
        } catch (e) {
          debugPrint('[HomeWidgetBG] attendance fetch error: $e');
        }
      }();

      // 3. Fetch fresh Approvals counts -> update MtiApprovalsWidgetProvider
      final approvalsFuture = () async {
        try {
          int reportsCount = 0;
          int docsCount = 0;
          int overtimeCount = 0;
          int expensesCount = 0;

          await Future.wait([
            () async {
              try {
                final r = await dio.get(ApiConstants.dailySiteReports);
                if (r.statusCode == 200) {
                  reportsCount =
                      _extractList(r.data)
                          .whereType<Map>()
                          .where(
                            (m) =>
                                (m['status'] ?? '').toString().toLowerCase() ==
                                'submitted',
                          )
                          .length;
                }
              } catch (_) {}
            }(),
            () async {
              try {
                final r = await dio.get(ApiConstants.documents);
                if (r.statusCode == 200) {
                  docsCount =
                      _extractList(r.data)
                          .whereType<Map>()
                          .where((m) {
                            final st =
                                (m['status'] ?? '').toString().toLowerCase();
                            return st == 'submitted' ||
                                st == 'pending' ||
                                st == 'underreview' ||
                                st == 'pendingreview';
                          })
                          .length;
                }
              } catch (_) {}
            }(),
            () async {
              try {
                final r = await dio.get(ApiConstants.overtime);
                if (r.statusCode == 200) {
                  overtimeCount =
                      _extractList(r.data)
                          .whereType<Map>()
                          .where((m) {
                            final st =
                                (m['status'] ?? '').toString().toLowerCase();
                            return st == 'pending' ||
                                st == 'submitted' ||
                                st == 'underreview' ||
                                st == 'inreview';
                          })
                          .length;
                }
              } catch (_) {}
            }(),
            () async {
              try {
                final r = await dio.get(ApiConstants.expenses);
                if (r.statusCode == 200) {
                  expensesCount =
                      _extractList(r.data)
                          .whereType<Map>()
                          .where((m) {
                            final st =
                                (m['status'] ?? '').toString().toLowerCase();
                            return st == 'submitted' ||
                                st == 'pending' ||
                                st == 'underreview' ||
                                st == 'approved';
                          })
                          .length;
                }
              } catch (_) {}
            }(),
          ]);

          await syncApprovals(
            reports: reportsCount,
            documents: docsCount,
            overtime: overtimeCount,
            expenses: expensesCount,
          );
        } catch (e) {
          debugPrint('[HomeWidgetBG] approvals fetch error: $e');
        }
      }();

      await Future.wait([tasksFuture, attendanceFuture, approvalsFuture]);
      debugPrint(
        '[HomeWidgetBG] Background sync completed (tasksSynced=$tasksSynced).',
      );
      return tasksSynced;
    } catch (e) {
      debugPrint('[HomeWidgetBG] refreshAllFromServerInBackground error: $e');
      return false;
    }
  }

  /// Sync live Attendance state to MtiAttendanceWidgetProvider.
  static Future<void> syncAttendance({
    required bool isCheckedIn,
    DateTime? checkInTime,
    String? projectName,
    double workingHours = 0.0,
  }) async {
    if (kIsWeb) return;
    try {
      final String badge = isCheckedIn ? 'حاضر الآن' : 'غير مسجل';
      String statusLine;
      if (isCheckedIn) {
        final timeStr =
            checkInTime != null ? DateHelper.formatTime12h(checkInTime) : '';
        final proj =
            (projectName != null && projectName.isNotEmpty)
                ? ' • $projectName'
                : '';
        statusLine =
            timeStr.isNotEmpty
                ? 'حاضر منذ $timeStr$proj'
                : 'تم تسجيل الحضور اليوم$proj';
      } else if (workingHours > 0) {
        statusLine =
            'اكتمل الدوام اليوم (${workingHours.toStringAsFixed(1)} ساعة)';
      } else {
        statusLine = 'لم يتم تسجيل الحضور اليوم';
      }

      await HomeWidget.saveWidgetData<bool>('att_checked_in', isCheckedIn);
      await HomeWidget.saveWidgetData<String>('att_badge', badge);
      await HomeWidget.saveWidgetData<String>('att_status_line', statusLine);
      await HomeWidget.updateWidget(androidName: _attendanceProvider);
    } catch (e) {
      debugPrint('[HomeWidgetService] syncAttendance error: $e');
    }
  }

  /// Sync live Approvals counts to MtiApprovalsWidgetProvider.
  static Future<void> syncApprovals({
    required int reports,
    required int documents,
    required int overtime,
    required int expenses,
  }) async {
    if (kIsWeb) return;
    try {
      await HomeWidget.saveWidgetData<int>('app_reports', reports);
      await HomeWidget.saveWidgetData<int>('app_docs', documents);
      await HomeWidget.saveWidgetData<int>('app_overtime', overtime);
      await HomeWidget.saveWidgetData<int>('app_expenses', expenses);
      await HomeWidget.updateWidget(androidName: _approvalsProvider);
    } catch (e) {
      debugPrint('[HomeWidgetService] syncApprovals error: $e');
    }
  }

  /// Sync live Tasks to MtiTasksWidgetProvider.
  static Future<void> syncTasks(List<TaskModel> tasks) async {
    if (kIsWeb) return;
    try {
      final active = tasks.where((t) => !t.isCompleted).toList();
      final urgent =
          active
              .where(
                (t) =>
                    t.priority.toLowerCase() == 'critical' ||
                    t.priority.toLowerCase() == 'urgent' ||
                    t.priority == '4',
              )
              .length;

      final items =
          active
              .map(
                (t) => {
                  'title': t.title,
                  'prio': t.displayPriority,
                  'prioKey': t.priority.toLowerCase(),
                  'status': t.displayStatus,
                  'project': [
                    if (t.projectName != null && t.projectName!.isNotEmpty)
                      t.projectName!,
                    if (t.siteName != null && t.siteName!.isNotEmpty)
                      t.siteName!,
                  ].join(' • '),
                },
              )
              .toList();

      await HomeWidget.saveWidgetData<int>('tasks_active_count', active.length);
      await HomeWidget.saveWidgetData<int>('tasks_urgent_count', urgent);
      await HomeWidget.saveWidgetData<String>('tasks_json', jsonEncode(items));
      await HomeWidget.updateWidget(androidName: _tasksProvider);
    } catch (e) {
      debugPrint('[HomeWidgetService] syncTasks error: $e');
    }
  }

  /// Instant optimistic update from FCM payload if network fetch is slow/offline.
  static Future<void> notifyTaskFromPush(String title) async {
    if (kIsWeb) return;
    try {
      final prev = await HomeWidget.getWidgetData<int>('tasks_active_count') ?? 0;
      final raw = await HomeWidget.getWidgetData<String>('tasks_json') ?? '[]';
      final List<dynamic> list = (jsonDecode(raw) as List?)?.toList() ?? [];
      list.insert(0, {
        'title': title,
        'prio': 'جديدة',
        'prioKey': 'critical',
        'status': 'مهمة جديدة',
        'project': '',
      });
      await HomeWidget.saveWidgetData<int>('tasks_active_count', prev + 1);
      await HomeWidget.saveWidgetData<String>('tasks_json', jsonEncode(list));
      await HomeWidget.updateWidget(androidName: _tasksProvider);
    } catch (e) {
      debugPrint('[HomeWidgetService] notifyTaskFromPush error: $e');
    }
  }

  /// Clear sensitive counts on Logout.
  static Future<void> clearAll() async {
    if (kIsWeb) return;
    try {
      await syncAttendance(isCheckedIn: false);
      await syncApprovals(reports: 0, documents: 0, overtime: 0, expenses: 0);
      await syncTasks(const []);
    } catch (_) {}
  }
}
