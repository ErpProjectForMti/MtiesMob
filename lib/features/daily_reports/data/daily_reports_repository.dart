import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'daily_report_model.dart';

class DailyReportsRepository {
  final DioClient _dioClient = DioClient();

  Future<List<DailyReportModel>> getReports() async {
    try {
      final response = await _dioClient.dio.get(ApiConstants.dailySiteReports);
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
            .map((e) => DailyReportModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<String?> uploadMedia({
    required Uint8List fileBytes,
    required String fileName,
    String entityType = 'DailySiteReport',
    String? entityId,
    String purpose = 'report_photo',
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(fileBytes, filename: fileName),
        'entityType': entityType,
        if (entityId != null) 'entityId': entityId,
        'purpose': purpose,
      });

      final response = await _dioClient.dio.post(
        ApiConstants.mediaUpload,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      if (response.statusCode == 200 && response.data != null) {
        final id = response.data['id']?.toString() ??
            response.data['data']?['id']?.toString();
        return id;
      }
    } catch (_) {}
    return null;
  }

  Future<DailyReportModel> createReport(Map<String, dynamic> reportData) async {
    final response = await _dioClient.dio.post(
      ApiConstants.dailySiteReports,
      data: reportData,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final resData = response.data['data'] ?? response.data;
      return DailyReportModel.fromJson(resData as Map<String, dynamic>);
    }
    throw Exception('فشل إنشاء تقرير الموقع اليومي');
  }

  Future<bool> submitReport(String reportId) async {
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.dailySiteReports}/$reportId/submit',
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> reviewReport(String reportId, String status, {String? notes}) async {
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.dailySiteReports}/$reportId/review',
        data: {
          'status': status,
          if (notes != null) 'reviewNotes': notes,
        },
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
