import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../../core/storage/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/signalr_service.dart';
import 'offline_sync_models.dart';

class OfflineSyncService {
  static final OfflineSyncService _instance = OfflineSyncService._internal();
  factory OfflineSyncService() => _instance;
  OfflineSyncService._internal();

  final DioClient _dioClient = DioClient();
  final Uuid _uuid = const Uuid();

  static const String _attendanceKey = 'mti_offline_queue_attendance';
  static const String _reportsKey = 'mti_offline_queue_reports';
  static const String _expensesKey = 'mti_offline_queue_expenses';
  static const String _lastSyncKey = 'mti_last_sync_timestamp';

  final ValueNotifier<int> pendingCountNotifier = ValueNotifier<int>(0);
  bool _isSyncing = false;
  StreamSubscription<bool>? _signalRSub;

  /// Initialize listeners and update initial pending count
  Future<void> initialize() async {
    await updatePendingCount();

    // Listen to SignalR reconnection to automatically trigger reconciliation sync
    _signalRSub?.cancel();
    _signalRSub = SignalRService().onConnectionStateChanged.listen((connected) {
      if (connected) {
        debugPrint(
          '[OfflineSyncService] SignalR reconnected -> triggering reconnectionSync()',
        );
        reconnectionSync();
      }
    });
  }

  void dispose() {
    _signalRSub?.cancel();
  }

  /// Update total pending items count for UI badges
  Future<int> updatePendingCount() async {
    final prefs = await SharedPreferences.getInstance();
    final att = prefs.getStringList(_attendanceKey) ?? [];
    final rep = prefs.getStringList(_reportsKey) ?? [];
    final exp = prefs.getStringList(_expensesKey) ?? [];
    final total = att.length + rep.length + exp.length;
    pendingCountNotifier.value = total;
    return total;
  }

