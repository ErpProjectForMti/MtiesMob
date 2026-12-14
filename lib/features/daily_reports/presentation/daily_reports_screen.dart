import 'dart:io';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../auth/logic/auth_cubit.dart';
import '../data/daily_report_model.dart';
import '../logic/daily_reports_cubit.dart';
import '../../../core/widgets/media_attachment_thumbnail.dart';
import 'create_report_screen.dart';

class DailyReportsScreen extends StatefulWidget {
  const DailyReportsScreen({super.key});

  @override
  State<DailyReportsScreen> createState() => _DailyReportsScreenState();
}

class _DailyReportsScreenState extends State<DailyReportsScreen> {
  String _selectedFilter = 'All'; // 'All', 'Draft', 'Submitted', 'Approved'

  @override
  void initState() {
    super.initState();
    context.read<DailyReportsCubit>().loadReports();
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
            'التقارير اليومية للمواقع',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: const Color(0xFF0F172A),
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث التقارير',
              icon: const Icon(
                Icons.refresh_rounded,
                color: AppColors.royalBlue,
              ),
              onPressed: () => context.read<DailyReportsCubit>().loadReports(),
            ),
            const HelpAppBarAction(topicId: 'reports_overview'),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'daily_reports_create_fab',
          backgroundColor: AppColors.royalBlue,
          foregroundColor: Colors.white,
        onPressed: () async {
          final cubit = context.read<DailyReportsCubit>();
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateReportScreen()),
          );
          if (mounted) {
            cubit.loadReports();
          }
        },
        icon: const Icon(Icons.add_photo_alternate_rounded, size: 20),
        label: Text(
          'إنشاء تقرير ميداني',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ),
      body: CorporateGlassBackground(
        child: Column(
          children: [
            // Filter Chips Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.75),
                border: const Border(
                  bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                ),
              ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('الكل', 'All'),
                  const SizedBox(width: 8),
                  _buildFilterChip('قيد المراجعة', 'Submitted'),
                  const SizedBox(width: 8),
                  _buildFilterChip('معتمد ومقفل', 'Approved'),
                  const SizedBox(width: 8),
                  _buildFilterChip('مرفوضة', 'Rejected'),
                  const SizedBox(width: 8),
                  _buildFilterChip('مسودات', 'Draft'),
                ],
              ),
            ),
          ),

          // Reports List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => context.read<DailyReportsCubit>().loadReports(),
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              child: BlocBuilder<DailyReportsCubit, DailyReportsState>(
                builder: (context, state) {
                  if (state is DailyReportsLoading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  if (state is DailyReportsError) {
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
                                        Icons.error_outline_rounded,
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
                                                    .read<DailyReportsCubit>()
                                                    .loadReports(),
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

                  if (state is DailyReportsLoaded) {
                    final allReports = state.reports;
                    final filteredReports =
                        allReports.where((r) {
                          if (_selectedFilter == 'All') return true;
                          return r.status.toLowerCase() ==
                              _selectedFilter.toLowerCase();
                        }).toList();

                    if (filteredReports.isEmpty) {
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
                                            Icons.description_outlined,
                                            size: 44,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'لا توجد تقارير في هذا التصنيف',
                                          style: GoogleFonts.cairo(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'يمكنك رفع تقرير ميداني جديد موثق بالصور بالكاميرا.',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 18),
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            foregroundColor: Colors.black87,
                                          ),
                                          onPressed: () async {
                                            final cubit =
                                                context
                                                    .read<DailyReportsCubit>();
                                            await Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder:
                                                    (_) =>
                                                        const CreateReportScreen(),
                                              ),
                                            );
                                            if (mounted) cubit.loadReports();
                                          },
                                          icon: const Icon(Icons.add, size: 18),
                                          label: Text(
                                            'إنشاء تقرير جديد الآن',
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
                      itemCount: filteredReports.length,
                      itemBuilder: (context, index) {
                        final report = filteredReports[index];
                        return _buildReportCard(report);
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

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return InkWell(
      onTap: () => setState(() => _selectedFilter = value),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.royalBlue : Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.royalBlue : const Color(0xFFCBD5E1),
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 11,
            color: isSelected ? Colors.white : const Color(0xFF334155),
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildReportCard(DailyReportModel report) {
    Color statusColor = AppColors.primary;
    String statusText = 'مسودة (Draft)';
    if (report.status.toLowerCase() == 'submitted') {
      statusColor = AppColors.secondary;
      statusText = 'قيد المراجعة الإدارية';
    } else if (report.status.toLowerCase() == 'approved') {
      statusColor = AppColors.emerald;
      statusText = 'معتمد';
    } else if (report.status.toLowerCase() == 'reviewed') {
      statusColor = const Color(0xFFD97706);
      statusText = 'مطلوب تعديل';
    } else if (report.status.toLowerCase() == 'rejected') {
      statusColor = AppColors.rose;
      statusText = 'مرفوض للتصحيح';
    }

    final workTypeLabel = report.workType ?? 'أعمال أمنية ميدانية';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white.withValues(alpha: 0.80),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.9), width: 1.2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showReportDetailsSheet(context, report),
        child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: Date & status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 13,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      report.reportDate.split('T').first,
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (report.isImmutable) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emerald.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: AppColors.emerald.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.lock_rounded,
                              size: 10,
                              color: AppColors.emerald,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'مقفل ومعتمد',
                              style: GoogleFonts.cairo(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: AppColors.emerald,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        statusText,
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: () => _openReportPdf(report.id),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.rose.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 14,
                          color: AppColors.rose,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Work Type Badge & Project/Site
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.videocam_rounded,
                        size: 13,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        workTypeLabel,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (report.workingHours > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '⏱ ${report.workingHours} س',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),

            if (report.shortNote != null && report.shortNote!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                report.shortNote!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ] else if (report.workCompleted != null &&
                report.workCompleted!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                report.workCompleted!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],

            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.cardBorder),
            const SizedBox(height: 8),

            // Bottom meta
            Row(
              children: [
                if (report.projectName != null) ...[
                  const Icon(
                    Icons.business_rounded,
                    size: 12,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      report.projectName!,
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                if (report.mediaFileIds.isNotEmpty ||
                    report.attachmentsCount > 0) ...[
                  InkWell(
                    onTap: () => _showReportDetailsSheet(context, report),
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: AppColors.emerald.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.photo_library_rounded,
                            size: 12,
                            color: AppColors.emerald,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${report.mediaFileIds.isNotEmpty ? report.mediaFileIds.length : report.attachmentsCount} أدلة ومرفقات 👁',
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.emerald,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }

  Future<void> _openReportPdf(String reportId) async {
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<DailyReportsCubit>();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'جاري تحميل ملف PDF للتقرير...',
          style: GoogleFonts.cairo(),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
    final bytes = await cubit.downloadReportPdf(reportId);
    if (!mounted) return;
    if (bytes == null || bytes.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            cubit.lastError ?? 'تعذر تحميل ملف PDF من الخادم',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.rose,
        ),
      );
      return;
    }
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/daily_report_$reportId.pdf');
      await file.writeAsBytes(bytes, flush: true);
      final res = await OpenFilex.open(file.path);
      if (res.type != ResultType.done && mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'تم حفظ الملف ولكن تعذر فتحه: ${res.message}',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.secondary,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ أثناء حفظ أو فتح ملف PDF',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  void _showReportDetailsSheet(
    BuildContext context,
    DailyReportModel initialReport,
  ) {
    final user = context.read<AuthCubit>().currentUser;
    final canApprove =
        user != null &&
        (user.isAdmin ||
            user.isProjectManager ||
            user.hasPermission('DailyReports.Approve'));
    final detailsFuture =
        context.read<DailyReportsCubit>().getReportDetails(initialReport.id);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollController) {
            return FutureBuilder<DailyReportModel?>(
              future: detailsFuture,
              initialData: initialReport,
              builder: (_, snapshot) {
                final report = snapshot.data ?? initialReport;
                final canEdit =
                    (report.isDraft ||
                        report.isRejected ||
                        report.isReviewed) &&
                    !report.isImmutable;
                final isLoadingDetails =
                    snapshot.connectionState == ConnectionState.waiting;
                final displayAttachments =
                    report.attachments.isNotEmpty
                        ? report.attachments
                        : report.mediaFileIds
                            .map((id) => {'id': id, 'fileName': 'مرفق.jpg'})
                            .toList();

                return SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isLoadingDetails)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: LinearProgressIndicator(minHeight: 2),
                        ),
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          report.workType ?? 'تقرير موقع يومي',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.royalBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          report.statusText,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.royalBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _detailRow('التاريخ', report.reportDate.split('T').first),
                  if (report.projectName != null)
                    _detailRow('المشروع', report.projectName!),
                  if (report.siteName != null)
                    _detailRow('الموقع', report.siteName!),
                  if (report.createdByName != null)
                    _detailRow('المعدّ', report.createdByName!),
                  _detailRow('ساعات العمل', '${report.workingHours} ساعة'),
                  if (report.workersCount > 0)
                    _detailRow('عدد العمالة', '${report.workersCount}'),
                  if (report.weather != null && report.weather!.isNotEmpty)
                    _detailRow('الطقس', report.weather!),
                  if (report.reviewNotes != null &&
                      report.reviewNotes!.isNotEmpty)
                    _detailBlock('ملاحظات المراجعة / التعديل', report.reviewNotes!),
                  if (report.shortNote != null &&
                      report.shortNote!.isNotEmpty)
                    _detailBlock('ملاحظة مختصرة', report.shortNote!),
                  if (report.workCompleted != null &&
                      report.workCompleted!.isNotEmpty)
                    _detailBlock('الأعمال المنجزة', report.workCompleted!),
                  if (report.workInProgress != null &&
                      report.workInProgress!.isNotEmpty)
                    _detailBlock('أعمال جارية', report.workInProgress!),
                  if (report.problems != null && report.problems!.isNotEmpty)
                    _detailBlock('المشاكل والعوائق', report.problems!),
                  if (report.tomorrowPlan != null &&
                      report.tomorrowPlan!.isNotEmpty)
                    _detailBlock('خطة الغد', report.tomorrowPlan!),
                  if (report.safetyNotes != null &&
                      report.safetyNotes!.isNotEmpty)
                    _detailBlock('ملاحظات السلامة', report.safetyNotes!),
                  if (displayAttachments.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'المرفقات (${displayAttachments.length}):',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 88,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: displayAttachments.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, idx) {
                          final att = displayAttachments[idx];
                          return buildMediaAttachmentThumbnail(
                            context,
                            att['id'] ?? '',
                            att['fileName'] ?? 'مرفق_${idx + 1}.jpg',
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  const Divider(color: AppColors.cardBorder),
                  const SizedBox(height: 10),

                  // Action buttons based on status & role
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      if (canEdit)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.royalBlue,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showEditReportDialog(report);
                          },
                          icon: const Icon(Icons.edit_rounded, size: 17),
                          label: Text(
                            'تعديل التقرير',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      if (report.isDraft)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.emerald,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () async {
                            Navigator.pop(ctx);
                            final ok = await context
                                .read<DailyReportsCubit>()
                                .submitReport(report.id);
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'تم إرسال التقرير للاعتماد بنجاح ✅'
                                        : 'تعذر إرسال التقرير للاعتماد',
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor:
                                      ok ? AppColors.emerald : AppColors.rose,
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.send_rounded, size: 17),
                          label: Text(
                            'إرسال للاعتماد',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      if (report.isSubmitted && canApprove) ...[
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.emerald,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showReviewDialog(report, approve: true);
                          },
                          icon: const Icon(Icons.check_circle_rounded, size: 17),
                          label: Text(
                            'اعتماد التقرير',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.rose,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showReviewDialog(report, approve: false);
                          },
                          icon: const Icon(Icons.cancel_rounded, size: 17),
                          label: Text(
                            'رفض / تصحيح',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                      if (report.isApproved || report.isImmutable)
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showCorrectionDialog(report);
                          },
                          icon: const Icon(Icons.note_add_rounded, size: 17),
                          label: Text(
                            'إضافة ملحق تصحيح',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      if (context.read<AuthCubit>().currentUser?.canDelete ==
                          true)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.rose,
                            side: const BorderSide(color: AppColors.rose),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _confirmDeleteReport(report);
                          },
                          icon: const Icon(Icons.delete_outline_rounded, size: 17),
                          label: Text(
                            'حذف',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openReportPdf(report.id);
                        },
                        icon: const Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 17,
                          color: AppColors.rose,
                        ),
                        label: Text(
                          'PDF',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
              },
            );
          },
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailBlock(String title, String body) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.royalBlue,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: GoogleFonts.cairo(
              fontSize: 12,
              height: 1.5,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  void _showEditReportDialog(DailyReportModel report) {
    final formKey = GlobalKey<FormState>();
    final workTypeCtrl = TextEditingController(text: report.workType ?? '');
    final hoursCtrl = TextEditingController(
      text: report.workingHours.toString(),
    );
    final workersCtrl = TextEditingController(
      text: report.workersCount.toString(),
    );
    final weatherCtrl = TextEditingController(text: report.weather ?? '');
    final workDoneCtrl = TextEditingController(
      text: report.workCompleted ?? report.shortNote ?? '',
    );
    final problemsCtrl = TextEditingController(text: report.problems ?? '');
    final tomorrowCtrl = TextEditingController(text: report.tomorrowPlan ?? '');
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white.withValues(alpha: 0.96),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'تعديل التقرير الميداني',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: workTypeCtrl,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'نوع العمل',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: hoursCtrl,
                              keyboardType: TextInputType.number,
                              style: GoogleFonts.outfit(fontSize: 13),
                              decoration: InputDecoration(
                                labelText: 'ساعات العمل',
                                labelStyle: GoogleFonts.cairo(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: workersCtrl,
                              keyboardType: TextInputType.number,
                              style: GoogleFonts.outfit(fontSize: 13),
                              decoration: InputDecoration(
                                labelText: 'عدد العمالة',
                                labelStyle: GoogleFonts.cairo(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: weatherCtrl,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'حالة الطقس',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: workDoneCtrl,
                        maxLines: 3,
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'تفاصيل الأعمال المنجزة مطلوبة'
                                    : null,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'الأعمال المنجزة *',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: problemsCtrl,
                        maxLines: 2,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'المشاكل والعوائق',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: tomorrowCtrl,
                        maxLines: 2,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'خطة الغد',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: Text('إلغاء', style: GoogleFonts.cairo()),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed:
                      isSaving
                          ? null
                          : () async {
                            if (!formKey.currentState!.validate()) return;
                            setDialogState(() => isSaving = true);
                            final ok = await this.context
                                .read<DailyReportsCubit>()
                                .updateReport(report.id, {
                                  if (report.projectId != null)
                                    'projectId': report.projectId,
                                  if (report.siteId != null)
                                    'siteId': report.siteId,
                                  'reportDate': report.reportDate,
                                  'workType': workTypeCtrl.text.trim(),
                                  'workingHours':
                                      double.tryParse(hoursCtrl.text.trim()) ??
                                      report.workingHours,
                                  'workersCount':
                                      int.tryParse(workersCtrl.text.trim()) ??
                                      report.workersCount,
                                  'weather': weatherCtrl.text.trim(),
                                  'workCompleted': workDoneCtrl.text.trim(),
                                  'shortNote': workDoneCtrl.text.trim(),
                                  'problems': problemsCtrl.text.trim(),
                                  'tomorrowPlan': tomorrowCtrl.text.trim(),
                                  'mediaFileIds': report.mediaFileIds,
                                });
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'تم تحديث التقرير بنجاح ✅'
                                        : 'فشل تحديث التقرير من الخادم',
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor:
                                      ok ? AppColors.emerald : AppColors.rose,
                                ),
                              );
                            }
                          },
                  child: Text(
                    isSaving ? 'جاري الحفظ...' : 'حفظ التعديلات',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showReviewDialog(DailyReportModel report, {required bool approve}) {
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white.withValues(alpha: 0.96),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                approve ? 'اعتماد التقرير الميداني' : 'رفض وطلب تصحيح التقرير',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Form(
                key: formKey,
                child: TextFormField(
                  controller: notesCtrl,
                  maxLines: 3,
                  validator:
                      (v) =>
                          (!approve && (v == null || v.trim().isEmpty))
                              ? 'يرجى كتابة سبب الرفض / التصحيح المطلوب'
                              : null,
                  style: GoogleFonts.cairo(fontSize: 13),
                  decoration: InputDecoration(
                    labelText:
                        approve ? 'ملاحظات الاعتماد (اختياري)' : 'سبب الرفض *',
                    labelStyle: GoogleFonts.cairo(fontSize: 12),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: Text('إلغاء', style: GoogleFonts.cairo()),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        approve ? AppColors.emerald : AppColors.rose,
                    foregroundColor: Colors.white,
                  ),
                  onPressed:
                      isSaving
                          ? null
                          : () async {
                            if (!formKey.currentState!.validate()) return;
                            setDialogState(() => isSaving = true);
                            final cubit = this.context.read<DailyReportsCubit>();
                            final ok = await cubit.reviewReport(
                                  report.id,
                                  approve ? 'Approved' : 'Rejected',
                                  notes: notesCtrl.text.trim(),
                                );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? (approve
                                            ? 'تم اعتماد التقرير بنجاح ✅'
                                            : 'تم رفض التقرير وإعادته للمهندس')
                                        : (cubit.lastError ??
                                            'تعذر تنفيذ المراجعة على الخادم'),
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor:
                                      ok ? AppColors.emerald : AppColors.rose,
                                ),
                              );
                            }
                          },
                  child: Text(
                    isSaving
                        ? 'جاري التنفيذ...'
                        : (approve ? 'تأكيد الاعتماد' : 'تأكيد الرفض'),
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showCorrectionDialog(DailyReportModel report) {
    final formKey = GlobalKey<FormState>();
    final workDoneCtrl = TextEditingController(
      text: report.workCompleted ?? report.shortNote ?? '',
    );
    final problemsCtrl = TextEditingController(text: report.problems ?? '');
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white.withValues(alpha: 0.96),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'إضافة ملحق تصحيح لتقرير معتمد',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: workDoneCtrl,
                      maxLines: 3,
                      validator:
                          (v) =>
                              (v == null || v.trim().isEmpty)
                                  ? 'تفاصيل التصحيح مطلوبة'
                                  : null,
                      style: GoogleFonts.cairo(fontSize: 13),
                      decoration: InputDecoration(
                        labelText: 'تحديث الأعمال المنجزة *',
                        labelStyle: GoogleFonts.cairo(fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: problemsCtrl,
                      maxLines: 2,
                      style: GoogleFonts.cairo(fontSize: 13),
                      decoration: InputDecoration(
                        labelText: 'ملاحظات / مشاكل إضافية',
                        labelStyle: GoogleFonts.cairo(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: Text('إلغاء', style: GoogleFonts.cairo()),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed:
                      isSaving
                          ? null
                          : () async {
                            if (!formKey.currentState!.validate()) return;
                            setDialogState(() => isSaving = true);
                            final ok = await this.context
                                .read<DailyReportsCubit>()
                                .createCorrection(report.id, {
                                  'workCompleted': workDoneCtrl.text.trim(),
                                  'shortNote': workDoneCtrl.text.trim(),
                                  'problems': problemsCtrl.text.trim(),
                                  'workingHours': report.workingHours,
                                  'workersCount': report.workersCount,
                                });
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'تم حفظ ملحق التصحيح بنجاح ✅'
                                        : 'فشل حفظ ملحق التصحيح',
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor:
                                      ok ? AppColors.emerald : AppColors.rose,
                                ),
                              );
                            }
                          },
                  child: Text(
                    isSaving ? 'جاري الحفظ...' : 'حفظ التصحيح',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeleteReport(DailyReportModel report) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(
            'حذف التقرير',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'هل أنت متأكد من حذف هذا التقرير نهائياً؟',
            style: GoogleFonts.cairo(fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء', style: GoogleFonts.cairo()),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.rose,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final ok = await context
                    .read<DailyReportsCubit>()
                    .deleteReport(report.id);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok ? 'تم حذف التقرير بنجاح' : 'تعذر حذف التقرير',
                        style: GoogleFonts.cairo(),
                      ),
                      backgroundColor: ok ? AppColors.emerald : AppColors.rose,
                    ),
                  );
                }
              },
              child: Text(
                'حذف',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showAttachmentsSheet(BuildContext context, DailyReportModel report) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(18),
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
                'مرفقات وأدلة التقرير اليومي ()',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: report.mediaFileIds.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (c, idx) {
                    final mediaId = report.mediaFileIds[idx];
                    return buildMediaAttachmentThumbnail(
                      context,
                      mediaId,
                      'دليل_ميداني_.jpg',
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}
