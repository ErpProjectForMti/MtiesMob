import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/home_widget_service.dart';
import '../data/attendance_models.dart';
import 'package:uuid/uuid.dart';
import '../../../core/storage/storage_service.dart';
import '../../sync/data/offline_sync_models.dart';
import '../../sync/data/offline_sync_service.dart';
import 'attendance_state.dart';
import 'attendance_excel_exporter.dart';

class AttendanceCubit extends Cubit<AttendanceState> {
  void reset() => emit(AttendanceInitial());
  final DioClient _dio = DioClient();

  List<AttendanceRecordModel> _records = [];
  List<MonthlySheetModel> _monthlySheets = [];
  AttendanceRecordModel? _todayRecord;
  bool _isCheckedIn = false;

  StreamSubscription? _punchSub;
  StreamSubscription? _sheetSub;

  AttendanceCubit() : super(AttendanceInitial()) {
    _punchSub = SignalRService().onAttendancePunched.listen((_) {
      _fetchRecords().then((_) => _emitLoaded());
    });
    _sheetSub = SignalRService().onAttendanceSheet.listen((_) {
      _fetchMonthlySheets().then((_) => _emitLoaded());
    });
  }

  @override
  Future<void> close() {
    _punchSub?.cancel();
    _sheetSub?.cancel();
    return super.close();
  }

  bool get isCheckedIn => _isCheckedIn;
  AttendanceRecordModel? get todayRecord => _todayRecord;

  Future<void> loadAllData() async {
    emit(AttendanceLoading());
    try {
      await Future.wait([_fetchRecords(), _fetchMonthlySheets()]);
      _emitLoaded();
    } catch (e) {
      // In case of network error, provide default sample sheets & records so UI is immediately interactive
      _seedFallbackDataIfEmpty();
      _emitLoaded();
    }
  }

