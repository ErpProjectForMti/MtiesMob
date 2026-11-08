import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/media_service.dart';

class AiChatService {
  final Dio _dio;

  AiChatService([Dio? dio]) : _dio = dio ?? DioClient().dio;

  // 1. رفع مرفق والحصول على MediaFileId مع عداد التقدم
  Future<String?> uploadMediaFile({
    required File file,
    required String entityType,
    String? projectId,
    String? siteId,
    Function(int sent, int total)? onProgress,
  }) async {
    final fileName = file.path.split(RegExp(r'[/\\]')).last;
    try {
      final formData = FormData.fromMap({
        'File': await MultipartFile.fromFile(file.path, filename: fileName),
        'EntityType': entityType,
        if (projectId != null) 'ProjectId': projectId,
        if (siteId != null) 'SiteId': siteId,
      });

      final response = await _dio.post(
        ApiConstants.mediaUpload,
        data: formData,
        onSendProgress: onProgress,
      );

      if (response.statusCode == 200 && response.data != null) {
        return response.data['id']?.toString() ??
            response.data['data']?['id']?.toString();
      }
    } catch (_) {}

    // Fallback to Backblaze B2 Direct pipeline
    try {
      final fileBytes = await file.readAsBytes();
      return await MediaService().uploadFile(
        fileBytes: fileBytes,
        fileName: fileName,
        entityType: entityType,
        projectId: projectId,
        siteId: siteId,
      );
    } catch (_) {}

    return null;
  }

  // 2. إرسال الرسالة مع دعم الاقتباس (Quote & Reply) والمرفقات
  Future<Map<String, dynamic>?> sendMessage({
    required String conversationId,
    required String content,
    String? replyToMessageId,
    List<String>? mediaAttachmentIds,
  }) async {
    final response = await _dio.post(
      '${ApiConstants.aiConversations}/$conversationId/messages',
      data: {
        'content': content,
        if (replyToMessageId != null && replyToMessageId.isNotEmpty)
          'replyToMessageId': replyToMessageId,
        'useKnowledgeBase': true,
        'stream': false,
        if (mediaAttachmentIds != null && mediaAttachmentIds.isNotEmpty)
          'mediaAttachmentIds': mediaAttachmentIds,
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final dynamic data = response.data['data'] ?? response.data;
      if (data is Map<String, dynamic>) {
        return data;
      }
      return response.data as Map<String, dynamic>;
    }
    return null;
  }

  // 3. تعديل رسالة سابقة وإعادة إرسالها (Edit & Resend)
  Future<Map<String, dynamic>?> editMessage({
    required String conversationId,
    required String messageId,
    required String newContent,
    String preferredModelId = 'mti-engineering-v2',
    bool stream = false,
  }) async {
    final response = await _dio.put(
      ApiConstants.aiConversationMessageEdit(conversationId, messageId),
      data: {
        'newContent': newContent,
        'preferredModelId': preferredModelId,
        'stream': stream,
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final dynamic data = response.data['data'] ?? response.data;
      if (data is Map<String, dynamic>) {
        return data;
      }
      return response.data as Map<String, dynamic>;
    }
    return null;
  }

  // 4. تصدير وتنزيل الشيت أو التقرير (PDF, Excel, Word, PowerPoint) مع العنوان المخصص
  Future<void> exportAndOpenFile({
    required String messageId,
    required String format, // 'pdf', 'excel', 'word', 'powerpoint'
    String? customTitle,
    Function(int received, int total)? onProgress,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final ext =
        format == 'pdf'
            ? 'pdf'
            : (format == 'excel'
                ? 'xlsx'
                : (format == 'word' ? 'docx' : 'pptx'));

    final fileName =
        customTitle != null && customTitle.isNotEmpty
            ? '${customTitle.replaceAll(RegExp(r'[^\w\s\u0600-\u06FF-]'), '_')}_${DateTime.now().millisecondsSinceEpoch}.$ext'
            : 'MTI_Export_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final savePath = '${tempDir.path}/$fileName';

    String downloadUrl;
    try {
      final res = await _dio.post(
        ApiConstants.aiMessageExport(messageId),
        data: {
          'format': format,
          if (customTitle != null && customTitle.isNotEmpty)
            'customTitle': customTitle,
        },
      );
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data['data'] ?? res.data;
        downloadUrl =
            d['downloadUrl']?.toString() ??
            ApiConstants.aiMessageExportDownload(messageId, format);
      } else {
        downloadUrl = ApiConstants.aiMessageExportDownload(messageId, format);
      }
    } catch (_) {
      downloadUrl = ApiConstants.aiMessageExportDownload(messageId, format);
    }

    if (!downloadUrl.startsWith('http')) {
      final base = ApiConstants.baseUrl.replaceAll(RegExp(r'/+$'), '');
      final path = downloadUrl.startsWith('/') ? downloadUrl : '/$downloadUrl';
      downloadUrl = '$base$path';
    }

    await _dio.download(downloadUrl, savePath, onReceiveProgress: onProgress);
    await OpenFilex.open(savePath);
  }
}
