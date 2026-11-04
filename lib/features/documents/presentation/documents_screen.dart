import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/theme/app_theme.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher_string.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../services/mti_api_service.dart';
import '../../projects/data/project_model.dart';
import '../../projects/data/projects_repository.dart';
import '../data/document_model.dart';
import '../data/documents_repository.dart';
import '../logic/documents_cubit.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    context.read<DocumentsCubit>().loadDocuments();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.white.withValues(alpha: 0.72),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'المستندات والمخططات الهندسية',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: const Color(0xFF0F172A),
            ),
          ),
          actions: const [
            HelpAppBarAction(topicId: 'documents_overview'),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'documents_upload_fab',
          backgroundColor: AppColors.royalBlue,
          foregroundColor: Colors.white,
        onPressed: () => _showUploadDocumentDialog(),
        icon: const Icon(Icons.cloud_upload_rounded, size: 20),
        label: Text(
          'رفع مستند نهائي',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ),
      body: CorporateGlassBackground(
        child: Column(
          children: [
            // Search Bar
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.75),
                border: const Border(
                  bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                ),
              ),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
                ),
              child: TextField(
                controller: _searchController,
                style: GoogleFonts.cairo(fontSize: 13),
                onChanged:
                    (val) =>
                        setState(() => _searchQuery = val.trim().toLowerCase()),
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  hintText: 'البحث باسم المخطط أو المستند...',
                  hintStyle: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  suffixIcon:
                      _searchQuery.isNotEmpty
                          ? IconButton(
                            icon: const Icon(
                              Icons.clear_rounded,
                              size: 16,
                              color: AppColors.textMuted,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                          : null,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),

          // Content
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => context.read<DocumentsCubit>().loadDocuments(),
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              child: BlocBuilder<DocumentsCubit, DocumentsState>(
                builder: (context, state) {
                  if (state is DocumentsLoading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  if (state is DocumentsError) {
                    return LayoutBuilder(
                      builder:
                          (context, constraints) => SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.folder_off_outlined,
                                        size: 48,
                                        color: AppColors.rose,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        state.message,
                                        style: GoogleFonts.cairo(),
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton(
                                        onPressed:
                                            () =>
                                                context
                                                    .read<DocumentsCubit>()
                                                    .loadDocuments(),
                                        child: Text(
                                          'إعادة المحاولة',
                                          style: GoogleFonts.cairo(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                    );
                  }

                  if (state is DocumentsLoaded) {
                    final allDocs = state.documents;
                    final filteredDocs =
                        allDocs.where((d) {
                          if (_searchQuery.isEmpty) return true;
                          return d.title.toLowerCase().contains(_searchQuery) ||
                              (d.documentType ?? '').toLowerCase().contains(
                                _searchQuery,
                              ) ||
                              (d.documentNumber ?? '').toLowerCase().contains(
                                _searchQuery,
                              );
                        }).toList();

                    if (filteredDocs.isEmpty) {
                      return LayoutBuilder(
                        builder:
                            (context, constraints) => SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(32),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: AppColors.card,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.cardBorder,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.draw_rounded,
                                            size: 44,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'أرشيف المخططات والمستندات',
                                          style: GoogleFonts.cairo(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'تخضع كافة المخططات الهندسية لحماية سحابية مشفرة على Backblaze B2.',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            foregroundColor: Colors.black87,
                                          ),
                                          onPressed:
                                              () => _showUploadDocumentDialog(),
                                          icon: const Icon(Icons.add, size: 18),
                                          label: Text(
                                            'رفع مستند نهائي جديد',
                                            style: GoogleFonts.cairo(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                      );
                    }

                    return ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                      itemCount: filteredDocs.length,
                      itemBuilder: (context, index) {
                        final doc = filteredDocs[index];
                        return _buildDocumentCard(doc);
                      },
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
          ],
        ),
      ),
    ),
  );
  }

  Widget _buildDocumentCard(DocumentModel doc) {
    final canEdit = doc.isWithin24Hours && !doc.isLocked;

    // Determine extension icon
    IconData fileIcon = Icons.insert_drive_file_rounded;
    Color fileColor = AppColors.secondary;
    final title = doc.title.toLowerCase();
    if (title.contains('.dwg') || title.contains('.dxf')) {
      fileIcon = Icons.architecture_rounded;
      fileColor = AppColors.primary;
    } else if (title.contains('.pdf')) {
      fileIcon = Icons.picture_as_pdf_rounded;
      fileColor = AppColors.rose;
    } else if (title.contains('.xlsx') || title.contains('.xls')) {
      fileIcon = Icons.table_chart_rounded;
      fileColor = AppColors.emerald;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white.withValues(alpha: 0.80),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.9), width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: fileColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(fileIcon, color: fileColor, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc.title,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        doc.documentType ?? 'مخطط هندسي معتمد',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    doc.version ?? 'v1.0',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.cardBorder),
            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color:
                        canEdit
                            ? AppColors.emerald.withValues(alpha: 0.12)
                            : Colors.grey.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color:
                          canEdit
                              ? AppColors.emerald.withValues(alpha: 0.3)
                              : Colors.grey.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        canEdit ? Icons.lock_open_rounded : Icons.lock_rounded,
                        size: 11,
                        color: canEdit ? AppColors.emerald : Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        canEdit
                            ? 'متاح للتعديل (نافذة 24 ساعة)'
                            : 'مقفل ومعتمد',
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: canEdit ? AppColors.emerald : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'نشر لبوابة العميل',
                      icon: const Icon(
                        Icons.share_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      onPressed: () => _showPublishToCustomerDialog(doc),
                    ),
                    IconButton(
                      tooltip: 'إلغاء النشر من العميل',
                      icon: const Icon(
                        Icons.unpublished_outlined,
                        size: 18,
                        color: AppColors.rose,
                      ),
                      onPressed: () => _showUnpublishDialog(doc),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final targetUrl =
                            (doc.fileUrl != null && doc.fileUrl!.isNotEmpty)
                                ? doc.fileUrl!
                                : MtiApiService().getSafePreviewUrl(doc.id);
                        try {
                          await launchUrlString(
                            targetUrl,
                            mode: LaunchMode.externalApplication,
                          );
                        } catch (_) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'جاري فتح ومعاينة المستند الهندسي: ${doc.title}',
                                  style: GoogleFonts.cairo(),
                                ),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.visibility_outlined, size: 14),
                      label: Text(
                        'معاينة',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showPublishToCustomerDialog(DocumentModel doc) {
    final customerIdController = TextEditingController();
    final notesController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder:
          (dialogCtx) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  backgroundColor: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.cardBorder),
                  ),
                  title: Row(
                    children: [
                      const Icon(
                        Icons.share_outlined,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'نشر المستند لبوابة العميل',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'المستند: ${doc.title}',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (doc.projectName != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'المشروع: ${doc.projectName}',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Text(
                          'معرّف العميل (Customer ID / GUID):',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: customerIdController,
                          style: GoogleFonts.cairo(fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'أدخل GUID الخاص بالعميل...',
                            hintStyle: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                            filled: true,
                            fillColor: AppColors.card,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'ملاحظات النشر للعميل (اختياري):',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: notesController,
                          maxLines: 2,
                          style: GoogleFonts.cairo(fontSize: 13),
                          decoration: InputDecoration(
                            hintText:
                                'ملاحظات أو توجيهات للعميل حول هذا المستند...',
                            hintStyle: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                            filled: true,
                            fillColor: AppColors.card,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogCtx),
                      child: Text('إلغاء', style: GoogleFonts.cairo()),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black87,
                      ),
                      onPressed:
                          isSubmitting
                              ? null
                              : () async {
                                final customerId =
                                    customerIdController.text.trim();
                                if (customerId.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'يرجى إدخال معرّف العميل.',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                  return;
                                }

                                setDialogState(() => isSubmitting = true);
                                final messenger = ScaffoldMessenger.of(context);
                                final nav = Navigator.of(dialogCtx);

                                final ok = await DocumentsRepository()
                                    .publishToCustomer(
                                      customerId: customerId,
                                      projectId: doc.projectId ?? '',
                                      documentId: doc.id,
                                      notes:
                                          notesController.text.trim().isEmpty
                                              ? null
                                              : notesController.text.trim(),
                                    );

                                setDialogState(() => isSubmitting = false);
                                nav.pop();

                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'تم نشر المستند بنجاح لبوابة العميل!'
                                          : 'فشل في نشر المستند للعميل. تأكد من صحة معرف العميل والصلاحيات.',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor:
                                        ok ? AppColors.emerald : AppColors.rose,
                                  ),
                                );
                              },
                      child:
                          isSubmitting
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.black87,
                                ),
                              )
                              : Text(
                                'نشر للعميل',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                    ),
                  ],
                ),
          ),
    );
  }

  void _showUnpublishDialog(DocumentModel doc) {
    final customerIdController = TextEditingController();
    final reasonController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder:
          (dialogCtx) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  backgroundColor: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.cardBorder),
                  ),
                  title: Row(
                    children: [
                      const Icon(
                        Icons.unpublished_outlined,
                        color: AppColors.rose,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'إلغاء نشر المستند',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'سيتم حجب هذا المستند فوراً عن بوابة العميل المحدد.',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'معرّف العميل (Customer ID):',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: customerIdController,
                          style: GoogleFonts.cairo(fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'أدخل GUID الخاص بالعميل...',
                            hintStyle: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                            filled: true,
                            fillColor: AppColors.card,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'سبب إلغاء النشر:',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: reasonController,
                          maxLines: 2,
                          style: GoogleFonts.cairo(fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'سبب الحجب أو إلغاء الإتاحة...',
                            hintStyle: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                            filled: true,
                            fillColor: AppColors.card,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogCtx),
                      child: Text('إلغاء', style: GoogleFonts.cairo()),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.rose,
                        foregroundColor: Colors.white,
                      ),
                      onPressed:
                          isSubmitting
                              ? null
                              : () async {
                                final customerId =
                                    customerIdController.text.trim();
                                if (customerId.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'يرجى إدخال معرّف العميل.',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                  return;
                                }

                                setDialogState(() => isSubmitting = true);
                                final messenger = ScaffoldMessenger.of(context);
                                final nav = Navigator.of(dialogCtx);

                                final ok = await DocumentsRepository()
                                    .unpublishFromCustomer(
                                      customerId: customerId,
                                      documentId: doc.id,
                                      reason:
                                          reasonController.text.trim().isEmpty
                                              ? null
                                              : reasonController.text.trim(),
                                    );

                                setDialogState(() => isSubmitting = false);
                                nav.pop();

                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'تم إلغاء نشر المستند عن العميل بنجاح!'
                                          : 'فشل إلغاء النشر. تأكد من صحة المعطيات.',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor:
                                        ok ? AppColors.emerald : AppColors.rose,
                                  ),
                                );
                              },
                      child:
                          isSubmitting
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : Text(
                                'إلغاء النشر',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                    ),
                  ],
                ),
          ),
    );
  }

  void _showUploadDocumentDialog() async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    File? selectedFile;
    String? selectedProjectId;
    String selectedDocTypeId = '3fa85f64-5717-4562-b3fc-2c963f66afa6';
    List<ProjectModel> projects = [];

    try {
      projects = await ProjectsRepository().getProjects();
      if (projects.isNotEmpty) {
        selectedProjectId = projects.first.id;
      }
    } catch (_) {}

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) {
        bool isUploading = false;

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 18,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'رفع مستند نهائي للمشروع (Final Document)',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Project Selection
                    if (projects.isNotEmpty) ...[
                      Text(
                        'المشروع:',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: selectedProjectId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.card,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items:
                            projects.map((p) {
                              return DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                  p.name,
                                  style: GoogleFonts.cairo(fontSize: 12),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                        onChanged:
                            (val) =>
                                setModalState(() => selectedProjectId = val),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Document Title
                    TextField(
                      controller: titleController,
                      style: GoogleFonts.cairo(fontSize: 13),
                      decoration: InputDecoration(
                        labelText: 'عنوان المستند أو المخطط',
                        labelStyle: GoogleFonts.cairo(fontSize: 12),
                        filled: true,
                        fillColor: AppColors.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Description
                    TextField(
                      controller: descController,
                      maxLines: 2,
                      style: GoogleFonts.cairo(fontSize: 13),
                      decoration: InputDecoration(
                        labelText: 'وصف المستند وملاحظات الاعتماد',
                        labelStyle: GoogleFonts.cairo(fontSize: 12),
                        filled: true,
                        fillColor: AppColors.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // File Picker Button
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () async {
                        final result = await FilePicker.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: [
                            'pdf',
                            'dwg',
                            'dxf',
                            'xlsx',
                            'docx',
                            'jpg',
                            'png',
                          ],
                        );
                        if (result != null &&
                            result.files.single.path != null) {
                          setModalState(() {
                            selectedFile = File(result.files.single.path!);
                            if (titleController.text.isEmpty) {
                              titleController.text = result.files.single.name;
                            }
                          });
                        }
                      },
                      icon: Icon(
                        selectedFile != null
                            ? Icons.check_circle
                            : Icons.attach_file_rounded,
                        color:
                            selectedFile != null
                                ? AppColors.emerald
                                : AppColors.primary,
                      ),
                      label: Text(
                        selectedFile != null
                            ? 'تم اختيار: ${selectedFile!.path.split(Platform.pathSeparator).last}'
                            : 'اختيار ملف المستند (PDF, DWG, DXF, XLSX)',
                        style: GoogleFonts.cairo(fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Submit Button
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black87,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed:
                          isUploading
                              ? null
                              : () async {
                                final title = titleController.text.trim();
                                if (title.isEmpty) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'يرجى إدخال عنوان المستند',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                  return;
                                }
                                if (selectedFile == null) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'يرجى اختيار ملف المستند',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                  return;
                                }

                                setModalState(() => isUploading = true);

                                final cubit = context.read<DocumentsCubit>();
                                final messenger = ScaffoldMessenger.of(context);
                                final success = await cubit.uploadDocument(
                                  projectId:
                                      selectedProjectId ??
                                      '26792316-a284-4dc4-77b8-08df350547f8',
                                  title: title,
                                  description: descController.text.trim(),
                                  documentTypeId: selectedDocTypeId,
                                  documentFile: selectedFile!,
                                );

                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                }

                                if (mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        success
                                            ? 'تم رفع المستند الهندسي وإصدار نسخته الأولى بنجاح 📄'
                                            : 'فشل رفع المستند، يرجى المحاولة لاحقاً',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor:
                                          success
                                              ? AppColors.emerald
                                              : AppColors.rose,
                                    ),
                                  );
                                }
                              },
                      child:
                          isUploading
                              ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.black87,
                                ),
                              )
                              : Text(
                                'رفع المستند وتثبيت الإصدار',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
