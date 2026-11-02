import 'dart:io';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../models/daily_site_report_model.dart';
import '../../../services/mti_api_service.dart';
import 'document_model.dart';

class DocumentsRepository {
  final DioClient _dioClient = DioClient();

  Future<List<DocumentModel>> getDocuments({String? projectId}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (projectId != null) queryParams['projectId'] = projectId;

      final response = await _dioClient.dio.get(
        ApiConstants.documents,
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
            .map((e) => DocumentModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<ProjectDocumentDto> uploadFinalProjectDocument({
    required String projectId,
    required String title,
    required String description,
    required String documentTypeId,
    required File documentFile,
  }) async {
    return await MtiApiService(_dioClient.dio).uploadFinalProjectDocument(
      projectId: projectId,
      title: title,
      description: description,
      documentTypeId: documentTypeId,
      documentFile: documentFile,
    );
  }
}
