import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'task_model.dart';

class TasksRepository {
  final DioClient _dioClient = DioClient();

  Future<List<TaskModel>> getTasks({String? status, String? priority}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (status != null && status.isNotEmpty) queryParams['status'] = status;
      if (priority != null && priority.isNotEmpty) {
        queryParams['priority'] = priority;
      }

      final response = await _dioClient.dio.get(
        ApiConstants.tasks,
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<dynamic> items = [];
        if (data is List) {
          items = data;
        } else if (data is Map<String, dynamic>) {
          if (data['data'] is List) {
            items = data['data'] as List<dynamic>;
          } else if (data['data'] is Map<String, dynamic> &&
              data['data']['items'] is List) {
            items = data['data']['items'] as List<dynamic>;
          } else if (data['items'] is List) {
            items = data['items'] as List<dynamic>;
          }
        }

        return items
            .map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<bool> updateTaskStatus({
    required String id,
    required String status,
    required int progressPercentage,
    String? notes,
    List<String> attachmentMediaIds = const [],
  }) async {
    final response = await _dioClient.dio.put(
      '${ApiConstants.tasks}/$id/status',
      data: {
        'status': status,
        'progressPercentage': progressPercentage,
        'notes': notes ?? '',
        'attachmentMediaIds': attachmentMediaIds,
      },
    );

    return response.statusCode == 200;
  }

  Future<bool> createTask({
    required String title,
    String? description,
    required String projectId,
    String? siteId,
    required String priority,
    DateTime? dueDate,
    String? assignedToUserId,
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
          if (dueDate != null) 'dueDate': dueDate.toIso8601String(),
          if (assignedToUserId != null && assignedToUserId.isNotEmpty)
            'assignedToUserId': assignedToUserId,
        },
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (_) {
      return false;
    }
  }
}
