import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../constants/api_constants.dart';
import '../network/dio_client.dart';
import '../theme/app_colors.dart';

class MediaService {
  static final MediaService _instance = MediaService._internal();
  factory MediaService() => _instance;
  MediaService._internal();

  final ImagePicker _picker = ImagePicker();
  final DioClient _dioClient = DioClient();

  /// Guess MIME content type from filename extension
  String _guessContentType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      case 'gif':
        return 'image/gif';
      case 'pdf':
        return 'application/pdf';
      case 'dwg':
        return 'application/acad';
      case 'dxf':
        return 'application/dxf';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'mp4':
        return 'video/mp4';
      case 'm4a':
        return 'audio/m4a';
      case 'aac':
        return 'audio/aac';
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'opus':
        return 'audio/opus';
      case 'amr':
        return 'audio/amr';
      case 'weba':
        return 'audio/webm';
      default:
        return 'application/octet-stream';
    }
  }

  /// High-reliability file upload:
  /// Uses Direct Backblaze B2 S3 Presigned Upload Pipeline with automatic fallback.
  Future<String?> uploadFile({
    required List<int> fileBytes,
    required String fileName,
    String entityType = 'Attachment',
    String? projectId,
    String? siteId,
  }) async {
    final String contentType = _guessContentType(fileName);

    // 1. Primary Strategy: Backblaze B2 Pre-Signed URL Direct Upload Pipeline
    try {
      final authResponse = await _dioClient.dio.post(
        ApiConstants.mediaAuthorize,
        data: {
          'FileName': fileName,
          'ContentType': contentType,
          'FileSize': fileBytes.length,
          'TargetType': entityType,
          if (projectId != null) 'ProjectId': projectId,
          if (siteId != null) 'SiteId': siteId,
        },
      );

      if (authResponse.statusCode == 200 && authResponse.data != null) {
        final rawAuth = authResponse.data;
        final authData =
            (rawAuth is Map && rawAuth['data'] is Map)
                ? rawAuth['data'] as Map
                : (rawAuth is Map ? rawAuth : const {});
        final mediaFileId = authData['mediaFileId']?.toString();
        final uploadUrl = authData['uploadUrl']?.toString();

        if (mediaFileId != null && uploadUrl != null && uploadUrl.isNotEmpty) {
          // Direct PUT to S3 Backblaze B2 (clean Dio with safe timeouts)
          final s3Dio = Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              sendTimeout: const Duration(seconds: 60),
              receiveTimeout: const Duration(seconds: 20),
            ),
          );
          final s3Response = await s3Dio.put(
            uploadUrl,
            data: Stream.fromIterable([fileBytes]),
            options: Options(
              headers: {
                'Content-Type': contentType,
                'Content-Length': fileBytes.length,
              },
            ),
          );

          if (s3Response.statusCode == 200 || s3Response.statusCode == 204) {
            // Finalize registration with backend
            final finalizeResponse = await _dioClient.dio.post(
              ApiConstants.mediaFinalize,
              data: {'mediaFileId': mediaFileId},
            );

            if (finalizeResponse.statusCode == 200) {
              debugPrint(
                '[MediaService] File successfully uploaded to B2: $mediaFileId',
              );
              return mediaFileId;
            }
          }
        }
      }
    } catch (e) {
      debugPrint(
        '[MediaService] Direct B2 upload error: $e, trying multipart fallback...',
      );
    }

    // 2. Secondary Fallback: Multi-part direct upload to /api/Media/upload
    try {
      final multipart = MultipartFile.fromBytes(fileBytes, filename: fileName);
      final formData = FormData.fromMap({
        'File': multipart,
        'entityType': entityType,
        if (projectId != null) 'projectId': projectId,
        if (siteId != null) 'siteId': siteId,
      });

      final response = await _dioClient.dio.post(
        ApiConstants.mediaUpload,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          return (data['id'] ?? data['data']?['id'])?.toString();
        }
      }
    } catch (e) {
      debugPrint('[MediaService] Multipart upload fallback error: $e');
    }

    return null;
  }

  /// Pick an image from Camera or Gallery and upload to Backblaze B2 via Backend
  Future<String?> pickAndUploadImage({
    required ImageSource source,
    String entityType = 'ChatMessage',
    String? projectId,
    String? siteId,
  }) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (pickedFile == null) return null;

      final bytes = await pickedFile.readAsBytes();
      return await uploadFile(
        fileBytes: bytes,
        fileName: pickedFile.name,
        entityType: entityType,
        projectId: projectId,
        siteId: siteId,
      );
    } catch (e) {
      debugPrint('[MediaService] pickAndUploadImage error: $e');
      return null;
    }
  }

  /// Pick a document (PDF, CAD, BIM, DWG, DXF) and upload to Backblaze B2
  Future<String?> pickAndUploadDocument({
    String entityType = 'Document',
    String? projectId,
    String? siteId,
  }) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'dwg', 'dxf', 'rvt', 'jpg', 'png', 'heic'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return null;

      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) return null;

      return await uploadFile(
        fileBytes: bytes,
        fileName: file.name,
        entityType: entityType,
        projectId: projectId,
        siteId: siteId,
      );
    } catch (e) {
      debugPrint('[MediaService] pickAndUploadDocument error: $e');
      return null;
    }
  }

  /// Displays bottom sheet to choose between Camera, Gallery, or Document
  /// Upload an audio recording (Voice Note) to Backblaze B2
  Future<String?> uploadAudioFile({
    required String filePath,
    String entityType = 'ChatMessage',
    String? projectId,
    String? siteId,
  }) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      final fileName = filePath.split(Platform.pathSeparator).last;
      return await uploadFile(
        fileBytes: bytes,
        fileName: fileName,
        entityType: entityType,
        projectId: projectId,
        siteId: siteId,
      );
    } catch (e) {
      debugPrint('[MediaService] uploadAudioFile error: $e');
      return null;
    }
  }

  /// Download media file (image/audio/document) to local cache using authenticated DioClient
  Future<String?> downloadMediaToCache(String mediaIdOrUrl) async {
    try {
      var rawInput = mediaIdOrUrl.trim();
      if (rawInput.isEmpty) return null;

      // Unpack [VOICE_NOTE:xxx] tag if present
      if (rawInput.contains('[VOICE_NOTE:')) {
        final match = RegExp(r'\[VOICE_NOTE:([^\]]+)\]').firstMatch(rawInput);
        if (match != null) {
          rawInput = match.group(1)!.trim();
        }
      }

      // If it's already an existing local file
      if (File(rawInput).existsSync()) {
        return rawInput;
      }

      final tempDir = await getTemporaryDirectory();

      // Extract UUID or compute deterministic identifier
      final guidMatch = RegExp(
        r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}',
      ).firstMatch(rawInput);
      final cleanId =
          guidMatch != null
              ? guidMatch.group(0)!.toLowerCase()
              : rawInput.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');

      // Look for any existing cached file with this ID
      try {
        final candidateFiles = tempDir.listSync().whereType<File>().where(
          (f) => f.path.contains('cached_$cleanId'),
        );
        if (candidateFiles.isNotEmpty &&
            candidateFiles.first.lengthSync() > 0) {
          return candidateFiles.first.path;
        }
      } catch (_) {}

      final downloadUrl =
          rawInput.startsWith('http')
              ? rawInput
              : ApiConstants.mediaDownload(cleanId);

      final response = await _dioClient.dio.get<List<int>>(
        downloadUrl,
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: true,
          validateStatus: (s) => s != null && s < 400,
        ),
      );

      if (response.statusCode == 200 &&
          response.data != null &&
          response.data!.isNotEmpty) {
        final disposition =
            response.headers.value('content-disposition')?.toLowerCase() ?? '';
        final contentType =
            response.headers.value('content-type')?.toLowerCase() ?? '';
        final lowerInput = rawInput.toLowerCase();

        String ext = '.bin';
        if (disposition.contains('.jpg') ||
            disposition.contains('.jpeg') ||
            contentType.contains('image/jpeg') ||
            contentType.contains('image/jpg') ||
            lowerInput.endsWith('.jpg') ||
            lowerInput.endsWith('.jpeg')) {
          ext = '.jpg';
        } else if (disposition.contains('.png') ||
            contentType.contains('image/png') ||
            lowerInput.endsWith('.png')) {
          ext = '.png';
        } else if (disposition.contains('.webp') ||
            contentType.contains('image/webp') ||
            lowerInput.endsWith('.webp')) {
          ext = '.webp';
        } else if (disposition.contains('.m4a') ||
            contentType.contains('audio/m4a') ||
            contentType.contains('audio/mp4') ||
            contentType.contains('audio/x-m4a') ||
            lowerInput.endsWith('.m4a')) {
          ext = '.m4a';
        } else if (disposition.contains('.aac') ||
            contentType.contains('audio/aac') ||
            lowerInput.endsWith('.aac')) {
          ext = '.aac';
        } else if (disposition.contains('.mp3') ||
            contentType.contains('audio/mpeg') ||
            contentType.contains('audio/mp3') ||
            lowerInput.endsWith('.mp3')) {
          ext = '.mp3';
        } else if (disposition.contains('.pdf') ||
            contentType.contains('pdf') ||
            lowerInput.endsWith('.pdf')) {
          ext = '.pdf';
        } else if (disposition.contains('.dwg') ||
            contentType.contains('acad') ||
            contentType.contains('dwg') ||
            lowerInput.endsWith('.dwg')) {
          ext = '.dwg';
        } else if (contentType.startsWith('image/')) {
          ext = '.jpg';
        } else if (contentType.startsWith('audio/')) {
          ext = '.m4a';
        }

        final targetFile = File('${tempDir.path}/cached_$cleanId$ext');
        await targetFile.writeAsBytes(response.data!);
        return targetFile.path;
      }
    } catch (e) {
      debugPrint('[MediaService] downloadMediaToCache error: $e');
    }
    return null;
  }

  Future<String?> showMediaPickerSheet(
    BuildContext context, {
    String entityType = 'ChatMessage',
    String? projectId,
    String? siteId,
    bool allowDocuments = false,
  }) async {
    return showModalBottomSheet<String?>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'اختيار مصدر المرفق الميداني',
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildOption(
                      ctx,
                      icon: Icons.camera_alt_rounded,
                      label: 'الكاميرا الميدانية',
                      color: AppColors.primary,
                      onTap: () async {
                        final nav = Navigator.of(ctx);
                        final id = await pickAndUploadImage(
                          source: ImageSource.camera,
                          entityType: entityType,
                          projectId: projectId,
                          siteId: siteId,
                        );
                        if (nav.mounted) nav.pop(id);
                      },
                    ),
                    _buildOption(
                      ctx,
                      icon: Icons.photo_library_rounded,
                      label: 'معرض الصور',
                      color: AppColors.secondary,
                      onTap: () async {
                        final nav = Navigator.of(ctx);
                        final id = await pickAndUploadImage(
                          source: ImageSource.gallery,
                          entityType: entityType,
                          projectId: projectId,
                          siteId: siteId,
                        );
                        if (nav.mounted) nav.pop(id);
                      },
                    ),
                    if (allowDocuments)
                      _buildOption(
                        ctx,
                        icon: Icons.insert_drive_file_rounded,
                        label: 'مستند / مخطط',
                        color: AppColors.emerald,
                        onTap: () async {
                          final nav = Navigator.of(ctx);
                          final id = await pickAndUploadDocument(
                            entityType: entityType,
                            projectId: projectId,
                            siteId: siteId,
                          );
                          if (nav.mounted) nav.pop(id);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