  /// Queue an Attendance Punch offline
  Future<void> queueAttendance(OfflineAttendanceSyncItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_attendanceKey) ?? [];
    list.add(jsonEncode(item.toJson()));
    await prefs.setStringList(_attendanceKey, list);
    await updatePendingCount();
    debugPrint(
      '[OfflineSyncService] Queued offline attendance: ${item.clientPunchId}',
    );
  }

  /// Queue a Daily Site Report offline
  Future<void> queueDailyReport(OfflineDailyReportSyncItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_reportsKey) ?? [];
    list.add(jsonEncode(item.toJson()));
    await prefs.setStringList(_reportsKey, list);
    await updatePendingCount();
    debugPrint(
      '[OfflineSyncService] Queued offline report: ${item.clientReportId}',
    );
  }

  /// Queue an Expense offline
  Future<void> queueExpense(OfflineExpenseSyncItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_expensesKey) ?? [];
    list.add(jsonEncode(item.toJson()));
    await prefs.setStringList(_expensesKey, list);
    await updatePendingCount();
    debugPrint(
      '[OfflineSyncService] Queued offline expense: ${item.clientExpenseId}',
    );
  }

  /// Read all pending attendance items
  Future<List<OfflineAttendanceSyncItem>> getPendingAttendance() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_attendanceKey) ?? [];
    return list
        .map(
          (s) => OfflineAttendanceSyncItem.fromJson(
            jsonDecode(s) as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  /// Read all pending daily reports
  Future<List<OfflineDailyReportSyncItem>> getPendingDailyReports() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_reportsKey) ?? [];
    return list
        .map(
          (s) => OfflineDailyReportSyncItem.fromJson(
            jsonDecode(s) as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  /// Read all pending expenses
  Future<List<OfflineExpenseSyncItem>> getPendingExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_expensesKey) ?? [];
    return list
        .map(
          (s) => OfflineExpenseSyncItem.fromJson(
            jsonDecode(s) as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  /// Synchronize all pending offline batches to POST /api/Sync/offline-batch
  Future<OfflineBatchSyncResultDto?> syncOfflineBatch() async {
    if (_isSyncing) return null;
    _isSyncing = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final attItems = await getPendingAttendance();
      final repItems = await getPendingDailyReports();
      final expItems = await getPendingExpenses();

      if (attItems.isEmpty && repItems.isEmpty && expItems.isEmpty) {
        _isSyncing = false;
        return null;
      }

      final deviceId = await StorageService().getOrCreateDeviceId();
      final batchId = 'batch_${_uuid.v4()}';
      final payload = {
        'batchId': batchId,
        'deviceId': deviceId,
        'platform':
            Platform.isAndroid ? 'Android' : (Platform.isIOS ? 'iOS' : 'Web'),
        'deviceTimestamp': DateTime.now().toIso8601String(),
        'attendanceLogs':
            attItems.map((e) => e.toJson(fallbackDeviceId: deviceId)).toList(),
        'dailyReports': repItems.map((e) => e.toJson()).toList(),
        'expenses': expItems.map((e) => e.toJson()).toList(),
      };

      debugPrint(
        '[OfflineSyncService] Sending batch sync: $batchId with '
        '${attItems.length} punches, ${repItems.length} reports, ${expItems.length} expenses',
      );

      dynamic response;
      try {
        response = await _dioClient.dio.post(
          ApiConstants.syncOfflineBatch,
          data: payload,
        );
      } catch (_) {
        try {
          response = await _dioClient.dio.post(
            ApiConstants.syncPush,
            data: payload,
          );
        } catch (e) {
          rethrow;
        }
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic rawData = response.data['data'] ?? response.data;
        final result = OfflineBatchSyncResultDto.fromJson(
          rawData as Map<String, dynamic>,
        );

        final syncedSet = result.syncedItemIds.toSet();

        // Clear synced items or all if completely successful
        if (result.success && result.errors.isEmpty) {
          await prefs.remove(_attendanceKey);
          await prefs.remove(_reportsKey);
          await prefs.remove(_expensesKey);
        } else {
          // Remove only acknowledged items
          final remainingAtt =
              attItems
                  .where((it) => !syncedSet.contains(it.clientPunchId))
                  .map((e) => jsonEncode(e.toJson()))
                  .toList();
          final remainingRep =
              repItems
                  .where((it) => !syncedSet.contains(it.clientReportId))
                  .map((e) => jsonEncode(e.toJson()))
                  .toList();
          final remainingExp =
              expItems
                  .where((it) => !syncedSet.contains(it.clientExpenseId))
                  .map((e) => jsonEncode(e.toJson()))
                  .toList();

          await prefs.setStringList(_attendanceKey, remainingAtt);
          await prefs.setStringList(_reportsKey, remainingRep);
          await prefs.setStringList(_expensesKey, remainingExp);
        }

        if (result.serverSyncTime != null &&
            result.serverSyncTime!.isNotEmpty) {
          await prefs.setString(_lastSyncKey, result.serverSyncTime!);
        }

        await updatePendingCount();
        return result;
      }
    } catch (e) {
      debugPrint('[OfflineSyncService] Batch sync failed: $e');
    } finally {
      _isSyncing = false;
    }
    return null;
  }

  /// Reconnection Sync: GET /api/Sync?since={lastTimestamp}
  Future<SyncResponseDto?> reconnectionSync() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastSync = prefs.getString(_lastSyncKey);

      final queryParams = <String, dynamic>{};
      if (lastSync != null && lastSync.isNotEmpty) {
        queryParams['since'] = lastSync;
      }

      dynamic response;
      try {
        response = await _dioClient.dio.get(
          ApiConstants.syncChanges,
          queryParameters: queryParams,
        );
      } catch (_) {
        try {
          response = await _dioClient.dio.get(
            ApiConstants.sync,
            queryParameters: queryParams,
          );
        } catch (_) {}
      }
      if (response == null) {
        try {
          response = await _dioClient.dio.get(
            ApiConstants.syncPull,
            queryParameters: queryParams,
          );
        } catch (e) {
          rethrow;
        }
      }

      if (response.statusCode == 200) {
        final dynamic rawData = response.data['data'] ?? response.data;
        final result = SyncResponseDto.fromJson(
          rawData as Map<String, dynamic>,
        );

        if (result.serverTimestamp != null &&
            result.serverTimestamp!.isNotEmpty) {
          await prefs.setString(_lastSyncKey, result.serverTimestamp!);
        }

        // If we also have pending offline items, flush them
        final pending = await updatePendingCount();
        if (pending > 0) {
          await syncOfflineBatch();
        }

        return result;
      }
    } catch (e) {
      debugPrint('[OfflineSyncService] Reconnection sync error: $e');
    }
    return null;
  }
}
