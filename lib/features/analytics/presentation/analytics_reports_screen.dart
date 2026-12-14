import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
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
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 64,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: const IconThemeData(color: AppColors.textPrimary),
          leading: IconButton(
            tooltip: 'العودة للرئيسية',
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.textPrimary,
            ),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                MainNavigationScreen.onSwitchTab?.call(0);
              }
            },
          ),
          title: Text(
            'التقارير والتحليلات (BI)',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 19,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: 'تصدير التقرير PDF / Excel',
              icon: const Icon(
                Icons.file_download_outlined,
                color: AppColors.royalBlue,
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'التصدير غير متاح حالياً — هذه الشاشة في وضع العرض التوضيحي.',
                      style: GoogleFonts.cairo(),
                    ),
                    backgroundColor: const Color(0xFFD97706),
                  ),
                );
              },
            ),
            const HelpAppBarAction(topicId: 'analytics_overview'),
          ],
        ),
        body: CorporateGlassBackground(
          child: RefreshIndicator(
            color: AppColors.royalBlue,
            backgroundColor: Colors.white,
            onRefresh: () async {
              await Future.delayed(const Duration(milliseconds: 600));
              if (mounted) setState(() {});
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFD97706).withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFD97706),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'بيانات توضيحية (قيد التطوير) — هذه المؤشرات غير مرتبطة بالخادم حالياً ولا تُعتمد في القرارات الرسمية.',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Filter card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDark.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'محرك الفلترة والتحليل الميداني الشامل:',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedReportType,
                              isExpanded: true,
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: const Color(0xFF0F172A),
                              ),
                              decoration: InputDecoration(
                                labelText: 'نوع التقرير',
                                labelStyle: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: const Color(0xFF64748B),
                                ),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.9),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFCBD5E1),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFCBD5E1),
                                  ),
                                ),
                              ),
                              dropdownColor: Colors.white,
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
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: const Color(0xFF0F172A),
                              ),
                              decoration: InputDecoration(
                                labelText: 'الفترة الزمنية',
                                labelStyle: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: const Color(0xFF64748B),
                                ),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.9),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFCBD5E1),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFCBD5E1),
                                  ),
                                ),
                              ),
                              dropdownColor: Colors.white,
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
                        AppColors.royalBlue,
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
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDark.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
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
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const Icon(
                            Icons.show_chart_rounded,
                            color: AppColors.royalBlue,
                            size: 20,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildProjectKpiBar(
                        'مشروع منظومة المراقبة المركزية - أبراج الأعمال (MTI-2026-01)',
                        0.88,
                        '88%',
                        AppColors.royalBlue,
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
          ),
        ),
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF334155),
            ),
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
                  color: const Color(0xFF0F172A),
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
            backgroundColor: const Color(0xFFE2E8F0),
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 7,
          ),
        ),
      ],
    );
  }
}
