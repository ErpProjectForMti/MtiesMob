import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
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
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Filter card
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
                Text(
                  'محرك الفلترة والاستعلام الميداني الشامل:',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedReportType,
                        decoration: InputDecoration(
                          labelText: 'نوع التقرير',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          filled: true,
                          fillColor: AppColors.inputBackground,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        dropdownColor: AppColors.card,
                        items: const [
                          DropdownMenuItem(value: 'DailySite', child: Text('تقارير المواقع اليومية')),
                          DropdownMenuItem(value: 'TasksProgress', child: Text('سجل إنجاز المهام')),
                          DropdownMenuItem(value: 'ManpowerAttendance', child: Text('توزيع العمالة والمعدات')),
                          DropdownMenuItem(value: 'ProjectHandover', child: Text('محاضر الاستلام والضمان')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedReportType = val);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedPeriod,
                        decoration: InputDecoration(
                          labelText: 'الفترة الزمنية',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          filled: true,
                          fillColor: AppColors.inputBackground,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        dropdownColor: AppColors.card,
                        items: const [
                          DropdownMenuItem(value: 'ThisWeek', child: Text('الأسبوع الحالي')),
                          DropdownMenuItem(value: 'ThisMonth', child: Text('الشهر الحالي (نوفمبر)')),
                          DropdownMenuItem(value: 'Quarter', child: Text('الربع السنوي الأخير')),
                          DropdownMenuItem(value: 'AllYear', child: Text('كامل العام 2026')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedPeriod = val);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // High-level KPI Cards
          Row(
            children: [
              Expanded(
                child: _buildMetricCard('إجمالي التقارير المرفوعة', '248 تقرير', Icons.post_add_rounded, AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricCard('ساعات العمل الميداني', '14,280 ساعة', Icons.access_time_filled_rounded, AppColors.secondary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricCard('معدل إنجاز المشاريع', '84.6%', Icons.speed_rounded, AppColors.emerald),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Visual Progress Charts Representation
          Container(
            padding: const EdgeInsets.all(18),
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
                      'مؤشرات الأداء التراكمي ونسب الإنجاز حسب المشروع',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const Icon(Icons.show_chart_rounded, color: AppColors.primary),
                  ],
                ),
                const SizedBox(height: 16),
                _buildProjectKpiBar('مشروع أبراج النرجس (MTI-2026-01)', 0.88, '88% مكتمل', AppColors.primary),
                const SizedBox(height: 14),
                _buildProjectKpiBar('مشروع مول العاصمة الطبي (MTI-2026-02)', 0.74, '74% مكتمل', AppColors.secondary),
                const SizedBox(height: 14),
                _buildProjectKpiBar('مشروع مجمع الواحة الإنشائي (MTI-2026-03)', 0.92, '92% مكتمل', AppColors.emerald),
                const SizedBox(height: 14),
                _buildProjectKpiBar('مشروع محطة معالجة المياه (MTI-2026-04)', 0.45, '45% في مرحلة الأساسات', AppColors.purple),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectKpiBar(String name, double progress, String note, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(name, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12)),
            Text(note, style: GoogleFonts.cairo(fontSize: 11, color: color, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: AppColors.cardBorder,
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}

