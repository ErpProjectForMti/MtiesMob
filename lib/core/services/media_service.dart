import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../constants/api_constants.dart';
import '../network/dio_client.dart';
import '../theme/app_colors.dart';

class MediaService {
  static final MediaService _instance = MediaService._internal();
  factory MediaService() => _instance;
  MediaService._internal();

  final ImagePicker _picker = ImagePicker();
  final DioClient _dioClient = DioClient();

  /// Direct upload of file bytes to Backblaze B2 via Backend
  Future<String?> uploadFile({
    required List<int> fileBytes,
    required String fileName,
    String entityType = 'Attachment',
    String? projectId,
    String? siteId,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          fileBytes,
          filename: fileName,
        ),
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
    } catch (_) {}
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
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: pickedFile.name,
        ),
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
    } catch (_) {}
    return null;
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

      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: file.name,
        ),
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
    } catch (_) {}
    return null;
  }

  /// Displays bottom sheet to choose between Camera, Gallery, or Document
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
                        Navigator.pop(ctx);
                        final id = await pickAndUploadImage(
                          source: ImageSource.camera,
                          entityType: entityType,
                          projectId: projectId,
                          siteId: siteId,
                        );
                        if (context.mounted && id != null) {
                          // return id
                        }
                      },
                    ),
                    _buildOption(
                      ctx,
                      icon: Icons.photo_library_rounded,
                      label: 'معرض الصور',
                      color: AppColors.secondary,
                      onTap: () async {
                        Navigator.pop(ctx);
                        await pickAndUploadImage(
                          source: ImageSource.gallery,
                          entityType: entityType,
                          projectId: projectId,
                          siteId: siteId,
                        );
                      },
                    ),
                    if (allowDocuments)
                      _buildOption(
                        ctx,
                        icon: Icons.insert_drive_file_rounded,
                        label: 'مستند / مخطط',
                        color: AppColors.emerald,
                        onTap: () async {
                          Navigator.pop(ctx);
                          await pickAndUploadDocument(
                            entityType: entityType,
                            projectId: projectId,
                            siteId: siteId,
                          );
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