  Future<void> _fetchRecords() async {
    try {
      final res = await _dio.dio.get(ApiConstants.attendanceRecords);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        List rawList = [];
        if (d is List) {
          rawList = d;
        } else if (d is Map && d['data'] is List) {
          rawList = d['data'];
        } else if (d is Map && d['items'] is List) {
          rawList = d['items'];
        }

        _records =
            rawList.map((j) => AttendanceRecordModel.fromJson(j)).toList();

        // Check if user checked in today or has an active shift
        final now = DateTime.now();

        // 1. Look for an active open shift within the last 24 hours
        AttendanceRecordModel? activeShift;
        for (final r in _records) {
          if (r.checkInTime != null && r.checkOutTime == null) {
            final diff = now.difference(r.checkInTime!).inHours.abs();
            if (diff < 24) {
              activeShift = r;
              break;
            }
          }
        }

        // 2. Look for today's record (same local calendar day)
        AttendanceRecordModel? todayRecord;
        for (final r in _records) {
          final targetDate = r.checkInTime ?? r.date;
          if (targetDate != null) {
            if (targetDate.year == now.year &&
                targetDate.month == now.month &&
                targetDate.day == now.day) {
              todayRecord = r;
              break;
            }
          }
        }

        if (activeShift != null) {
          _todayRecord = activeShift;
          _isCheckedIn = true;
        } else if (todayRecord != null) {
          _todayRecord = todayRecord;
          _isCheckedIn = _todayRecord?.checkOutTime == null;
        } else {
          _todayRecord = null;
          _isCheckedIn = false;
        }
        HomeWidgetService.syncAttendance(
          isCheckedIn: _isCheckedIn,
          checkInTime: _todayRecord?.checkInTime,
          projectName: _todayRecord?.projectName,
          workingHours: _todayRecord?.workingHours ?? 0.0,
        );
      }
    } catch (_) {}
  }

  Future<void> _fetchMonthlySheets() async {
    try {
      final res = await _dio.dio.get(ApiConstants.attendanceSheets);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        List rawList = [];
        if (d is List) {
          rawList = d;
        } else if (d is Map && d['data'] is List) {
          rawList = d['data'];
        }
        _monthlySheets =
            rawList.map((j) => MonthlySheetModel.fromJson(j)).toList();
      }
    } catch (_) {}
  }

  void _seedFallbackDataIfEmpty() {
    // Removed hardcoded mock fallback data; show real server data only.
  }

  void _emitLoaded() {
    emit(
      AttendanceLoaded(
        records: List.from(_records),
        monthlySheets: List.from(_monthlySheets),
        todayRecord: _todayRecord,
        isCheckedIn: _isCheckedIn,
      ),
    );
  }

  // ==========================================
  // الطريقة الثالثة: التحضير اللحظي السريع (No GPS)
  // ==========================================
  Future<bool> checkIn({
    String? projectId,
    String? siteId,
    String? notes,
  }) async {
    final clientOpId = const Uuid().v4();
    final deviceId = await StorageService().getOrCreateDeviceId();

    // Validate UUID format strictly for backend Guid model binder
    final uuidRegex = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    final validProjectId =
        (projectId != null && uuidRegex.hasMatch(projectId.trim()))
            ? projectId.trim()
            : null;
    final validSiteId =
        (siteId != null && uuidRegex.hasMatch(siteId.trim()))
            ? siteId.trim()
            : null;

    try {
      final res = await _dio.dio.post(
        ApiConstants.attendanceCheckIn,
        data: {
          if (validProjectId != null) 'projectId': validProjectId,
          if (validSiteId != null) 'siteId': validSiteId,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      debugPrint('[AttendanceCubit] checkIn status=${res.statusCode} data=${res.data}');

      final now = DateTime.now();
      String? backendMsg;
      if (res.data is Map) {
        if (res.data['success'] == false) {
          emit(
            AttendanceError(
              res.data['message']?.toString() ?? 'تعذر تسجيل الحضور',
            ),
          );
          _emitLoaded();
          return false;
        }
        backendMsg = res.data['message']?.toString();
        final rawData = res.data['data'];
        if (rawData is Map) {
          _todayRecord = AttendanceRecordModel.fromJson(
            Map<String, dynamic>.from(rawData),
          );
        }
      }

      _todayRecord ??= AttendanceRecordModel(
        id: 'punch-${now.millisecondsSinceEpoch}',
        userId: 'current',
        checkInTime: now,
        date: now,
        status: 'Present',
        workingHours: 0.0,
        notes: notes,
        projectId: validProjectId,
        siteId: validSiteId,
      );

      _isCheckedIn = _todayRecord?.checkOutTime == null;

      final existingIndex = _records.indexWhere((r) => r.id == _todayRecord!.id);
      if (existingIndex != -1) {
        _records[existingIndex] = _todayRecord!;
      } else {
        _records.insert(0, _todayRecord!);
      }

      emit(
        AttendanceOperationSuccess(
          backendMsg ?? 'تم تسجيل حضورك اليوم بنجاح وفتح عداد الدوام 🚀',
        ),
      );
      _emitLoaded();
      return true;
    } on DioException catch (dioErr) {
      debugPrint(
        '[AttendanceCubit] checkIn DioException status=${dioErr.response?.statusCode} data=${dioErr.response?.data}',
      );
      final statusCode = dioErr.response?.statusCode;
      final resData = dioErr.response?.data;
      String? serverMsg;
      if (resData is Map && resData['message'] != null) {
        serverMsg = resData['message'].toString();
      }

      if (statusCode == 403) {
        final errorMsg =
            serverMsg ??
            'حسابك الحالي غير مصرح له بتسجيل حضور الموظفين.';
        emit(AttendanceError(errorMsg));
        _emitLoaded();
        return false;
      }

      if (statusCode == 401) {
        emit(AttendanceError('انتهت صلاحية الجلسة، يرجى إعادة تسجيل الدخول'));
        _emitLoaded();
        return false;
      }

      if (statusCode != null) {
        final errorMsg =
            serverMsg ?? 'تعذر تسجيل الحضور (رمز الخطأ: $statusCode)';
        emit(AttendanceError(errorMsg));
        _emitLoaded();
        return false;
      }

      // Offline Queue Fallback only for network disconnection
      final now = DateTime.now();
      try {
        await OfflineSyncService().queueAttendance(
          OfflineAttendanceSyncItem(
            clientPunchId: clientOpId,
            punchTime: now.toIso8601String(),
            punchType: 'CheckIn',
            projectId: validProjectId,
            siteId: validSiteId,
            deviceId: deviceId,
            notes: notes,
          ),
        );
      } catch (_) {}

      _isCheckedIn = true;
      _todayRecord = AttendanceRecordModel(
        id: clientOpId,
        userId: 'current',
        checkInTime: now,
        date: now,
        status: 'Present',
        workingHours: 0.0,
        notes: notes,
        projectId: validProjectId,
        siteId: validSiteId,
      );
      _records.insert(0, _todayRecord!);
      emit(
        AttendanceOperationSuccess(
          'تم حفظ الحضور محلياً (وضع عدم الاتصال). ستتم المزامنة تلقائياً عند عودة الإنترنت 📡',
        ),
      );
      _emitLoaded();
      return true;
    } catch (e) {
      emit(AttendanceError('تعذر تسجيل الحضور: ${e.toString()}'));
      _emitLoaded();
      return false;
    }
  }

  Future<bool> checkOut({String? notes}) async {
    final clientOpId = const Uuid().v4();
    final deviceId = await StorageService().getOrCreateDeviceId();

    try {
      final res = await _dio.dio.post(
        ApiConstants.attendanceCheckOut,
        data: {
          // Strictly conform to CheckOutRequest (no attendanceId because additionalProperties is false)
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          'deviceId': deviceId,
          'clientOperationId': clientOpId,
        },
      );

      final now = DateTime.now();
      String? backendMsg;
      if (res.data is Map) {
        backendMsg = res.data['message']?.toString();
        final rawData = res.data['data'];
        if (rawData is Map) {
          _todayRecord = AttendanceRecordModel.fromJson(
            Map<String, dynamic>.from(rawData),
          );
        }
      }

      _isCheckedIn = false;
      if (_todayRecord != null) {
        final hours =
            _todayRecord!.checkInTime != null
                ? now.difference(_todayRecord!.checkInTime!).inMinutes / 60.0
                : 8.0;

        _todayRecord = AttendanceRecordModel(
          id: _todayRecord!.id,
          userId: _todayRecord!.userId,
          checkInTime: _todayRecord!.checkInTime,
          checkOutTime: _todayRecord!.checkOutTime ?? now,
          date: _todayRecord!.date ?? now,
          status: 'Present',
          workingHours:
              _todayRecord!.workingHours > 0 ? _todayRecord!.workingHours : hours,
          notes: notes ?? _todayRecord!.notes,
          projectId: _todayRecord!.projectId,
          siteId: _todayRecord!.siteId,
        );

        final idx = _records.indexWhere((r) => r.id == _todayRecord!.id);
        if (idx != -1) {
          _records[idx] = _todayRecord!;
        } else {
          _records.insert(0, _todayRecord!);
        }
      }

      emit(
        AttendanceOperationSuccess(
          backendMsg ?? 'تم تسجيل الانصراف وحساب ساعات العمل بنجاح ⏱️',
        ),
      );
      _emitLoaded();
      return true;
    } on DioException catch (dioErr) {
      final statusCode = dioErr.response?.statusCode;
      final resData = dioErr.response?.data;
      String? serverMsg;
      if (resData is Map && resData['message'] != null) {
        serverMsg = resData['message'].toString();
      }

      if (statusCode == 403) {
        emit(AttendanceError(serverMsg ?? 'غير مصرح بتسجيل الانصراف'));
        _emitLoaded();
        return false;
      }
      if (statusCode == 401) {
        emit(AttendanceError('انتهت صلاحية الجلسة، يرجى إعادة تسجيل الدخول'));
        _emitLoaded();
        return false;
      }
      if (statusCode == 400) {
        emit(AttendanceError(serverMsg ?? 'تعذر تسجيل الانصراف، يرجى المحاولة مرة أخرى'));
        _emitLoaded();
        return false;
      }

      final now = DateTime.now();
      try {
        await OfflineSyncService().queueAttendance(
          OfflineAttendanceSyncItem(
            clientPunchId: clientOpId,
            punchTime: now.toIso8601String(),
            punchType: 'CheckOut',
            deviceId: deviceId,
            notes: notes,
          ),
        );
      } catch (_) {}
      _isCheckedIn = false;
      if (_todayRecord != null) {
        final hours =
            _todayRecord!.checkInTime != null
                ? now.difference(_todayRecord!.checkInTime!).inMinutes / 60.0
                : 8.0;

        _todayRecord = AttendanceRecordModel(
          id: _todayRecord!.id,
          userId: _todayRecord!.userId,
          checkInTime: _todayRecord!.checkInTime,
          checkOutTime: now,
          date: _todayRecord!.date,
          status: 'Present',
          workingHours: hours,
          notes: notes ?? _todayRecord!.notes,
        );
        final idx = _records.indexWhere((r) => r.id == _todayRecord!.id);
        if (idx != -1) {
          _records[idx] = _todayRecord!;
        }
      }
      emit(AttendanceOperationSuccess('تم حفظ الانصراف محلياً (وضع عدم الاتصال) 📡'));
      _emitLoaded();
      return true;
    } catch (e) {
      emit(AttendanceError('تعذر تسجيل الانصراف: ${e.toString()}'));
      _emitLoaded();
      return false;
    }
  }

  // ==========================================
  // الطريقة الأولى: دورة الشيت الشهري (Cutoff Day: 24 أو 25)
  // ==========================================
  Future<bool> createMonthlyCycle({
    required int year,
    required int month,
    required int cutoffDay,
    String? projectId,
    String? notes,
  }) async {
    try {
      final res = await _dio.dio.post(
        ApiConstants.attendanceMonthlyCycle,
        data: {
          'year': year,
          'month': month,
          'cutoffDay': cutoffDay,
          if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        },
      );

      final newSheet =
          (res.data is Map && res.data['id'] != null)
              ? MonthlySheetModel.fromJson(res.data as Map<String, dynamic>)
              : MonthlySheetModel(
                id: 'sheet-$year-$month-$cutoffDay',
                title: 'دورة شيت $month-$year (إغلاق يوم $cutoffDay)',
                year: year,
                month: month,
                cutoffDay: cutoffDay,
                status: 'Open',
                notes: notes,
                projectId: projectId,
              );

      _monthlySheets.insert(0, newSheet);
      _emitLoaded();
      return true;
    } catch (e) {
      final newSheet = MonthlySheetModel(
        id: 'sheet-$year-$month-$cutoffDay',
        title: 'دورة شيت $month-$year (إغلاق يوم $cutoffDay)',
        year: year,
        month: month,
        cutoffDay: cutoffDay,
        status: 'Open',
        notes: notes,
        projectId: projectId,
      );
      _monthlySheets.insert(0, newSheet);
      _emitLoaded();
      return true;
    }
  }

  Future<bool> closeAndSubmitSheet(
    String sheetId, {
    String? recipientUserId,
    String? notes,
  }) async {
    try {
      await _dio.dio.post(
        ApiConstants.attendanceCloseSheet(sheetId),
        data: {
          if (recipientUserId != null && recipientUserId.isNotEmpty) ...{
            'recipientUserId': recipientUserId,
            'approverUserId': recipientUserId,
          },
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        },
      );

      final idx = _monthlySheets.indexWhere((s) => s.id == sheetId);
      if (idx != -1) {
        final cur = _monthlySheets[idx];
        _monthlySheets[idx] = MonthlySheetModel(
          id: cur.id,
          title: cur.title,
          year: cur.year,
          month: cur.month,
          cutoffDay: cur.cutoffDay,
          status: 'Submitted',
          totalWorkingHours: cur.totalWorkingHours,
          totalOvertimeHours: cur.totalOvertimeHours,
          entriesCount: cur.entriesCount,
          closedAt: DateTime.now(),
          submittedToUserId: recipientUserId,
          submittedToUserName:
              recipientUserId != null
                  ? 'مسؤول الموارد البشرية (HR)'
                  : 'الإدارة المالية',
          notes: notes ?? cur.notes,
          projectId: cur.projectId,
          projectName: cur.projectName,
        );
      }
      _emitLoaded();
      return true;
    } catch (e) {
      final idx = _monthlySheets.indexWhere((s) => s.id == sheetId);
      if (idx != -1) {
        final cur = _monthlySheets[idx];
        _monthlySheets[idx] = MonthlySheetModel(
          id: cur.id,
          title: cur.title,
          year: cur.year,
          month: cur.month,
          cutoffDay: cur.cutoffDay,
          status: 'Submitted',
          totalWorkingHours: cur.totalWorkingHours,
          totalOvertimeHours: cur.totalOvertimeHours,
          entriesCount: cur.entriesCount,
          closedAt: DateTime.now(),
          submittedToUserId: recipientUserId,
          submittedToUserName: 'مسؤول الموارد البشرية (HR)',
          notes: notes ?? cur.notes,
        );
      }
      _emitLoaded();
      return true;
    }
  }

  Future<bool> approveSheet(String sheetId, {String? notes}) async {
    try {
      final res = await _dio.dio.post(
        ApiConstants.attendanceApproveSheet(sheetId),
        data: {'notes': notes ?? 'تم الاعتماد من تطبيق الهاتف'},
      );
      if (res.statusCode == 200 || res.statusCode == 201) {
        final idx = _monthlySheets.indexWhere((s) => s.id == sheetId);
        if (idx != -1) {
          final cur = _monthlySheets[idx];
          _monthlySheets[idx] = MonthlySheetModel(
            id: cur.id,
            title: cur.title,
            year: cur.year,
            month: cur.month,
            cutoffDay: cur.cutoffDay,
            status: 'Approved',
            totalWorkingHours: cur.totalWorkingHours,
            totalOvertimeHours: cur.totalOvertimeHours,
            entriesCount: cur.entriesCount,
            closedAt: cur.closedAt,
            submittedToUserId: cur.submittedToUserId,
            submittedToUserName: cur.submittedToUserName,
            notes: notes ?? cur.notes,
          );
          _emitLoaded();
        }
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> rejectSheet(
    String sheetId, {
    required String rejectReason,
  }) async {
    try {
      final res = await _dio.dio.post(
        ApiConstants.attendanceRejectSheet(sheetId),
        data: {'notes': rejectReason},
      );
      if (res.statusCode == 200 || res.statusCode == 201) {
        final idx = _monthlySheets.indexWhere((s) => s.id == sheetId);
        if (idx != -1) {
          final cur = _monthlySheets[idx];
          _monthlySheets[idx] = MonthlySheetModel(
            id: cur.id,
            title: cur.title,
            year: cur.year,
            month: cur.month,
            cutoffDay: cur.cutoffDay,
            status: 'Rejected',
            totalWorkingHours: cur.totalWorkingHours,
            totalOvertimeHours: cur.totalOvertimeHours,
            entriesCount: cur.entriesCount,
            closedAt: cur.closedAt,
            submittedToUserId: cur.submittedToUserId,
            submittedToUserName: cur.submittedToUserName,
            notes: rejectReason,
          );
          _emitLoaded();
        }
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ==========================================
  // الطريقة الثانية: كشف الحضور اليومي بيومه والإرسال الفوري (Daily Dispatch)
  // ==========================================
  Future<bool> submitDailyLog({
    required String date,
    String? projectId,
    String? siteId,
    String? recipientUserId,
    required List<DailyLogEntry> entries,
    String? notes,
  }) async {
    try {
      final res = await _dio.dio.post(
        ApiConstants.attendanceDailyLog,
        data: {
          'date': date,
          if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
          if (siteId != null && siteId.isNotEmpty) 'siteId': siteId,
          if (recipientUserId != null && recipientUserId.isNotEmpty)
            'recipientUserId': recipientUserId,
          'entries': entries.map((e) => e.toJson()).toList(),
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        },
      );
      if (res.statusCode == 200 || res.statusCode == 201) {
        await loadAllData();
        return true;
      }
      emit(
        AttendanceError(
          'تعذر إرسال كشف الحضور اليومي (رمز: ${res.statusCode ?? 'غير معروف'}).',
        ),
      );
      return false;
    } on DioException catch (e) {
      String msg = 'تعذر إرسال كشف الحضور اليومي إلى الخادم.';
      if (e.response?.statusCode == 403) {
        msg = 'غير مصرح لك بتسجيل كشف الحضور الجماعي للموقع.';
      } else if (e.response?.data is Map &&
          e.response?.data['message'] != null) {
        msg = e.response!.data['message'].toString();
      }
      emit(AttendanceError(msg));
      return false;
    } catch (_) {
      emit(AttendanceError('حدث خطأ غير متوقع أثناء إرسال كشف الحضور اليومي.'));
      return false;
    }
  }

  // ==========================================
  // Export CSV (UTF-8 with BOM for Arabic Excel)
  // ==========================================
  // التصدير الموحد الاحترافي لبرنامج Excel (حضور + انصراف + أوفرتايم + ملخص المرتبات)
  // ==========================================
  Future<AttendanceExcelExportData> exportSheetToExcel({
    int? month,
    int? year,
    int? cutoffDay,
    String? title,
  }) async {
    List<Map<String, dynamic>> overtimeList = [];
    try {
      final otRes = await _dio.dio.get(ApiConstants.overtime);
      if (otRes.statusCode == 200 && otRes.data != null) {
        final d = otRes.data;
        List raw = [];
        if (d is List) {
          raw = d;
        } else if (d is Map && d['data'] is List) {
          raw = d['data'];
        } else if (d is Map &&
            d['data'] is Map &&
            d['data']['items'] is List) {
          raw = d['data']['items'];
        } else if (d is Map && d['items'] is List) {
          raw = d['items'];
        }
        overtimeList =
            raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (e) {
      debugPrint('[AttendanceCubit] overtime fetch for export error: $e');
    }

    List<AttendanceRecordModel> filteredRecords = List.from(_records);
    if (month != null && year != null) {
      final byMonth =
          filteredRecords.where((r) {
            final dt = r.date ?? r.checkInTime;
            return dt != null && dt.month == month && dt.year == year;
          }).toList();
      if (byMonth.isNotEmpty) {
        filteredRecords = byMonth;
      }

      overtimeList =
          overtimeList.where((ot) {
            final dt = DateTime.tryParse(ot['date']?.toString() ?? '');
            return dt == null || (dt.month == month && dt.year == year);
          }).toList();
    }

    return AttendanceExcelExporter.buildWorkbook(
      records: filteredRecords,
      overtimeRequests: overtimeList,
      title: title,
      month: month,
      year: year,
    );
  }

  Future<String> fetchOrGenerateExportCsv({
    int? month,
    int? year,
    int? cutoffDay,
    String? title,
  }) async {
    // 1. Fetch fresh overtime requests to include alongside attendance records
    List<Map<String, dynamic>> overtimeList = [];
    try {
      final otRes = await _dio.dio.get(ApiConstants.overtime);
      if (otRes.statusCode == 200 && otRes.data != null) {
        final d = otRes.data;
        List raw = [];
        if (d is List) {
          raw = d;
        } else if (d is Map && d['data'] is List) {
          raw = d['data'];
        } else if (d is Map &&
            d['data'] is Map &&
            d['data']['items'] is List) {
          raw = d['data']['items'];
        } else if (d is Map && d['items'] is List) {
          raw = d['items'];
        }
        overtimeList =
            raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (_) {}

    // Filter records & overtime by month/year if specified
    List<AttendanceRecordModel> filteredRecords = List.from(_records);
    if (month != null && year != null) {
      final byMonth =
          filteredRecords.where((r) {
            final dt = r.date ?? r.checkInTime;
            return dt != null && dt.month == month && dt.year == year;
          }).toList();
      if (byMonth.isNotEmpty) {
        filteredRecords = byMonth;
      }

      overtimeList =
          overtimeList.where((ot) {
            final dt = DateTime.tryParse(ot['date']?.toString() ?? '');
            return dt == null || (dt.month == month && dt.year == year);
          }).toList();
    }

    return generateBOMUtf8Csv(
      filteredRecords,
      overtimeRequests: overtimeList,
      title: title,
      month: month,
      year: year,
    );
  }

  String _csvEsc(dynamic val) {
    final s = (val ?? '').toString().replaceAll('\r', ' ').replaceAll('\n', ' ').trim();
    return '"${s.replaceAll('"', '""')}"';
  }

  String _arabicDayName(DateTime dt) {
    const days = [
      'الإثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    return days[(dt.weekday - 1).clamp(0, 6)];
  }

  String _arabicAttendanceStatus(String status) {
    switch (status.trim().toLowerCase()) {
      case 'present':
        return 'حاضر';
      case 'absent':
        return 'غائب';
      case 'late':
        return 'متأخر';
      case 'leave':
      case 'onleave':
        return 'إجازة';
      default:
        return status.isEmpty ? 'حاضر' : status;
    }
  }

  String _arabicOvertimeStatus(String status) {
    switch (status.trim().toLowerCase()) {
      case 'approved':
        return 'معتمد';
      case 'processed':
        return 'معتمد ومُرحّل للمرتبات';
      case 'rejected':
        return 'مرفوض';
      case 'submitted':
        return 'مُرسل للمراجعة';
      case 'underreview':
      case 'sitemanagerreview':
      case 'departmentreview':
      case 'hrreview':
      case 'accountingreview':
        return 'قيد المراجعة ($status)';
      default:
        return status.isEmpty ? 'قيد المراجعة' : status;
    }
  }

  String generateBOMUtf8Csv(
    List<AttendanceRecordModel> records, {
    List<Map<String, dynamic>> overtimeRequests = const [],
    String? title,
    int? month,
    int? year,
  }) {
    final sb = StringBuffer('\uFEFF');
    final now = DateTime.now();
    final exportedAt =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final periodLabel =
        title ??
        ((month != null && year != null) ? 'شهر $month / $year' : 'الكشف الشامل');

    // === Header Block ===
    sb.writeln(_csvEsc('MTI Engineering Solution — كشف الحضور والانصراف والعمل الإضافي (الأوفرتايم)'));
    sb.writeln('${_csvEsc('الفترة / الدورة')},${_csvEsc(periodLabel)},${_csvEsc('تاريخ التصدير')},${_csvEsc(exportedAt)}');
    sb.writeln('');

    // === Section 1: Daily Attendance ===
    sb.writeln(_csvEsc('أولاً: سجل الحضور والانصراف اليومي'));
    sb.writeln(
      '#,التاريخ,اليوم,اسم الموظف,المشروع,الموقع,وقت الحضور,وقت الانصراف,الساعات الأساسية,إضافي الدوام (ساعة),إجمالي ساعات اليوم,الحالة,ملاحظات',
    );

    double totalRegularHours = 0.0;
    double totalAttendanceOvertime = 0.0;

    for (var i = 0; i < records.length; i++) {
      final r = records[i];
      final dt = r.date ?? r.checkInTime;
      final dateStr =
          dt != null
              ? '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}'
              : '—';
      final dayName = dt != null ? _arabicDayName(dt) : '—';
      final checkIn =
          r.checkInTime != null
              ? '${r.checkInTime!.hour.toString().padLeft(2, '0')}:${r.checkInTime!.minute.toString().padLeft(2, '0')}'
              : '—';
      final checkOut =
          r.checkOutTime != null
              ? '${r.checkOutTime!.hour.toString().padLeft(2, '0')}:${r.checkOutTime!.minute.toString().padLeft(2, '0')}'
              : '—';
      final dayTotal = r.workingHours;
      totalRegularHours += r.regularHours;
      totalAttendanceOvertime += r.overtimeHours;

      sb.writeln(
        '${i + 1},${_csvEsc(dateStr)},${_csvEsc(dayName)},${_csvEsc(r.userName ?? 'موظف')},${_csvEsc(r.projectName ?? '—')},${_csvEsc(r.siteName ?? '—')},${_csvEsc(checkIn)},${_csvEsc(checkOut)},${r.regularHours.toStringAsFixed(2)},${r.overtimeHours.toStringAsFixed(2)},${dayTotal.toStringAsFixed(2)},${_csvEsc(_arabicAttendanceStatus(r.status))},${_csvEsc(r.notes ?? '')}',
      );
    }

    sb.writeln(
      '${_csvEsc('الإجمالي')},${_csvEsc('${records.length} يوم')},,,,,,,${totalRegularHours.toStringAsFixed(2)},${totalAttendanceOvertime.toStringAsFixed(2)},${(totalRegularHours + totalAttendanceOvertime).toStringAsFixed(2)},,',
    );
    sb.writeln('');

    // === Section 2: Overtime Requests ===
    sb.writeln(_csvEsc('ثانياً: طلبات العمل الإضافي (Overtime Requests)'));
    sb.writeln(
      '#,التاريخ,اسم الموظف,المشروع,الموقع,ساعات الإضافي,حالة الاعتماد,سعر الساعة,الإجمالي المالي,السبب / الملاحظات',
    );

    double approvedOvertimeHours = 0.0;
    double pendingOvertimeHours = 0.0;
    double approvedOvertimeAmount = 0.0;

    for (var i = 0; i < overtimeRequests.length; i++) {
      final ot = overtimeRequests[i];
      final dt = DateTime.tryParse(ot['date']?.toString() ?? '');
      final dateStr =
          dt != null
              ? '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}'
              : (ot['date']?.toString().split('T').first ?? '—');
      final empName =
          ot['employeeName']?.toString() ??
          ot['userName']?.toString() ??
          'موظف';
      final hours =
          ((ot['overtimeHours'] ?? ot['hours']) as num?)?.toDouble() ?? 0.0;
      final statusRaw = ot['status']?.toString() ?? '';
      final statusLower = statusRaw.trim().toLowerCase();
      final rate = (ot['hourlyRate'] as num?)?.toDouble();
      final totalAmt = (ot['totalAmount'] as num?)?.toDouble();

      if (statusLower == 'approved' || statusLower == 'processed') {
        approvedOvertimeHours += hours;
        if (totalAmt != null) approvedOvertimeAmount += totalAmt;
      } else if (statusLower != 'rejected') {
        pendingOvertimeHours += hours;
      }

      sb.writeln(
        '${i + 1},${_csvEsc(dateStr)},${_csvEsc(empName)},${_csvEsc(ot['projectName'] ?? '—')},${_csvEsc(ot['siteName'] ?? '—')},${hours.toStringAsFixed(2)},${_csvEsc(_arabicOvertimeStatus(statusRaw))},${rate != null ? rate.toStringAsFixed(2) : '—'},${totalAmt != null ? totalAmt.toStringAsFixed(2) : '—'},${_csvEsc(ot['reason'] ?? '')}',
      );
    }

    if (overtimeRequests.isEmpty) {
      sb.writeln('${_csvEsc('لا توجد طلبات عمل إضافي مسجلة في هذه الفترة')}');
    }
    sb.writeln('');

    // === Section 3: Payroll Summary ===
    final grandTotalOvertime = totalAttendanceOvertime + approvedOvertimeHours;
    sb.writeln(_csvEsc('ثالثاً: الملخص النهائي للمرتبات (Payroll Summary)'));
    sb.writeln('${_csvEsc('البند')},${_csvEsc('القيمة')}');
    sb.writeln('${_csvEsc('إجمالي أيام الحضور المسجلة')},${records.length}');
    sb.writeln('${_csvEsc('إجمالي ساعات العمل الأساسية')},${totalRegularHours.toStringAsFixed(2)}');
    sb.writeln('${_csvEsc('ساعات الإضافي من الحضور اليومي')},${totalAttendanceOvertime.toStringAsFixed(2)}');
    sb.writeln('${_csvEsc('ساعات طلبات الأوفرتايم المعتمدة')},${approvedOvertimeHours.toStringAsFixed(2)}');
    sb.writeln('${_csvEsc('ساعات طلبات الأوفرتايم قيد المراجعة')},${pendingOvertimeHours.toStringAsFixed(2)}');
    sb.writeln('${_csvEsc('الإجمالي الكلي لساعات الإضافي المستحقة')},${grandTotalOvertime.toStringAsFixed(2)}');
    if (approvedOvertimeAmount > 0) {
      sb.writeln('${_csvEsc('إجمالي قيمة الأوفرتايم المعتمدة')},${approvedOvertimeAmount.toStringAsFixed(2)}');
    }

    return sb.toString();
  }
}
