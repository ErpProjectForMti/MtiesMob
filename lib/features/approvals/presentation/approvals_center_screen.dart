import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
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
                backgroundColor: Colors.white.withValues(alpha: 0.95),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.9)),
                ),
                titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                title: Row(
                  children: [
                    const Icon(
                      Icons.rate_review_rounded,
                      color: AppColors.royalBlue,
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
                          color: const Color(0xFF0F172A),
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
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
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
                                  color: AppColors.royalBlue,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'الموقع: ${report.siteName ?? "الموقع الميداني"} | التاريخ: ${DateHelper.formatArabic(report.reportDate)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: const Color(0xFF334155),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'المهندس: ${report.createdByName ?? "مهندس الموقع"}',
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
                        const SizedBox(height: 12),
                        if (report.workCompleted != null &&
                            report.workCompleted!.isNotEmpty) ...[
                          Text(
                            'الأعمال والتجهيزات المنفذة:',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            report.workCompleted!,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: const Color(0xFF334155),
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
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            report.workInProgress!,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: const Color(0xFF334155),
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
                                  color: Colors.white.withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFFCBD5E1),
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
                                      style: GoogleFonts.cairo(
                                        fontSize: 11,
                                        color: const Color(0xFF0F172A),
                                        fontWeight: FontWeight.w600,
                                      ),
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
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: notesController,
                          maxLines: 2,
                          style: GoogleFonts.cairo(fontSize: 12, color: const Color(0xFF0F172A)),
                          decoration: InputDecoration(
                            hintText:
                                'أدخل أي ملاحظات فنية أو توجيهات للمهندس...',
                            hintStyle: GoogleFonts.cairo(
                              fontSize: 11,
                              color: const Color(0xFF64748B),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            contentPadding: const EdgeInsets.all(10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: Color(0xFFCBD5E1),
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
                                                  : 'تعذر اعتماد التقرير، تأكد من الصلاحيات والاتصال بالخادم',
                                              style: GoogleFonts.cairo(),
                                            ),
                                            backgroundColor:
                                                success
                                                    ? AppColors.emerald
                                                    : AppColors.rose,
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
                                        final reason =
                                            notesController.text.trim();
                                        if (reason.isEmpty) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'يرجى كتابة سبب الرفض أو التعديل المطلوب',
                                                style: GoogleFonts.cairo(),
                                              ),
                                              backgroundColor: AppColors.rose,
                                            ),
                                          );
                                          return;
                                        }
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
                                              notes: reason,
                                            );
                                        nav.pop();
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              success
                                                  ? 'تم رفض التقرير وإعادته للمهندس للتعديل'
                                                  : 'تعذر إرسال المراجعة، تأكد من الاتصال بالخادم',
                                              style: GoogleFonts.cairo(),
                                            ),
                                            backgroundColor:
                                                success
                                                    ? AppColors.rose
                                                    : AppColors.rose,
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
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.white.withValues(alpha: 0.75),
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            tooltip: 'العودة للرئيسية',
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.royalBlue),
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
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: const Color(0xFF0F172A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث الاعتمادات',
              icon: const Icon(Icons.refresh_rounded, color: AppColors.royalBlue),
              onPressed: () => context.read<DailyReportsCubit>().loadReports(),
            ),
            const HelpAppBarAction(topicId: 'approvals_overview'),
          ],
        ),
        body: CorporateGlassBackground(
          child: BlocBuilder<DailyReportsCubit, DailyReportsState>(
            builder: (context, state) {
              if (state is DailyReportsLoading) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.royalBlue),
                );
              }
              if (state is DailyReportsError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 48,
                          color: AppColors.rose,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          state.message,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: const Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed:
                              () =>
                                  context
                                      .read<DailyReportsCubit>()
                                      .loadReports(),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(
                            'إعادة المحاولة',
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

              final allReports =
                  state is DailyReportsLoaded
                      ? state.reports
                      : <DailyReportModel>[];

              final pendingCount = allReports.where((r) => r.isSubmitted).length;
              final approvedCount = allReports.where((r) => r.isApproved).length;
              final rejectedCount =
                  allReports
                      .where((r) => r.isRejected || r.isReviewed)
                      .length;

              var filtered =
                  allReports.where((r) {
                    if (_selectedFilter == 'Submitted' && !r.isSubmitted) {
                      return false;
                    }
                    if (_selectedFilter == 'Approved' && !r.isApproved) {
                      return false;
                    }
                    if (_selectedFilter == 'Rejected' &&
                        !(r.isRejected || r.isReviewed)) {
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
                color: AppColors.royalBlue,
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
                            AppColors.royalBlue,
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
                      style: GoogleFonts.cairo(fontSize: 13, color: const Color(0xFF0F172A)),
                      onChanged: (val) => setState(() => _searchQuery = val.trim()),
                      decoration: InputDecoration(
                        hintText:
                            'ابحث في تقارير الاعتماد (المشروع، الموقع، المهندس)...',
                        hintStyle: GoogleFonts.cairo(
                          fontSize: 12,
                          color: const Color(0xFF64748B),
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.royalBlue,
                        ),
                        suffixIcon:
                            _searchQuery.isNotEmpty
                                ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 18, color: Color(0xFF64748B)),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                                : null,
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.85),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.95)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.95)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.royalBlue,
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
                                color: const Color(0xFF64748B).withValues(alpha: 0.5),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'لا توجد عناصر بانتظار المراجعة في هذا القسم',
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  color: const Color(0xFF334155),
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
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.royalBlue,
      backgroundColor: Colors.white.withValues(alpha: 0.82),
      labelStyle: GoogleFonts.cairo(
        fontSize: 11,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? Colors.white : const Color(0xFF334155),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected ? AppColors.royalBlue : Colors.white.withValues(alpha: 0.95),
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
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : Colors.white.withValues(alpha: 0.95),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected ? color.withValues(alpha: 0.1) : AppColors.primaryDark.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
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
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color:
                    isSelected
                        ? const Color(0xFF0F172A)
                        : const Color(0xFF334155),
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
      statusColor = AppColors.royalBlue;
      statusText = 'بانتظار الاعتماد';
    } else {
      statusColor = const Color(0xFF64748B);
      statusText = 'مسودة';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: report.isSubmitted
              ? AppColors.royalBlue.withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.95),
          width: report.isSubmitted ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: report.isSubmitted
                ? AppColors.royalBlue.withValues(alpha: 0.08)
                : AppColors.primaryDark.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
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
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'الموقع: ${report.siteName ?? "الموقع الميداني"} | المهندس: ${report.createdByName ?? "غير محدد"}',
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.4),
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
            const Divider(height: 18, color: Color(0xFFE2E8F0)),
            if (report.workCompleted != null &&
                report.workCompleted!.isNotEmpty) ...[
              Text(
                report.workCompleted!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: const Color(0xFF334155),
                  fontWeight: FontWeight.w500,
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
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          DateHelper.formatArabic(report.reportDate),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: const Color(0xFF64748B),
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
                        report.isSubmitted ? AppColors.royalBlue : Colors.white.withValues(alpha: 0.9),
                    foregroundColor:
                        report.isSubmitted
                            ? Colors.white
                            : const Color(0xFF0F172A),
                    side: report.isSubmitted
                        ? null
                        : const BorderSide(color: Color(0xFFCBD5E1)),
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
