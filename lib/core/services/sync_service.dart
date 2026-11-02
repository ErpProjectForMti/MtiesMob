import 'package:flutter/foundation.dart';
import '../constants/api_constants.dart';
import '../network/dio_client.dart';
import '../storage/storage_service.dart';

class SyncResult {
  final String? serverTimestamp;
  final List<dynamic> newMessages;
  final List<dynamic> newNotifications;
  final List<dynamic> updatedTasks;
  final List<dynamic> projectChanges;

  SyncResult({
    this.serverTimestamp,
    this.newMessages = const [],
    this.newNotifications = const [],
    this.updatedTasks = const [],
    this.projectChanges = const [],
  });

  factory SyncResult.fromJson(Map<String, dynamic> json) {
    final map =
        (json['data'] is Map<String, dynamic>)
            ? json['data'] as Map<String, dynamic>
            : json;
    return SyncResult(
      serverTimestamp: map['serverTimestamp']?.toString(),
      newMessages: (map['newMessages'] as List<dynamic>?) ?? [],
      newNotifications: (map['newNotifications'] as List<dynamic>?) ?? [],
      updatedTasks: (map['updatedTasks'] as List<dynamic>?) ?? [],
      projectChanges: (map['projectChanges'] as List<dynamic>?) ?? [],
    );
  }
}

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final DioClient _dio = DioClient();
  final StorageService _storage = StorageService();

  Future<SyncResult?> syncDelta() async {
    try {
      final lastSync = await _storage.getLastSync();
      final queryParams = <String, dynamic>{};
      if (lastSync != null && lastSync.isNotEmpty) {
        queryParams['since'] = lastSync;
      }

      final response = await _dio.dio.get(
        ApiConstants.sync,
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        final result = SyncResult.fromJson(data);

        if (result.serverTimestamp != null) {
          await _storage.saveLastSync(result.serverTimestamp!);
        }

        debugPrint(
          'Sync completed: ${result.newMessages.length} msgs, ${result.newNotifications.length} notifs, ${result.updatedTasks.length} tasks',
        );
        return result;
      }
    } catch (e) {
      debugPrint('Sync Service error: $e');
    }
    return null;
  }
}
