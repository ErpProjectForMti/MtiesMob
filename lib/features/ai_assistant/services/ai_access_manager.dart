import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/storage_service.dart';

/// يدير فحص وتخزين صلاحية وصول المستخدم لمنظومة الذكاء الاصطناعي (AI Chat Access)
/// بناءً على إعدادات لوحة التحكم (Admin Panel) وتوجيهات الباك إند.
class AiAccessManager {
  static final ValueNotifier<bool> _notifier = ValueNotifier<bool>(false);

  /// مستمع تفاعلي لتحديث واجهات فلاتر فورياً (ValueListenableBuilder)
  static ValueNotifier<bool> get notifier => _notifier;

  /// حالة ظهور ميزة الذكاء الاصطناعي الحالية
  static bool get isAiFeatureVisible => _notifier.value;
  static set isAiFeatureVisible(bool value) {
    if (_notifier.value != value) {
      _notifier.value = value;
    }
  }

  /// التحقق من صلاحية المستخدم للذكاء الاصطناعي من خلال المسار:
  /// GET /api/ai/me/quota
  /// الشرط الأساسي: (isAiEnabled == true) && (canChat == true)
  static Future<bool> checkUserAiAccess([String? token]) async {
    try {
      final storage = StorageService();
      final effectiveToken = token ?? await storage.getAccessToken();

      if (effectiveToken == null || effectiveToken.isEmpty) {
        isAiFeatureVisible = false;
        return false;
      }

      final dio = DioClient().dio;
      final response = await dio.get(
        ApiConstants.aiMeQuota,
        options: Options(
          headers: {
            'Authorization': 'Bearer $effectiveToken',
            'Content-Type': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        final raw = response.data;
        final data = raw is Map<String, dynamic> ? (raw['data'] ?? raw) : null;
        if (data is Map<String, dynamic>) {
          final isAiEnabled = data['isAiEnabled'] == true;
          final canChat = data['canChat'] == true;
          final hasAccess = isAiEnabled && canChat;
          isAiFeatureVisible = hasAccess;
          return hasAccess;
        }
      }

      isAiFeatureVisible = false;
      return false;
    } catch (e) {
      debugPrint('[AiAccessManager] checkUserAiAccess error: $e');
      isAiFeatureVisible = false;
      return false;
    }
  }
}

