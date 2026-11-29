import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/media_service.dart';
import 'daily_report_model.dart';

class DailyReportsRepository {
  final DioClient _dioClient = DioClient();
  String? lastError;

  String _parseDioError(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map) {
      final msg = data['message']?.toString() ?? data['title']?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
      if (data['errors'] is Map) {
        final errs = (data['errors'] as Map)
            .values
            .expand((v) => v is List ? v : [v])
            .join(' • ');
        if (errs.isNotEmpty) return errs;
      }
    } else if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }
    return '$fallback (${e.response?.statusCode ?? e.type.name})';
  }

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
      throw Exception(
        'تعذر جلب التقارير من الخادم (رمز: ${response.statusCode ?? 'غير معروف'}).',
      );
    } on DioException catch (e) {
      final msg =
          (e.response?.data is Map)
              ? e.response?.data['message']?.toString()
              : null;
      throw Exception(
        msg?.isNotEmpty == true
            ? msg!
            : 'تعذر الاتصال بالخادم أثناء جلب التقارير (${e.response?.statusCode ?? 'شبكة'}).',
      );
    }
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
    lastError = null;
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.dailySiteReports}/$reportId/submit',
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
      lastError = 'فشل الإرسال (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'تعذر إرسال التقرير للاعتماد');
      debugPrint('[DailyReportsRepo] submitReport error: $lastError');
      return false;
    }
  }

  Future<bool> reviewReport(
    String reportId,
    String status, {
    String? notes,
  }) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.dailySiteReports}/$reportId/review',
        data: {
          'status': status,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        },
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
      lastError = 'تعذر تنفيذ المراجعة (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'تعذر تنفيذ المراجعة على الخادم');
      debugPrint('[DailyReportsRepo] reviewReport error: $lastError');
      return false;
    }
  }

  Future<bool> updateReport(String reportId, Map<String, dynamic> data) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.put(
        '${ApiConstants.dailySiteReports}/$reportId',
        data: data,
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
      lastError = 'تعذر تحديث التقرير (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'فشل تحديث التقرير من الخادم');
      debugPrint('[DailyReportsRepo] updateReport error: $lastError');
      return false;
    }
  }

  Future<bool> deleteReport(String reportId) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.delete(
        '${ApiConstants.dailySiteReports}/$reportId',
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
      lastError = 'تعذر حذف التقرير (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'تعذر حذف التقرير');
      debugPrint('[DailyReportsRepo] deleteReport error: $lastError');
      return false;
    }
  }

  Future<bool> createCorrection(
    String reportId,
    Map<String, dynamic> data,
  ) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.dailySiteReports}/$reportId/correction',
        data: data,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      }
      lastError = 'فشل حفظ ملحق التصحيح (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'فشل حفظ ملحق التصحيح');
      debugPrint('[DailyReportsRepo] createCorrection error: $lastError');
      return false;
    }
  }

  String getReportPdfUrl(String reportId) {
    return ApiConstants.dailySiteReportPdf(reportId);
  }

  Future<DailyReportModel?> getReportDetails(String reportId) async {
    try {
      final response = await _dioClient.dio.get(
        '${ApiConstants.dailySiteReports}/$reportId',
      );
      if (response.statusCode == 200 && response.data != null) {
        final raw =
            (response.data is Map && response.data['data'] is Map)
                ? response.data['data']
                : response.data;
        if (raw is Map) {
          return DailyReportModel.fromJson(Map<String, dynamic>.from(raw));
        }
      }
    } on DioException catch (e) {
      debugPrint(
        '[DailyReportsRepo] getReportDetails error: ${_parseDioError(e, 'فشل جلب التفاصيل')}',
      );
    }
    return null;
  }

  Future<Uint8List?> downloadReportPdf(String reportId) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.get<List<int>>(
        '${ApiConstants.dailySiteReports}/$reportId/pdf',
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      if (response.statusCode == 200 && response.data != null) {
        return Uint8List.fromList(response.data!);
      }
      lastError = 'تعذر تحميل ملف PDF (${response.statusCode})';
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'تعذر تحميل ملف PDF من الخادم');
      debugPrint('[DailyReportsRepo] downloadReportPdf error: $lastError');
    }
    return null;
  }
}
