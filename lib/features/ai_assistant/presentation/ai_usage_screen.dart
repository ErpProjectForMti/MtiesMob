import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../data/ai_models.dart';
import '../data/ai_repository.dart';

class AiUsageScreen extends StatefulWidget {
  const AiUsageScreen({super.key});

  @override
  State<AiUsageScreen> createState() => _AiUsageScreenState();
}

class _AiUsageScreenState extends State<AiUsageScreen> {
  final AiRepository _repository = AiRepository();
  AiQuotaUsageModel? _usage;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchUsage();
  }

  Future<void> _fetchUsage() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _repository.getQuotaUsage();
      if (mounted) {
        setState(() {
          _usage = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'تعذر تحميل بيانات الاستهلاك: $e';
          _isLoading = false;
        });
      }
    }
  }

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
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 64,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          title: Text(
            'استهلاك وحصص الذكاء الاصطناعي',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              fontSize: 18,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(
                Icons.refresh_rounded,
                color: AppColors.textPrimary,
              ),
              tooltip: 'تحديث البيانات',
              onPressed: _fetchUsage,
            ),
          ],
        ),
        body: CorporateGlassBackground(
          child:
              _isLoading
                  ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.royalBlue,
                    ),
                  )
                  : _error != null
                  ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.rose,
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cairo(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _fetchUsage,
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(
                              'إعادة المحاولة',
                              style: GoogleFonts.cairo(),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _fetchUsage,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _buildHeaderBanner(),
                        const SizedBox(height: 16),
                        _buildUsageCard(
                          title: 'الحصة اليومية (Daily Quota)',
                          icon: Icons.today_rounded,
                          accentColor: AppColors.primary,
                          totalUsed:
                              _usage?.dailyTokensUsed ??
                              _usage?.dailyTotalTokens ??
                              0,
                          limit: _usage?.dailyTokenLimit ?? 50000,
                          remaining: _usage?.dailyTokensRemaining ?? 0,
                          inputTokens: _usage?.dailyInputTokens ?? 0,
                          outputTokens: _usage?.dailyOutputTokens ?? 0,
                          resetTime: _usage?.dailyResetTime,
                          resetHoursRemaining:
                              _usage?.dailyResetHoursRemaining.toInt(),
                          resetLabel: 'إعادة ضبط الحصة اليومية:',
                        ),
                        const SizedBox(height: 16),
                        _buildUsageCard(
                          title: 'الحصة الشهرية (Monthly Quota)',
                          icon: Icons.calendar_month_rounded,
                          accentColor: AppColors.secondary,
                          totalUsed:
                              _usage?.monthlyTokensUsed ??
                              _usage?.monthlyTotalTokens ??
                              0,
                          limit: _usage?.monthlyTokenLimit ?? 1000000,
                          remaining: _usage?.monthlyTokensRemaining ?? 0,
                          inputTokens: _usage?.monthlyInputTokens ?? 0,
                          outputTokens: _usage?.monthlyOutputTokens ?? 0,
                          resetTime: _usage?.monthlyResetTime,
                          resetDaysRemaining: _usage?.monthlyResetDaysRemaining,
                          resetLabel: 'بداية دورة الاستهلاك القادمة:',
                        ),
                        const SizedBox(height: 16),
                        _buildGovernanceCard(),
                      ],
                    ),
                  ),
        ),
      ),
    );
  }

  Widget _buildHeaderBanner() {
    final isUnlimited = _usage?.isUnlimited == true;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isUnlimited
                  ? AppColors.emerald.withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.95),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color:
                  isUnlimited
                      ? AppColors.emerald.withValues(alpha: 0.15)
                      : AppColors.royalBlue.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isUnlimited
                  ? Icons.verified_user_rounded
                  : Icons.analytics_rounded,
              color: isUnlimited ? AppColors.emerald : AppColors.royalBlue,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'الحصص والاستهلاك الهندسي الميداني',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (isUnlimited)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emerald.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.emerald.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          'VIP / Admin 👑',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            color: AppColors.emerald,
                            fontSize: 10,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  isUnlimited
                      ? 'حسابك مصنف بصلاحيات غير محدودة (VIP / Admin) بدون أي قيود استهلاك على عدد التوكنز اليومية أو الشهرية.'
                      : 'الخدمة مجانية تماماً للمهندسين وتعتمد على الحصص اليومية والشهرية (Token Quotas) لضمان جودة الأداء الميداني.',
                  style: GoogleFonts.cairo(
                    color: const Color(0xFF334155),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsageCard({
    required String title,
    required IconData icon,
    required Color accentColor,
    required int totalUsed,
    required int limit,
    required int remaining,
    required int inputTokens,
    required int outputTokens,
    DateTime? resetTime,
    int? resetHoursRemaining,
    int? resetDaysRemaining,
    required String resetLabel,
  }) {
    final isUnlimited = _usage?.isUnlimited == true;
    final ratio =
        isUnlimited
            ? 0.0
            : (limit > 0 ? (totalUsed / limit).clamp(0.0, 1.0) : 0.0);
    final percent = (ratio * 100).toStringAsFixed(1);
    final numberFmt = NumberFormat('#,###');

    Color progressColor = accentColor;
    if (isUnlimited) {
      progressColor = AppColors.emerald;
    } else if (ratio >= 0.9) {
      progressColor = AppColors.rose;
    } else if (ratio >= 0.75) {
      progressColor = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: progressColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: progressColor.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  isUnlimited ? 'غير محدود 👑' : '$percent% مستهلك',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color: progressColor,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 10,
              backgroundColor: AppColors.inputBackground,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'المستهلك: ${numberFmt.format(totalUsed)} توكن',
                style: GoogleFonts.cairo(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                isUnlimited
                    ? 'المتبقي: غير محدود ♾️'
                    : 'المتبقي: ${numberFmt.format(remaining)} توكن',
                style: GoogleFonts.cairo(
                  color: progressColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              isUnlimited
                  ? 'الحد الأقصى: غير محدود (حساب مميز)'
                  : 'الحد الأقصى: ${numberFmt.format(limit)} توكن',
              style: GoogleFonts.cairo(
                color: AppColors.textMuted,
                fontSize: 11,
              ),
            ),
          ),
          Divider(height: 24, color: Colors.grey.withValues(alpha: 0.2)),
          Row(
            children: [
              Expanded(
                child: _buildTokenMiniStat(
                  'توكنز الاستفسار (Prompt)',
                  numberFmt.format(inputTokens),
                  Icons.arrow_downward_rounded,
                  AppColors.teal,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTokenMiniStat(
                  'توكنز الردود (Reply)',
                  numberFmt.format(outputTokens),
                  Icons.arrow_upward_rounded,
                  AppColors.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  color: AppColors.textMuted,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    resetLabel,
                    style: GoogleFonts.cairo(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  resetHoursRemaining != null
                      ? 'خلال $resetHoursRemaining ساعة'
                      : resetDaysRemaining != null
                      ? 'خلال $resetDaysRemaining يوم'
                      : resetTime != null
                      ? DateFormat('yyyy/MM/dd - hh:mm a').format(resetTime)
                      : 'قريباً',
                  style: GoogleFonts.cairo(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTokenMiniStat(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.cairo(
                    color: AppColors.textMuted,
                    fontSize: 10,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  value,
                  style: GoogleFonts.cairo(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGovernanceCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.security_rounded,
                color: AppColors.emerald,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'حوكمة الحصص وسرية البيانات الهندسية',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '• استخدام المساعد الذكي مخصص لمهام ومشاريع شركة MTI الهندسية دون أي قيود مالية على المهندسين أو الفنيين.\n'
            '• جميع الحصص (50,000 توكن يومياً و 1,000,000 توكن شهرياً) تتجدد تلقائياً وبشكل دوري ومجاني بالكامل.\n'
            '• الاستفسارات والملفات المرفقة تُعالج مشفرة ولا يتم تخزين مفاتيح سرية على الهاتف المحمول.\n'
            '• يتم تحديث الحصص تلقائياً عبر الخادم لتوزيع الموارد بعدالة وسلاسة على كافة المواقع الميدانية.',
            style: GoogleFonts.cairo(
              color: const Color(0xFF334155),
              fontSize: 11,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
