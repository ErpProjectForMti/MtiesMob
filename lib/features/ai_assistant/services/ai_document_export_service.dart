import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/storage_service.dart';

class AiDocumentExportService {
  final DioClient _dioClient = DioClient();
  final StorageService _storage = StorageService();

  /// Export and download AI response in PDF, Excel, Word, or PowerPoint formats
  Future<String?> exportAndDownloadAiMessage({
    required String messageId,
    required String format, // 'pdf', 'excel', 'word', 'powerpoint'
    String? customTitle,
    String? token,
    void Function(int received, int total)? onProgress,
  }) async {
    final effectiveToken = token ?? await _storage.getAccessToken();
    final dio = _dioClient.dio;

    try {
      final String extension =
          format == 'pdf'
              ? 'pdf'
              : (format == 'excel'
                  ? 'xlsx'
                  : (format == 'word' ? 'docx' : 'pptx'));
      final prefix =
          customTitle != null && customTitle.isNotEmpty
              ? customTitle.replaceAll(RegExp(r'[^\w\s\u0600-\u06FF-]'), '_')
              : 'MTI_Report_$format';
      String fileName =
          '${prefix}_${DateTime.now().millisecondsSinceEpoch}.$extension';

      String downloadUrl = ApiConstants.aiMessageExportDownload(
        messageId,
        format,
      );

      // 1. Try optional export registration if supported, fallback directly to download
      try {
        final response = await dio.post(
          ApiConstants.aiMessageExport(messageId),
          data: {
            'format': format,
            if (customTitle != null && customTitle.isNotEmpty)
              'customTitle': customTitle,
          },
          options: Options(
            headers: {
              if (effectiveToken != null)
                'Authorization': 'Bearer $effectiveToken',
            },
          ),
        );

        if (response.statusCode == 200 && response.data != null) {
          final data = response.data['data'] ?? response.data;
          if (data is Map<String, dynamic>) {
            if (data['downloadUrl'] != null &&
                data['downloadUrl'].toString().isNotEmpty) {
              downloadUrl = data['downloadUrl'].toString();
            }
            if (data['fileName'] != null &&
                data['fileName'].toString().isNotEmpty) {
              fileName = data['fileName'].toString();
            }
          }
        }
      } catch (postErr) {
        debugPrint('[AiExport] Direct download fallback triggered: $postErr');
      }

      if (!downloadUrl.startsWith('http')) {
        final base = ApiConstants.baseUrl.replaceAll(RegExp(r'/+$'), '');
        final path =
            downloadUrl.startsWith('/') ? downloadUrl : '/$downloadUrl';
        downloadUrl = '$base$path';
      }

      // 2. Download binary file (%PDF binary or OpenXML .pptx)
      final tempDir = await getApplicationDocumentsDirectory();
      final filePath = '${tempDir.path}/$fileName';

      await dio.download(
        downloadUrl,
        filePath,
        onReceiveProgress: onProgress,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {
            if (effectiveToken != null)
              'Authorization': 'Bearer $effectiveToken',
          },
        ),
      );

      // 3. فتح الملف فوراً عبر التطبيق المناسب (Excel, Word, إلخ)
      final openResult = await OpenFilex.open(filePath);
      debugPrint(
        '[AiExport] Opened $filePath with result: ${openResult.message}',
      );
      return filePath;
    } catch (e) {
      debugPrint('[AiExport] Error exporting document: $e');
      rethrow;
    }
  }
}

/// دالة التصدير والتنزيل المباشرة المتوافقة مع مخطط المطور (Flutter Blueprint)
Future<void> exportAndDownloadAiMessage({
  required String messageId,
  required String format, // 'pdf', 'excel', 'word', 'powerpoint'
  required String token,
  String? customTitle,
  void Function(int received, int total)? onProgress,
}) async {
  final service = AiDocumentExportService();
  await service.exportAndDownloadAiMessage(
    messageId: messageId,
    format: format,
    token: token,
    customTitle: customTitle,
    onProgress: onProgress,
  );
}
