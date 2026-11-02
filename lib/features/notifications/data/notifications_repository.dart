import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'notification_model.dart';

class NotificationsRepository {
  final DioClient _dioClient = DioClient();

  Future<List<AppNotificationModel>> getNotifications() async {
    try {
      final response = await _dioClient.dio.get(
        ApiConstants.notifications,
        queryParameters: {'pageSize': 30, 'unreadOnly': false},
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
            .map(
              (e) => AppNotificationModel.fromJson(e as Map<String, dynamic>),
            )
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<bool> markAsRead(String id) async {
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.notifications}/$id/read',
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> markAllAsRead() async {
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.notifications}/read-all',
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
