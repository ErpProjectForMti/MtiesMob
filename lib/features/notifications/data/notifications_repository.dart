import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'notification_model.dart';

class NotificationsRepository {
  final DioClient _dioClient = DioClient();

  String _parseDioError(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map) {
      final msg = data['message']?.toString() ?? data['title']?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
    } else if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }
    return '$fallback (${e.response?.statusCode ?? e.type.name})';
  }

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
      throw Exception('تعذر تحميل الإشعارات (${response.statusCode})');
    } on DioException catch (e) {
      throw Exception(
        _parseDioError(e, 'تعذر الاتصال بالخادم أثناء جلب الإشعارات'),
      );
    } catch (e) {
      debugPrint('[NotificationsRepository] getNotifications error: $e');
      rethrow;
    }
  }

  Future<bool> markAsRead(String id) async {
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.notifications}/$id/read',
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[NotificationsRepository] markAsRead error: $e');
      return false;
    }
  }

  Future<bool> markAllAsRead() async {
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.notifications}/read-all',
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[NotificationsRepository] markAllAsRead error: $e');
      return false;
    }
  }

  Future<bool> deleteNotification(String id) async {
    try {
      final response = await _dioClient.dio.delete(
        '${ApiConstants.notifications}/$id',
      );
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      debugPrint('[NotificationsRepository] deleteNotification error: $e');
      return false;
    }
  }

  Future<bool> clearAllNotifications() async {
    try {
      final response = await _dioClient.dio.delete(ApiConstants.notifications);
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      debugPrint('[NotificationsRepository] clearAllNotifications error: $e');
      return false;
    }
  }
}
