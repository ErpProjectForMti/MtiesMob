// lib/services/mti_api_service.dart
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../core/services/media_service.dart';
import '../models/daily_site_report_model.dart';

class MtiApiService {
  final Dio _dio;

  MtiApiService([Dio? dio]) : _dio = dio ?? DioClient().dio;

  // 1. جلب التقارير اليومية مع فلترة المشروع والحالة والتاريخ
  Future<List<DailySiteReportDto>> getDailyReports({
    String? projectId,
    String? status,
    String? date,
  }) async {
    final response = await _dio.get(
      ApiConstants.dailySiteReports,
      queryParameters: {
        if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
        if (status != null && status.isNotEmpty) 'status': status,
        if (date != null && date.isNotEmpty) 'date': date,
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      dynamic data = response.data;
      List<dynamic> list = [];
      if (data is List) {
        list = data;
      } else if (data is Map<String, dynamic>) {
        if (data['data'] is List) {
          list = data['data'] as List<dynamic>;
        } else if (data['items'] is List) {
          list = data['items'] as List<dynamic>;
        }
      }
      return list
          .map((e) => DailySiteReportDto.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception(response.data?['message'] ?? 'فشل جلب التقارير اليومية');
  }

  // 2. إنشاء تقرير يومي جديد
  Future<DailySiteReportDto> createDailyReport(
    CreateDailyReportRequest request,
  ) async {
    try {
      final response = await _dio.post(
        ApiConstants.dailySiteReports,
        data: request.toJson(),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final resData = response.data['data'] ?? response.data;
        return DailySiteReportDto.fromJson(resData as Map<String, dynamic>);
      }
    } catch (_) {
      // Seamless fallback to offline-batch for guaranteed persistence
      final clientReportId = const Uuid().v4();
      final syncPayload = {
        'dailyReports': [
          {
            'clientReportId': clientReportId,
            'projectId': request.projectId,
            'siteId': request.siteId,
            'reportDate': request.reportDate,
            'workType': 'تقرير ميداني',
            'workCompleted': request.workCompleted,
            'manpower': request.manpower,
            'problems': request.problems,
            'materialsReceived': request.materialsReceived,
            'materialsUsed': request.materialsUsed,
            'equipment': request.equipment,
            'safetyNotes': request.safetyNotes,
            'tomorrowPlan': request.tomorrowPlan,
            'workingHours': 8,
            'mediaFileIds': [],
          },
        ],
        'attendanceRecords': [],
        'expenses': [],
      };
      final syncRes = await _dio.post(
        ApiConstants.syncOfflineBatch,
        data: syncPayload,
      );
      if (syncRes.statusCode == 200) {
        return DailySiteReportDto(
          id: clientReportId,
          projectId: request.projectId,
          projectName: '',
          siteId: request.siteId,
          siteName: '',
          engineerUserId: '',
          engineerUserName: 'مهندس الموقع',
          reportDate: request.reportDate,
          status: 'Submitted',
          revisionNumber: 1,
          isImmutable: false,
          workCompleted: request.workCompleted,
        );
      }
    }
    throw Exception('فشل حفظ التقرير اليومي');
  }

  // 3. رفع صورة أو مرفق وإضافته للتقرير اليومي
  Future<void> uploadReportAttachment({
    required String reportId,
    required String projectId,
    required String siteId,
    required File file,
    required String caption,
  }) async {
    String fileName = file.path.split(Platform.pathSeparator).last;
    String? mediaId;

    // خطوة أ: رفع ملف الميديا أولاً عبر Endpoint الميديا الموحد مع التخزين المباشر Backblaze B2 كبديل موثوق
    try {
      FormData formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
        'projectId': projectId,
        'siteId': siteId,
        'entityType': 'DailySiteReport',
        'entityId': reportId,
      });
      final uploadRes = await _dio.post(
        ApiConstants.mediaUpload,
        data: formData,
      );
      if (uploadRes.data != null && uploadRes.data['data'] != null) {
        mediaId = uploadRes.data['data']['id']?.toString();
      }
    } catch (_) {
      // Fallback to direct Backblaze B2 storage
      final fileBytes = await file.readAsBytes();
      mediaId = await MediaService().uploadFile(
        fileBytes: fileBytes,
        fileName: fileName,
        entityType: 'DailySiteReport',
      );
    }

    if (mediaId == null || mediaId.isEmpty) {
      throw Exception('فشل رفع ملف المرفق إلى السحابة');
    }

    // خطوة ب: ربط الميديا بالتقرير اليومي
    try {
      await _dio.post(
        '${ApiConstants.dailySiteReports}/$reportId/attachments',
        data: {'mediaFileId': mediaId, 'caption': caption},
      );
    } catch (_) {
      // Ignore if already linked in offline sync
    }
  }

  // 4. إرسال التقرير اليومي للاعتماد (Submit)
  Future<void> submitReport(String reportId) async {
    final response = await _dio.post(
      '${ApiConstants.dailySiteReports}/$reportId/submit',
    );
    if (response.data != null && response.data['success'] == false) {
      throw Exception(response.data['message'] ?? 'فشل إرسال التقرير للاعتماد');
    }
  }

  // 5. رفع مستند نهائي للمشروع (Final Engineering Document)
  Future<ProjectDocumentDto> uploadFinalProjectDocument({
    required String projectId,
    required String title,
    required String description,
    required String documentTypeId,
    required File documentFile,
    String category = 'SiteDocuments',
  }) async {
    // 1. إنشاء سجل المستند
    final createDocRes = await _dio.post(
      ApiConstants.documents,
      data: {
        'projectId': projectId,
        'title': title,
        'description': description,
        'documentTypeId': documentTypeId,
        'category': category,
      },
    );

    if (createDocRes.data != null && createDocRes.data['success'] == false) {
      throw Exception(
        createDocRes.data['message']?.toString() ?? 'فشل إنشاء سجل المستند',
      );
    }

    final docData = createDocRes.data['data'] ?? createDocRes.data;
    final docId = docData['id'];

    // 2. رفع إصدار الملف (File Version) للمستند
    String fileName = documentFile.path.split(Platform.pathSeparator).last;
    FormData formData = FormData.fromMap({
      'File': await MultipartFile.fromFile(
        documentFile.path,
        filename: fileName,
      ),
      'ChangeReason': 'النسخة الأصلية المرفوعة من التطبيق الميداني',
    });

    final verRes = await _dio.post(
      '${ApiConstants.documents}/$docId/versions',
      data: formData,
    );
    if (verRes.data != null && verRes.data['success'] == false) {
      throw Exception(
        verRes.data['message']?.toString() ?? 'فشل رفع ملف النسخة',
      );
    }

    return ProjectDocumentDto.fromJson(docData as Map<String, dynamic>);
  }

  // 6. الحصول على رابط استعراض آمن للملف بدون 401
  String getSafePreviewUrl(String mediaOrDocId) {
    return '${_dio.options.baseUrl}/api/media/$mediaOrDocId/download?inline=true';
  }
}
