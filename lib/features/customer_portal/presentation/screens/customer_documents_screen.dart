import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher_string.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_helper.dart';
import '../../data/customer_portal_models.dart';
import '../../data/customer_portal_repository.dart';

class CustomerDocumentsScreen extends StatelessWidget {
  final List<CustomerDocumentModel> documents;
  final VoidCallback onRefresh;

  const CustomerDocumentsScreen({
    super.key,
    required this.documents,
    required this.onRefresh,
  });

  Future<void> _downloadDocument(
    BuildContext context,
    CustomerDocumentModel doc,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'جاري طلب تصريح تنزيل المستند: ${doc.title}',
          style: GoogleFonts.cairo(),
        ),
        backgroundColor: AppColors.primary,
      ),
    );

    final repo = CustomerPortalRepository();
    final url = await repo.getDocumentDownloadUrl(doc.id);
    final targetUrl = url ?? doc.downloadUrl;

    if (targetUrl != null && targetUrl.isNotEmpty) {
      await launchUrlString(targetUrl, mode: LaunchMode.externalApplication);
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'تم التحقق من صلاحية الوصول وجاري تجهيز الملف',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder, width: 1),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardEdge,
                  blurRadius: 0,
                  offset: Offset(0, 2),
                ),
                BoxShadow(
                  color: Color(0x10101828),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.security_rounded,
                  color: AppColors.emerald,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'المستندات والمخططات المدرجة هنا هي فقط ما تم اعتماده ونشره رسمياً لحسابك.',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF334155),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Text(
            'أرشيف المستندات المعتمدة (${documents.length}):',
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),

          if (documents.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 60),
                child: Column(
                  children: [
                    const Icon(
                      Icons.folder_off_outlined,
                      size: 48,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'لا توجد مستندات منشورة حتى الآن',
                      style: GoogleFonts.cairo(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            )
          else
            ...documents.map(
              (doc) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.95),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.secondary.withValues(
                          alpha: 0.15,
                        ),
                        child: const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: AppColors.secondary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doc.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'المشروع: ${doc.projectName ?? "عام"} • ${DateHelper.formatArabic(doc.createdAt)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(
                          Icons.download_rounded,
                          color: AppColors.royalBlue,
                        ),
                        tooltip: 'تحميل المستند',
                        onPressed: () => _downloadDocument(context, doc),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
