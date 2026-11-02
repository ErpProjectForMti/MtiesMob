import '../../../core/network/dio_client.dart';
import 'search_model.dart';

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
        '/api/search',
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
    } catch (_) {}

    return GlobalSearchResultModel(query: query);
  }
}
