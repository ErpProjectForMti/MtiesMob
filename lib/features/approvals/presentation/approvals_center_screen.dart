import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../home/presentation/main_navigation_screen.dart';
import '../../../core/utils/date_helper.dart';
import '../../daily_reports/data/daily_report_model.dart';
import '../../daily_reports/logic/daily_reports_cubit.dart';

class ApprovalsCenterScreen extends StatefulWidget {
  const ApprovalsCenterScreen({super.key});

  @override
  State<ApprovalsCenterScreen> createState() => _ApprovalsCenterScreenState();
}

class _ApprovalsCenterScreenState extends State<ApprovalsCenterScreen> {
  String _selectedFilter =
      'Submitted'; // 'All', 'Submitted', 'Approved', 'Rejected'
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    context.read<DailyReportsCubit>().loadReports();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showReviewDialog(DailyReportModel report) {
    final notesController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                backgroundColor: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                title: Row(
                  children: [
                    const Icon(
                      Icons.rate_review_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'اعتماد تقرير الموقع اليومي',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                content: SizedBox(
                  width: double.maxFinite,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'المشروع: ${report.projectName ?? "مشروع غير محدد"}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'الموقع: ${report.siteName ?? "الموقع الميداني"} | التاريخ: ${DateHelper.formatArabic(report.reportDate)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'المهندس: ${report.createdByName ?? "مهندس الموقع"}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (report.workCompleted != null &&
                            report.workCompleted!.isNotEmpty) ...[
                          Text(
                            'الأعمال والتجهيزات المنفذة:',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            report.workCompleted!,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (report.workInProgress != null &&
                            report.workInProgress!.isNotEmpty) ...[
                          Text(
                            'الأعمال المستمرة والجارية:',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            report.workInProgress!,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Row(
                          children: [
                            if (report.workersCount > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.people_alt_outlined,
                                      size: 14,
                                      color: AppColors.secondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'الفنيين والعمالة: ${report.workersCount}',
                                      style: GoogleFonts.cairo(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'ملاحظات وتوجيهات الاعتماد:',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: notesController,
                          maxLines: 2,
                          decoration: InputDecoration(
                            hintText:
                                'أدخل أي ملاحظات فنية أو توجيهات للمهندس...',
                            hintStyle: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                            filled: true,
                            fillColor: AppColors.inputBackground,
                            contentPadding: const EdgeInsets.all(10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.emerald,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: const Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                              ),
                              label: Text(
                                'اعتماد التقرير',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              onPressed:
                                  isSubmitting
                                      ? null
                                      : () async {
                                        setDialogState(
                                          () => isSubmitting = true,
                                        );
                                        final nav = Navigator.of(ctx);
                                        final messenger = ScaffoldMessenger.of(
                                          context,
                                        );
                                        final success = await context
                                            .read<DailyReportsCubit>()
                                            .reviewReport(
                                              report.id,
                                              'Approved',
                                              notes:
                                                  notesController.text.trim(),
                                            );
                                        nav.pop();
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              success
                                                  ? 'تم اعتماد التقرير الميداني بنجاح'
                                                  : 'حدث خطأ أثناء الاعتماد',
                                              style: GoogleFonts.cairo(),
                                            ),
                                            backgroundColor:
                                                success
                                                    ? AppColors.emerald
                                                    : AppColors.cardBorder,
                                          ),
                                        );
                                      },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.rose,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: const Icon(Icons.close_rounded, size: 16),
                              label: Text(
                                'رفض / تعديل',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              onPressed:
                                  isSubmitting
                                      ? null
                                      : () async {
                                        setDialogState(
                                          () => isSubmitting = true,
                                        );
                                        final nav = Navigator.of(ctx);
                                        final messenger = ScaffoldMessenger.of(
                                          context,
                                        );
                                        final success = await context
                                            .read<DailyReportsCubit>()
                                            .reviewReport(
                                              report.id,
                                              'Rejected',
                                              notes:
                                                  notesController.text.trim(),
                                            );
                                        nav.pop();
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              success
                                                  ? 'تم رفض التقرير وإعادته للمهندس للتعديل'
                                                  : 'حدث خطأ أثناء المراجعة',
                                              style: GoogleFonts.cairo(),
                                            ),
                                            backgroundColor:
                                                success
                                                    ? AppColors.rose
                                                    : AppColors.cardBorder,
                                          ),
                                        );
                                      },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed:
                            isSubmitting ? null : () => Navigator.pop(ctx),
                        child: Text(
                          'إغلاق',
                          style: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'العودة للرئيسية',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              MainNavigationScreen.onSwitchTab?.call(0);
            }
          },
        ),
        title: Text(
          'مركز الاعتمادات والموافقات',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث الاعتمادات',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<DailyReportsCubit>().loadReports(),
          ),
          const HelpAppBarAction(topicId: 'approvals_overview'),
        ],
      ),
      body: BlocBuilder<DailyReportsCubit, DailyReportsState>(
        builder: (context, state) {
          if (state is DailyReportsLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final allReports =
              state is DailyReportsLoaded
                  ? state.reports
                  : <DailyReportModel>[];

          final pendingCount = allReports.where((r) => r.isSubmitted).length;
          final approvedCount = allReports.where((r) => r.isApproved).length;
          final rejectedCount = allReports.where((r) => r.isRejected).length;

          var filtered =
              allReports.where((r) {
                if (_selectedFilter == 'Submitted' && !r.isSubmitted) {
                  return false;
                }
                if (_selectedFilter == 'Approved' && !r.isApproved) {
                  return false;
                }
                if (_selectedFilter == 'Rejected' && !r.isRejected) {
                  return false;
                }

                if (_searchQuery.isNotEmpty) {
                  final q = _searchQuery.toLowerCase();
                  final pName = (r.projectName ?? '').toLowerCase();
                  final sName = (r.siteName ?? '').toLowerCase();
                  final eName = (r.createdByName ?? '').toLowerCase();
                  final wText = (r.workCompleted ?? '').toLowerCase();
                  return pName.contains(q) ||
                      sName.contains(q) ||
                      eName.contains(q) ||
                      wText.contains(q);
                }
                return true;
              }).toList();

          return RefreshIndicator(
            onRefresh: () => context.read<DailyReportsCubit>().loadReports(),
            color: AppColors.primary,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Top KPI Summary
                Row(
                  children: [
                    Expanded(
                      child: _buildKpiCard(
                        'بانتظار الاعتماد',
                        '$pendingCount',
                        Icons.pending_actions_rounded,
                        AppColors.primary,
                        _selectedFilter == 'Submitted',
                        () => setState(() => _selectedFilter = 'Submitted'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildKpiCard(
                        'معتمدة رسمياً',
                        '$approvedCount',
                        Icons.verified_rounded,
                        AppColors.emerald,
                        _selectedFilter == 'Approved',
                        () => setState(() => _selectedFilter = 'Approved'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildKpiCard(
                        'مرفوضة / تعديل',
                        '$rejectedCount',
                        Icons.assignment_late_rounded,
                        AppColors.rose,
                        _selectedFilter == 'Rejected',
                        () => setState(() => _selectedFilter = 'Rejected'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                  decoration: InputDecoration(
                    hintText:
                        'ابحث في تقارير الاعتماد (المشروع، الموقع، المهندس)...',
                    hintStyle: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                    ),
                    suffixIcon:
                        _searchQuery.isNotEmpty
                            ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                            : null,
                    filled: true,
                    fillColor: AppColors.card,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('الكل', 'All'),
                      const SizedBox(width: 8),
                      _buildFilterChip('بانتظار الاعتماد', 'Submitted'),
                      const SizedBox(width: 8),
                      _buildFilterChip('المعتمدة', 'Approved'),
                      const SizedBox(width: 8),
                      _buildFilterChip('المرفوضة', 'Rejected'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Items List
                if (filtered.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 48,
                            color: AppColors.textMuted.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'لا توجد عناصر بانتظار المراجعة في هذا القسم',
                            style: GoogleFonts.cairo(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...filtered.map((report) => _buildApprovalCard(report)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.card,
      labelStyle: GoogleFonts.cairo(
        fontSize: 11,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? Colors.black87 : AppColors.textPrimary,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.cardBorder,
        ),
      ),
      onSelected: (_) => setState(() => _selectedFilter = value),
    );
  }

  Widget _buildKpiCard(
    String title,
    String count,
    IconData icon,
    Color color,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.12) : AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : AppColors.cardBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 18),
                Text(
                  count,
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color:
                    isSelected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApprovalCard(DailyReportModel report) {
    Color statusColor;
    String statusText;
    if (report.isApproved) {
      statusColor = AppColors.emerald;
      statusText = 'معتمد';
    } else if (report.isRejected) {
      statusColor = AppColors.rose;
      statusText = 'مرفوض';
    } else if (report.isSubmitted) {
      statusColor = AppColors.primary;
      statusText = 'بانتظار الاعتماد';
    } else {
      statusColor = AppColors.textMuted;
      statusText = 'مسودة';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color:
              report.isSubmitted
                  ? AppColors.primary.withValues(alpha: 0.4)
                  : AppColors.cardBorder,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.projectName ?? 'مشروع هندسي',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'الموقع: ${report.siteName ?? "الموقع الميداني"} | المهندس: ${report.createdByName ?? "غير محدد"}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.5),
                    ),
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
              ],
            ),
            const Divider(height: 18, color: AppColors.cardBorder),
            if (report.workCompleted != null &&
                report.workCompleted!.isNotEmpty) ...[
              Text(
                report.workCompleted!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
            ],
            // Bottom Action Row - Guarded to prevent any RenderFlex overflow
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          DateHelper.formatArabic(report.reportDate),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        report.isSubmitted ? AppColors.primary : AppColors.card,
                    foregroundColor:
                        report.isSubmitted
                            ? Colors.black87
                            : AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.rate_review_outlined, size: 15),
                  label: Text(
                    report.isSubmitted ? 'تدقيق واعتماد' : 'استعراض التقرير',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => _showReviewDialog(report),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
