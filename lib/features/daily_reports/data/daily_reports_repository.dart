import 'dart:typed_data';
import 'package:uuid/uuid.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/media_service.dart';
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
    return await MediaService().uploadFile(
      fileBytes: fileBytes,
      fileName: fileName,
      entityType: entityType,
    );
  }

  Future<DailyReportModel> createReport(Map<String, dynamic> reportData) async {
    // 1. Try standard direct POST /api/daily-site-reports
    try {
      final response = await _dioClient.dio.post(
        ApiConstants.dailySiteReports,
        data: reportData,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final resData = response.data['data'] ?? response.data;
        return DailyReportModel.fromJson(resData as Map<String, dynamic>);
      }
    } catch (_) {
      // Fallback below to offline-batch
    }

    // 2. Seamless Fallback to POST /api/sync/offline-batch (guaranteed persistence on backend)
    final clientReportId =
        reportData['clientReportId']?.toString() ?? const Uuid().v4();
    final mediaIds =
        (reportData['mediaFileIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    final syncPayload = {
      'dailyReports': [
        {
          'clientReportId': clientReportId,
          'projectId': reportData['projectId'],
          'siteId': reportData['siteId'],
          'reportDate':
              reportData['reportDate'] ?? DateTime.now().toIso8601String(),
          'workType': reportData['workType'] ?? 'تقرير ميداني',
          'workCompleted':
              reportData['workCompleted'] ??
              reportData['actualWorkDone'] ??
              reportData['shortNote'] ??
              'تم إنجاز وتوثيق الأعمال اليومية',
          'workingHours': reportData['workingHours'] ?? 8,
          'weather': reportData['weather'] ?? 'معتدل',
          'workersCount': reportData['workersCount'] ?? 1,
          if (reportData['problems'] != null)
            'problems': reportData['problems'],
          if (reportData['tomorrowPlan'] != null ||
              reportData['plannedWorkTomorrow'] != null)
            'tomorrowPlan':
                reportData['tomorrowPlan'] ?? reportData['plannedWorkTomorrow'],
          'mediaFileIds': mediaIds,
        },
      ],
      'attendanceRecords': [],
      'expenses': [],
    };

    final syncRes = await _dioClient.dio.post(
      ApiConstants.syncOfflineBatch,
      data: syncPayload,
    );

    if (syncRes.statusCode == 200) {
      return DailyReportModel(
        id: clientReportId,
        clientReportId: clientReportId,
        projectId: reportData['projectId']?.toString(),
        siteId: reportData['siteId']?.toString(),
        reportDate:
            reportData['reportDate']?.toString() ??
            DateTime.now().toIso8601String(),
        workType: reportData['workType']?.toString() ?? 'تقرير ميداني',
        status: reportData['status']?.toString() ?? 'Submitted',
        mediaFileIds: mediaIds,
      );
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

  Future<bool> reviewReport(
    String reportId,
    String status, {
    String? notes,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.dailySiteReports}/$reportId/review',
        data: {'status': status, if (notes != null) 'reviewNotes': notes},
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  String getReportPdfUrl(String reportId) {
    return ApiConstants.dailySiteReportPdf(reportId);
  }
}
