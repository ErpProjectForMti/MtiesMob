import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'search_model.dart';

class SearchException implements Exception {
  final String message;
  const SearchException(this.message);
  @override
  String toString() => message;
}

class SearchRepository {
  final DioClient _dio = DioClient();

  Future<GlobalSearchResultModel> search({
    required String query,
    String? entityType,
    String? projectId,
    String? siteId,
  }) async {
    if (query.trim().isEmpty) {
      return GlobalSearchResultModel();
    }

    try {
      final res = await _dio.dio.get(
        ApiConstants.search,
        queryParameters: {
          'q': query.trim(),
          if (entityType != null && entityType != 'All')
            'entityType': entityType,
          if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
          if (siteId != null && siteId.isNotEmpty) 'siteId': siteId,
        },
      );

      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        final map =
            d is Map<String, dynamic>
                ? (d['data'] is Map<String, dynamic>
                    ? d['data'] as Map<String, dynamic>
                    : d)
                : null;
        if (map != null) {
          return GlobalSearchResultModel.fromJson(map);
        }
      }

      throw SearchException(
        'تعذر تنفيذ البحث (رمز الحالة: ${res.statusCode ?? 'غير معروف'}).',
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw const SearchException(
          'تعذر الاتصال بالخادم أثناء البحث، يرجى التحقق من الإنترنت.',
        );
      }
      throw SearchException(
        'فشل البحث (${e.response?.statusCode ?? 'شبكة'}).',
      );
    } catch (e) {
      if (e is SearchException) rethrow;
      throw const SearchException('حدث خطأ غير متوقع أثناء البحث.');
    }
  }
}
