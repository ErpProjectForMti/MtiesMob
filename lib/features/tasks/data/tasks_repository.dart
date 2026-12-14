import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'task_model.dart';

class TasksRepository {
  final DioClient _dioClient = DioClient();
  String? lastError;
  static final Map<String, Map<String, dynamic>> _detailsCache = {};

  static void clearDetailsCache([String? taskId]) {
    if (taskId != null) {
      _detailsCache.remove(taskId);
    } else {
      _detailsCache.clear();
    }
  }

  Map<String, dynamic>? getCachedTaskDetails(String id) => _detailsCache[id];

  List<dynamic> _extractList(dynamic data) {
    if (data == null) return [];
    if (data is List) return data;
    if (data is Map) {
      final nestedData =
          data['data'] ?? data['Data'] ?? data['result'] ?? data['Result'];
      if (nestedData is List) return nestedData;
      if (nestedData is Map) {
        final innerItems =
            nestedData['items'] ??
            nestedData['Items'] ??
            nestedData['data'] ??
            nestedData['Data'] ??
            nestedData['values'] ??
            nestedData['Values'];
        if (innerItems is List) return innerItems;
      }
      final directItems =
          data['items'] ??
          data['Items'] ??
          data['values'] ??
          data['Values'] ??
          data['records'] ??
          data['Records'];
      if (directItems is List) return directItems;
    }
    return [];
  }

  Future<List<TaskModel>> getTasks({
    String? status,
    String? priority,
    bool allActive = false,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (allActive) queryParams['allActive'] = 'true';
      if (status != null && status.isNotEmpty) queryParams['status'] = status;
      if (priority != null && priority.isNotEmpty) {
        queryParams['priority'] = priority;
      }

      final response = await _dioClient.dio.get(
        ApiConstants.tasks,
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data != null) {
        final list = _extractList(response.data);
        final List<TaskModel> tasks = [];
        for (final raw in list) {
          try {
            if (raw is Map) {
              tasks.add(TaskModel.fromJson(Map<String, dynamic>.from(raw)));
            }
          } catch (e) {
            debugPrint('[TasksRepository] Error parsing task item: $e');
          }
        }
        return tasks;
      }
    } catch (e, stack) {
      debugPrint('[TasksRepository] getTasks error: $e\n$stack');
    }
    return [];
  }

  Future<bool> updateTaskStatus({
    required String id,
    required String status,
    required int progressPercentage,
    String? notes,
    List<String> attachmentMediaIds = const [],
  }) async {
    try {
      final response = await _dioClient.dio.put(
        '${ApiConstants.tasks}/$id/status',
        data: {
          'status': status,
          'progressPercentage': progressPercentage,
          'notes': notes ?? '',
          'attachmentMediaIds': attachmentMediaIds,
        },
      );

      if (response.statusCode == 200) {
        clearDetailsCache(id);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[TasksRepository] updateTaskStatus error: $e');
      return false;
    }
  }

  Future<bool> createTask({
    required String title,
    String? description,
    required String projectId,
    String? siteId,
    required String priority,
    DateTime? dueDate,
    String? assignedToUserId,
    String? assignedToTeamId,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConstants.tasks,
        data: {
          'title': title,
          'description': description ?? '',
          'projectId': projectId,
          if (siteId != null && siteId.isNotEmpty) 'siteId': siteId,
          'priority': priority,
          if (dueDate != null) 'dueAt': dueDate.toIso8601String(),
          if (assignedToUserId != null && assignedToUserId.isNotEmpty)
            'assignedToUserId': assignedToUserId,
          if (assignedToTeamId != null && assignedToTeamId.isNotEmpty)
            'assignedToTeamId': assignedToTeamId,
        },
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('[TasksRepository] createTask error: $e');
      return false;
    }
  }

  Future<bool> deleteTask(String id) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.delete('${ApiConstants.tasks}/$id');
      if (response.statusCode == 200 || response.statusCode == 204) {
        _detailsCache.remove(id);
        return true;
      }
      lastError = 'تعذر حذف المهمة (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        lastError = data['message'].toString();
      } else {
        lastError = 'فشل حذف المهمة (${e.response?.statusCode ?? e.type.name})';
      }
      debugPrint('[TasksRepository] deleteTask error: $lastError');
      return false;
    } catch (e) {
      lastError = e.toString();
      return false;
    }
  }

  Future<Map<String, dynamic>?> getTaskDetails(
    String id, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _detailsCache.containsKey(id)) {
      return _detailsCache[id];
    }
    try {
      final response = await _dioClient.dio.get('${ApiConstants.tasks}/$id');
      if (response.statusCode == 200 && response.data != null) {
        final raw = response.data;
        final inner = (raw is Map && raw['data'] is Map) ? raw['data'] : raw;
        if (inner is Map) {
          final parsed = Map<String, dynamic>.from(inner);
          _detailsCache[id] = parsed;
          return parsed;
        }
      }
    } catch (e) {
      debugPrint('[TasksRepository] getTaskDetails error: $e');
    }
    return _detailsCache[id];
  }

  Future<bool> addTaskComment(String id, String content) async {
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.tasks}/$id/comments',
        data: jsonEncode(content),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        clearDetailsCache(id);
        return true;
      }
      return false;
    } on DioException catch (e) {
      debugPrint(
        '[TasksRepository] addTaskComment error: ${e.response?.statusCode} ${e.response?.data}',
      );
      return false;
    } catch (e) {
      debugPrint('[TasksRepository] addTaskComment error: $e');
      return false;
    }
  }
}
