import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher_string.dart';
import '../storage/storage_service.dart';
import '../theme/app_colors.dart';
import '../../services/mti_api_service.dart';

/// دالة مساعدة مطابقة للتوثيق الفني لعرض مصغرات المرفقات مع المعاينة التفاعلية
Widget buildMediaAttachmentThumbnail(
  BuildContext context,
  String mediaId,
  String fileName, {
  String? userToken,
  MtiApiService? apiService,
}) {
  return MediaAttachmentThumbnail(
    mediaId: mediaId,
    fileName: fileName,
    userToken: userToken,
    apiService: apiService,
  );
}

class MediaAttachmentThumbnail extends StatefulWidget {
  final String mediaId;
  final String fileName;
  final String? userToken;
  final MtiApiService? apiService;

  const MediaAttachmentThumbnail({
    super.key,
    required this.mediaId,
    required this.fileName,
    this.userToken,
    this.apiService,
  });

  @override
  State<MediaAttachmentThumbnail> createState() =>
      _MediaAttachmentThumbnailState();
}

class _MediaAttachmentThumbnailState extends State<MediaAttachmentThumbnail> {
  String? _resolvedToken;

  @override
  void initState() {
    super.initState();
    _resolveToken();
  }

  Future<void> _resolveToken() async {
    if (widget.userToken != null && widget.userToken!.isNotEmpty) {
      setState(() => _resolvedToken = widget.userToken);
    } else {
      final token = await StorageService().getAccessToken();
      if (mounted) {
        setState(() => _resolvedToken = token);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lowerName = widget.fileName.toLowerCase();
    final isImage =
        lowerName.endsWith('.png') ||
        lowerName.endsWith('.jpg') ||
        lowerName.endsWith('.jpeg') ||
        lowerName.endsWith('.webp');

    final service = widget.apiService ?? MtiApiService();
    final previewUrl = service.getSafePreviewUrl(widget.mediaId);
    final headers =
        (_resolvedToken != null && _resolvedToken!.isNotEmpty)
            ? {'Authorization': 'Bearer $_resolvedToken'}
            : null;

    if (isImage) {
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (_) => Scaffold(
                    backgroundColor: Colors.black,
                    appBar: AppBar(
                      backgroundColor: Colors.black,
                      title: Text(
                        widget.fileName,
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                      actions: [
                        IconButton(
                          icon: const Icon(
                            Icons.open_in_browser_rounded,
                            color: Colors.white70,
                          ),
                          onPressed:
                              () => launchUrlString(
                                previewUrl,
                                mode: LaunchMode.externalApplication,
                              ),
                        ),
                      ],
                    ),
                    body: Center(
                      child: InteractiveViewer(
                        minScale: 0.5,
                        maxScale: 4.0,
                        child: Image.network(
                          previewUrl,
                          headers: headers,
                          fit: BoxFit.contain,
                          loadingBuilder: (ctx, child, progress) {
                            if (progress == null) return child;
                            return const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            );
                          },
                          errorBuilder:
                              (ctx, err, stack) => Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.broken_image_rounded,
                                    size: 54,
                                    color: AppColors.rose,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'تعذر تحميل الصورة من السحابة',
                                    style: GoogleFonts.cairo(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                        ),
                      ),
                    ),
                  ),
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(color: AppColors.cardBorder),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Image.network(
              previewUrl,
              width: 80,
              height: 80,
              fit: BoxFit.cover,
              headers: headers,
              loadingBuilder: (ctx, child, progress) {
                if (progress == null) return child;
                return const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                );
              },
              errorBuilder:
                  (ctx, err, stack) => const Center(
                    child: Icon(
                      Icons.broken_image,
                      size: 30,
                      color: AppColors.textMuted,
                    ),
                  ),
            ),
          ),
        ),
      );
    }

    // إذا كان ملف PDF أو ملفاً هندسياً:
    final isPdf = lowerName.endsWith('.pdf');
    final isDwg = lowerName.endsWith('.dwg') || lowerName.endsWith('.dxf');

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (isPdf
                    ? AppColors.rose
                    : (isDwg ? AppColors.primary : AppColors.secondary))
                .withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            isPdf
                ? Icons.picture_as_pdf_rounded
                : (isDwg
                    ? Icons.architecture_rounded
                    : Icons.insert_drive_file_rounded),
            color:
                isPdf
                    ? AppColors.rose
                    : (isDwg ? AppColors.primary : AppColors.secondary),
            size: 24,
          ),
        ),
        title: Text(
          widget.fileName,
          style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          isPdf ? 'مستند PDF معتمد' : (isDwg ? 'مخطط كاد هندسي' : 'مرفق تقني'),
          style: GoogleFonts.cairo(fontSize: 10, color: AppColors.textMuted),
        ),
        trailing: IconButton(
          icon: const Icon(
            Icons.open_in_new_rounded,
            size: 20,
            color: AppColors.primary,
          ),
          onPressed: () async {
            try {
              final launched = await launchUrlString(
                previewUrl,
                mode: LaunchMode.externalApplication,
              );
              if (!launched && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'تعذر فتح المستند تلقائياً',
                      style: GoogleFonts.cairo(),
                    ),
                    backgroundColor: AppColors.rose,
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'خطأ أثناء فتح الرابط: $e',
                      style: GoogleFonts.cairo(),
                    ),
                    backgroundColor: AppColors.rose,
                  ),
                );
              }
            }
          },
        ),
      ),
    );
  }
}
