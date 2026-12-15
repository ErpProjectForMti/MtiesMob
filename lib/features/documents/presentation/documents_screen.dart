import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../../core/theme/app_theme.dart';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../auth/logic/auth_cubit.dart';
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
      data: AppTheme.currentTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: IconThemeData(color: AppColors.textPrimary),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: 60,
          leadingWidth: 54,
          titleSpacing: 4,
          leading: const MtiBackButton(),
          title: const MtiAppBarTitle('المستندات والمخططات'),
          actions: [
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'تحديث المستندات',
                onPressed: () => context.read<DocumentsCubit>().loadDocuments(),
              ),
            ),
            const SizedBox(width: 6),
            const HelpAppBarAction(topicId: 'documents_overview'),
            const SizedBox(width: 10),
          ],
        ),
        floatingActionButton: Container(
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66D6283A),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: FloatingActionButton.extended(
            heroTag: 'documents_upload_fab',
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            onPressed: () => _showUploadDocumentDialog(),
            icon: const Icon(Icons.cloud_upload_rounded, size: 20),
            label: Text(
              'رفع مستند نهائي',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
      body: CorporateGlassBackground(
        child: Column(
          children: [
            // Search Bar
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  bottom: BorderSide(color: AppColors.cardBorder, width: 1),
                ),
              ),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder, width: 1),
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
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  suffixIcon:
                      _searchQuery.isNotEmpty
                          ? IconButton(
                            icon: Icon(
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
                    return MtiErrorState(
                      message: state.message,
                      onRetry:
                          () => context.read<DocumentsCubit>().loadDocuments(),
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
                                          child: Icon(
                                            Icons.draw_rounded,
                                            size: 44,
                                            color: AppColors.primaryText,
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
                                            foregroundColor: AppColors.textPrimary,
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
        side: BorderSide(color: AppColors.cardBorder, width: 1.2),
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
                      color: AppColors.primaryText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(height: 1, color: AppColors.cardBorder),
            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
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
                        Flexible(
                          child: Text(
                            canEdit
                                ? 'متاح للتعديل (24 ساعة)'
                                : 'مقفل ومعتمد',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: canEdit ? AppColors.emerald : Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: 'نشر لبوابة العميل',
                      icon: Icon(
                        Icons.share_outlined,
                        size: 18,
                        color: AppColors.primaryText,
                      ),
                      onPressed: () => _showPublishToCustomerDialog(doc),
                    ),
                    IconButton(
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: 'إلغاء النشر من العميل',
                      icon: Icon(
                        Icons.unpublished_outlined,
                        size: 18,
                        color: AppColors.rose,
                      ),
                      onPressed: () => _showUnpublishDialog(doc),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => _previewDocument(doc),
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
            // Lifecycle Action Strip (Review / Request Correction / Upload New Version)
            Builder(
              builder: (_) {
                final user = context.read<AuthCubit>().currentUser;
                final canReview =
                    user != null &&
                    (user.isAdmin ||
                        user.isGeneralManager ||
                        user.isProjectManager ||
                        user.isTechnicalOffice ||
                        user.hasPermission('Documents.Approve'));
                final st = (doc.status ?? '').toLowerCase();
                final isSubmitted = st == 'submitted' || st == 'underreview';
                final isApprovedOrRejected =
                    st == 'approved' || st == 'rejected';
                final canUploadNewVersion =
                    st == 'correctionrequested' || st == 'draft';

                if (!((canReview && (isSubmitted || isApprovedOrRejected)) ||
                    canUploadNewVersion)) {
                  return const SizedBox.shrink();
                }

                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (canReview && isSubmitted) ...[
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.emerald,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: const Size(0, 34),
                          ),
                          onPressed:
                              () => _reviewDocumentAction(doc, 'Approved'),
                          icon: const Icon(Icons.check_rounded, size: 15),
                          label: Text(
                            'اعتماد',
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.amber,
                            side: BorderSide(color: AppColors.amber),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: const Size(0, 34),
                          ),
                          onPressed:
                              () => _reviewDocumentAction(
                                doc,
                                'CorrectionRequested',
                              ),
                          icon: const Icon(Icons.edit_note_rounded, size: 15),
                          label: Text(
                            'طلب تعديل',
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.accent,
                            side: BorderSide(color: AppColors.accent),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: const Size(0, 34),
                          ),
                          onPressed:
                              () => _reviewDocumentAction(doc, 'Rejected'),
                          icon: const Icon(Icons.close_rounded, size: 15),
                          label: Text(
                            'رفض',
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      if (canReview && isApprovedOrRejected)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.amber,
                            side: BorderSide(color: AppColors.amber),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: const Size(0, 34),
                          ),
                          onPressed:
                              () => _reviewDocumentAction(
                                doc,
                                'CorrectionRequested',
                              ),
                          icon: const Icon(Icons.edit_note_rounded, size: 15),
                          label: Text(
                            'طلب تعديل',
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      if (canUploadNewVersion)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: const Size(0, 34),
                          ),
                          onPressed: () => _uploadNewDocumentVersion(doc),
                          icon: const Icon(Icons.upload_file_rounded, size: 15),
                          label: Text(
                            'رفع نسخة معدّلة',
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _reviewDocumentAction(DocumentModel doc, String status) async {
    final needsReason = status == 'CorrectionRequested' || status == 'Rejected';
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmedReason = await showDialog<String>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              status == 'Approved'
                  ? 'اعتماد المستند'
                  : status == 'CorrectionRequested'
                  ? 'طلب تعديل على المستند'
                  : 'رفض المستند',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
            ),
            content: Form(
              key: formKey,
              child: TextFormField(
                controller: reasonCtrl,
                maxLines: 3,
                validator:
                    needsReason
                        ? (v) =>
                            (v == null || v.trim().isEmpty)
                                ? 'يرجى كتابة سبب طلب التعديل أو الرفض'
                                : null
                        : null,
                decoration: InputDecoration(
                  labelText:
                      needsReason
                          ? 'السبب والملاحظات المطلوبة *'
                          : 'ملاحظات الاعتماد (اختياري)',
                  labelStyle: GoogleFonts.cairo(fontSize: 12),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      status == 'Approved'
                          ? AppColors.emerald
                          : status == 'CorrectionRequested'
                          ? AppColors.amber
                          : AppColors.accent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  Navigator.pop(ctx, reasonCtrl.text.trim());
                },
                child: Text(
                  'تأكيد',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
    );
    reasonCtrl.dispose();
    if (confirmedReason == null || !mounted) return;

    try {
      await DioClient().dio.post(
        '${ApiConstants.documents}/${doc.id}/review',
        data: {
          'status': status,
          'reason': confirmedReason.isEmpty ? null : confirmedReason,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'Approved'
                ? 'تم اعتماد المستند بنجاح'
                : status == 'CorrectionRequested'
                ? 'تم إرسال طلب التعديل لصاحب المستند'
                : 'تم رفض المستند',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
          ),
          backgroundColor:
              status == 'Rejected' ? AppColors.accent : AppColors.emerald,
        ),
      );
      context.read<DocumentsCubit>().loadDocuments();
    } on DioException catch (e) {
      String msg = 'تعذر تنفيذ المراجعة على المستند.';
      if (e.response?.data is Map && e.response?.data['message'] != null) {
        msg = e.response!.data['message'].toString();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg, style: GoogleFonts.cairo()),
          backgroundColor: AppColors.accent,
        ),
      );
    }
  }

  Future<void> _uploadNewDocumentVersion(DocumentModel doc) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'dwg', 'dxf', 'xlsx', 'docx', 'jpg', 'png'],
    );
    if (picked == null || picked.files.single.path == null || !mounted) return;

    final file = File(picked.files.single.path!);
    final fileName = file.path.split(Platform.pathSeparator).last;
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
        'notes': 'رفع نسخة معدّلة استجابةً لملاحظات المراجعة',
      });
      await DioClient().dio.post(
        '${ApiConstants.documents}/${doc.id}/versions',
        data: formData,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم رفع النسخة الجديدة بنجاح وإعادة إرسال المستند للاعتماد',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
      context.read<DocumentsCubit>().loadDocuments();
    } on DioException catch (e) {
      String msg = 'تعذر رفع النسخة الجديدة.';
      if (e.response?.statusCode == 403) {
        msg = 'رفع نسخة جديدة متاح لصاحب المستند أو المدير فقط.';
      } else if (e.response?.data is Map &&
          e.response?.data['message'] != null) {
        msg = e.response!.data['message'].toString();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg, style: GoogleFonts.cairo()),
          backgroundColor: AppColors.accent,
        ),
      );
    }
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
                    side: BorderSide(color: AppColors.cardBorder),
                  ),
                  title: Row(
                    children: [
                      Icon(
                        Icons.share_outlined,
                        color: AppColors.primaryText,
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
                              borderSide: BorderSide(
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
                              borderSide: BorderSide(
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
                        foregroundColor: AppColors.textPrimary,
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
                              ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.textPrimary,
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
                    side: BorderSide(color: AppColors.cardBorder),
                  ),
                  title: Row(
                    children: [
                      Icon(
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
                              borderSide: BorderSide(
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
                              borderSide: BorderSide(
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
    String? selectedDocTypeId;
    String selectedCategory = 'SiteDocuments';
    final customCategoryController = TextEditingController();
    List<ProjectModel> projects = [];
    List<Map<String, dynamic>> docTypes = [];

    try {
      projects = await ProjectsRepository().getProjects();
      if (projects.isNotEmpty) {
        selectedProjectId = projects.first.id;
      }
    } catch (_) {}

    try {
      final typesRes = await DioClient().dio.get('${ApiConstants.documents}/types');
      final raw = typesRes.data;
      final list =
          raw is List
              ? raw
              : (raw is Map && raw['data'] is List ? raw['data'] as List : []);
      docTypes =
          list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
      if (docTypes.isNotEmpty) {
        selectedDocTypeId = docTypes.first['id']?.toString();
      }
    } catch (_) {}

    const categoryOptions = [
      {'value': 'SiteDocuments', 'label': 'مستندات الموقع'},
      {'value': 'TechnicalOffice', 'label': 'المكتب الفني'},
      {'value': 'Drawings', 'label': 'مخططات هندسية'},
      {'value': 'DailyReports', 'label': 'تقارير يومية'},
      {'value': 'DataSheets', 'label': 'مواصفات فنية'},
      {'value': 'Accounting', 'label': 'محاسبة ومالية'},
      {'value': 'Contracts', 'label': 'عقود'},
      {'value': 'Maintenance', 'label': 'صيانة وتشغيل'},
      {'value': 'Software', 'label': 'برمجيات ونظم'},
      {'value': 'Installation', 'label': 'تركيبات'},
      {'value': 'Procurement', 'label': 'مشتريات'},
      {'value': 'Other', 'label': 'أخرى'},
    ];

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
                    if (docTypes.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        initialValue: selectedDocTypeId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'نوع المستند *',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items:
                            docTypes
                                .map(
                                  (t) => DropdownMenuItem<String>(
                                    value: t['id']?.toString(),
                                    child: Text(
                                      t['name']?.toString() ??
                                          t['nameAr']?.toString() ??
                                          t['title']?.toString() ??
                                          'مستند',
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.cairo(fontSize: 13),
                                    ),
                                  ),
                                )
                                .toList(),
                        onChanged:
                            (v) => setModalState(() => selectedDocTypeId = v),
                      ),
                      const SizedBox(height: 12),
                    ],
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'التصنيف',
                        labelStyle: GoogleFonts.cairo(fontSize: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      items:
                          categoryOptions
                              .map(
                                (c) => DropdownMenuItem<String>(
                                  value: c['value'],
                                  child: Text(
                                    c['label']!,
                                    style: GoogleFonts.cairo(fontSize: 13),
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged:
                          (v) => setModalState(
                            () => selectedCategory = v ?? 'SiteDocuments',
                          ),
                    ),
                    if (selectedCategory == 'Other') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: customCategoryController,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'حدد تصنيف المستند (أخرى) *',
                          hintText: 'اكتب التصنيف المطلوب...',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          filled: true,
                          fillColor: AppColors.card,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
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
                                if (selectedProjectId == null ||
                                    selectedProjectId!.isEmpty) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'يرجى اختيار المشروع أولاً',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                  return;
                                }
                                if (selectedDocTypeId == null ||
                                    selectedDocTypeId!.isEmpty) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'لا توجد أنواع مستندات متاحة على الخادم',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                  return;
                                }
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

                                if (selectedCategory == 'Other' &&
                                    customCategoryController.text
                                        .trim()
                                        .isEmpty) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'يرجى كتابة التصنيف المخصص (أخرى)',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                  return;
                                }

                                setModalState(() => isUploading = true);

                                final customCat =
                                    customCategoryController.text.trim();
                                final rawDesc = descController.text.trim();
                                final finalDesc =
                                    (selectedCategory == 'Other' &&
                                            customCat.isNotEmpty)
                                        ? '[تصنيف: $customCat]${rawDesc.isNotEmpty ? ' — $rawDesc' : ''}'
                                        : rawDesc;

                                final cubit = context.read<DocumentsCubit>();
                                final messenger = ScaffoldMessenger.of(context);
                                final success = await cubit.uploadDocument(
                                  projectId: selectedProjectId!,
                                  title: title,
                                  description: finalDesc,
                                  documentTypeId: selectedDocTypeId!,
                                  documentFile: selectedFile!,
                                  category: selectedCategory,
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
                                            : (cubit.lastUploadError ??
                                                'فشل رفع المستند، يرجى المحاولة لاحقاً'),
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
                              ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.textPrimary,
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

  Future<void> _previewDocument(DocumentModel doc) async {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'جاري تحميل ومعاينة المستند: ${doc.title}...',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.royalBlue,
          duration: const Duration(seconds: 2),
        ),
      );
    }

    try {
      String? downloadUrl = doc.fileUrl;
      String? serverFileName;

      // Always resolve fresh presigned download URL via GET /api/documents/{id}/download
      if (downloadUrl == null ||
          downloadUrl.isEmpty ||
          downloadUrl.contains('/api/media/')) {
        final res = await DioClient().dio.get(
          '${ApiConstants.documents}/${doc.id}/download',
        );
        final body = res.data;
        if (body is Map) {
          final inner = body['data'] ?? body;
          if (inner is String && inner.isNotEmpty) {
            downloadUrl = inner;
          } else if (inner is Map) {
            downloadUrl =
                inner['downloadUrl']?.toString() ??
                inner['url']?.toString() ??
                inner['fileUrl']?.toString();
            serverFileName = inner['fileName']?.toString();
          }
        } else if (body is String && body.startsWith('http')) {
          downloadUrl = body;
        }
      }

      if (downloadUrl == null || downloadUrl.isEmpty) {
        throw Exception('لا يوجد ملف مرفق متاح للتحميل لهذا المستند');
      }

      final resolvedUrl =
          downloadUrl.startsWith('http')
              ? downloadUrl
              : '${ApiConstants.baseUrl}${downloadUrl.startsWith('/') ? '' : '/'}$downloadUrl';

      final dir = await getTemporaryDirectory();
      final rawName = serverFileName ?? '${doc.title}.pdf';
      final safeName = rawName.replaceAll(
        RegExp(r'[^\w\.\-\u0600-\u06FF]'),
        '_',
      );
      final savePath = '${dir.path}${Platform.pathSeparator}$safeName';

      if (resolvedUrl.startsWith(ApiConstants.baseUrl)) {
        await DioClient().dio.download(resolvedUrl, savePath);
      } else {
        await Dio().download(resolvedUrl, savePath);
      }

      final result = await OpenFilex.open(savePath);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم تحميل المستند لكن تعذر فتحه تلقائياً: ${result.message}',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.orange.shade800,
          ),
        );
      }
    } catch (e) {
      debugPrint('[DocumentsScreen] preview error: $e');
      String msg = 'تعذر تحميل ومعاينة المستند';
      if (e is DioException) {
        final data = e.response?.data;
        if (data is Map && data['message'] != null) {
          msg = data['message'].toString();
        } else if (e.response?.statusCode != null) {
          msg = 'تعذر تحميل المستند (رمز ${e.response?.statusCode})';
        }
      } else {
        msg = e.toString().replaceFirst('Exception: ', '');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg, style: GoogleFonts.cairo()),
          backgroundColor: AppColors.rose,
        ),
      );
    }
  }
}
