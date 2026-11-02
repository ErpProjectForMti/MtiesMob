import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../home/presentation/main_navigation_screen.dart';

class AnalyticsReportsScreen extends StatefulWidget {
  const AnalyticsReportsScreen({super.key});

  @override
  State<AnalyticsReportsScreen> createState() => _AnalyticsReportsScreenState();
}

class _AnalyticsReportsScreenState extends State<AnalyticsReportsScreen> {
  String _selectedReportType = 'DailySite';
  String _selectedPeriod = 'ThisMonth';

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
          'التقارير والتحليلات المتقدمة (BI)',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'تصدير التقرير PDF / Excel',
            icon: const Icon(Icons.file_download_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'جاري تجهيز وتصدير التقرير التحليلي بصيغة Excel / PDF...',
                    style: GoogleFonts.cairo(),
                  ),
                  backgroundColor: AppColors.emerald,
                ),
              );
            },
          ),
          const HelpAppBarAction(topicId: 'analytics_overview'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Filter card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'محرك الفلترة والتحليل الميداني الشامل:',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedReportType,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'نوع التقرير',
                          labelStyle: GoogleFonts.cairo(fontSize: 11),
                          filled: true,
                          fillColor: AppColors.inputBackground,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: AppColors.cardBorder,
                            ),
                          ),
                        ),
                        dropdownColor: AppColors.card,
                        items: const [
                          DropdownMenuItem(
                            value: 'DailySite',
                            child: Text(
                              'تقارير المواقع اليومية',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'TasksProgress',
                            child: Text(
                              'سجل إنجاز المهام',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'ManpowerAttendance',
                            child: Text(
                              'توزيع الفنيين والمعدات',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'ProjectHandover',
                            child: Text(
                              'محاضر التسليم والضمان',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedReportType = val);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedPeriod,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'الفترة الزمنية',
                          labelStyle: GoogleFonts.cairo(fontSize: 11),
                          filled: true,
                          fillColor: AppColors.inputBackground,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: AppColors.cardBorder,
                            ),
                          ),
                        ),
                        dropdownColor: AppColors.card,
                        items: const [
                          DropdownMenuItem(
                            value: 'ThisWeek',
                            child: Text(
                              'الأسبوع الحالي',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'ThisMonth',
                            child: Text(
                              'الشهر الحالي',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Quarter',
                            child: Text(
                              'الربع الأخير',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'AllYear',
                            child: Text(
                              'كامل العام',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedPeriod = val);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // High-level KPI Cards
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'التقارير المرفوعة',
                  '248',
                  Icons.post_add_rounded,
                  AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  'ساعات العمل',
                  '14,280',
                  Icons.access_time_filled_rounded,
                  AppColors.secondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  'نسبة الإنجاز',
                  '84.6%',
                  Icons.speed_rounded,
                  AppColors.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Visual Progress Charts Representation
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'مؤشرات الأداء التراكمي ونسب الإنجاز حسب المشروع:',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Icon(
                      Icons.show_chart_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildProjectKpiBar(
                  'مشروع منظومة المراقبة المركزية - أبراج الأعمال (MTI-2026-01)',
                  0.88,
                  '88%',
                  AppColors.primary,
                ),
                const SizedBox(height: 14),
                _buildProjectKpiBar(
                  'مشروع التحكم بالدخول الذكي - مول العاصمة (MTI-2026-02)',
                  0.74,
                  '74%',
                  AppColors.secondary,
                ),
                const SizedBox(height: 14),
                _buildProjectKpiBar(
                  'مشروع البنية التحتية للفيبر والشبكات - مجمع الواحة (MTI-2026-03)',
                  0.92,
                  '92%',
                  AppColors.emerald,
                ),
                const SizedBox(height: 14),
                _buildProjectKpiBar(
                  'مشروع غرفة العمليات المركزية VMS - البنك التجاري (MTI-2026-04)',
                  0.65,
                  '65%',
                  AppColors.purple,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(fontSize: 10, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectKpiBar(
    String name,
    double progress,
    String note,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              note,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: AppColors.cardBorder,
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 7,
          ),
        ),
      ],
    );
  }
}
