import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../data/daily_report_model.dart';
import '../logic/daily_reports_cubit.dart';
import 'create_report_screen.dart';

class DailyReportsScreen extends StatefulWidget {
  const DailyReportsScreen({super.key});

  @override
  State<DailyReportsScreen> createState() => _DailyReportsScreenState();
}

class _DailyReportsScreenState extends State<DailyReportsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<DailyReportsCubit>().loadReports();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'التقارير الميدانية للمواقع',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'daily_reports_create_fab',
        onPressed: () async {
          final cubit = context.read<DailyReportsCubit>();
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const CreateReportScreen(),
            ),
          );
          if (mounted) {
            cubit.loadReports();
          }
        },
        icon: const Icon(Icons.add),
        label: Text(
          'إنشاء تقرير يومي',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<DailyReportsCubit>().loadReports(),
        color: AppColors.primary,
        backgroundColor: AppColors.surface,
        child: BlocBuilder<DailyReportsCubit, DailyReportsState>(
          builder: (context, state) {
            if (state is DailyReportsLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (state is DailyReportsError) {
              return LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline,
                              size: 48, color: AppColors.rose),
                          const SizedBox(height: 12),
                          Text(state.message, style: GoogleFonts.cairo()),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () =>
                                context.read<DailyReportsCubit>().loadReports(),
                            child: Text('إعادة المحاولة',
                                style: GoogleFonts.cairo()),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            if (state is DailyReportsLoaded) {
              final reports = state.reports;

              if (reports.isEmpty) {
                return LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: AppColors.cardBorder),
                                ),
                                child: const Icon(
                                  Icons.description_outlined,
                                  size: 48,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'لا توجد تقارير موقع مسجلة حتى الآن',
                                style: GoogleFonts.cairo(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'اضغط على الزر أدناه لرفع وتوثيق أول تقرير موقع يومي.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  final cubit = context.read<DailyReportsCubit>();
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const CreateReportScreen(),
                                    ),
                                  );
                                  if (mounted) {
                                    cubit.loadReports();
                                  }
                                },
                                icon: const Icon(Icons.add),
                                label: Text(
                                  'إنشاء تقرير جديد الآن',
                                  style: GoogleFonts.cairo(),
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
                padding: const EdgeInsets.all(16),
                itemCount: reports.length,
                itemBuilder: (context, index) {
                  final report = reports[index];
                  return _buildReportCard(report);
                },
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildReportCard(DailyReportModel report) {
    Color statusColor = AppColors.statusPending;
    String statusText = 'مسودة (Draft)';
    if (report.status.toLowerCase() == 'submitted') {
      statusColor = AppColors.statusSubmitted;
      statusText = 'قيد المراجعة الإدارية';
    } else if (report.status.toLowerCase() == 'approved') {
      statusColor = AppColors.emerald;
      statusText = 'معتمد';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_today,
                        size: 14, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      report.reportDate.split('T').first,
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    statusText,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            if (report.workCompleted != null &&
                report.workCompleted!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                report.workCompleted!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (report.workersCount > 0) ...[
                  const Icon(Icons.groups, size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    '${report.workersCount} عامل',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
                if (report.weather != null) ...[
                  const Icon(Icons.wb_sunny_outlined,
                      size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    report.weather!,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
                if (report.mediaFileIds.isNotEmpty) ...[
                  const Icon(Icons.photo_library_outlined,
                      size: 14, color: AppColors.emerald),
                  const SizedBox(width: 4),
                  Text(
                    '${report.mediaFileIds.length} صور',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      color: AppColors.emerald,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
