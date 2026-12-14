import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import 'app_help_registry.dart';
import 'help_models.dart';

/// نافذة سفلية أنيقة تعرض شرحاً تفاعلياً وخطوات الاستخدام لأي ميزة في التطبيق مع زر للانتقال المباشر
class AppHelpBottomSheet extends StatelessWidget {
  final HelpTopic topic;

  const AppHelpBottomSheet({super.key, required this.topic});

  static Future<void> show(BuildContext context, HelpTopic topic) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AppHelpBottomSheet(topic: topic),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = topic.accentColor ?? AppColors.primary;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: 0.3)),
                  ),
                  child: Icon(topic.icon, color: accent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        topic.title,
                        style: GoogleFonts.cairo(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        topic.subtitle,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textMuted,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.cardBorder),

          // Scrollable Content
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Overview / Description card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Text(
                      topic.description,
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        height: 1.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),

                  // Steps section
                  if (topic.steps.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(
                          Icons.format_list_numbered_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'طريقة الاستخدام خطوة بخطوة:',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...topic.steps.asMap().entries.map((entry) {
                      final index = entry.key + 1;
                      final stepText = entry.value;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              margin: const EdgeInsets.only(top: 2),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  '$index',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                stepText,
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  height: 1.45,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],

                  // Pro Tip Callout
                  if (topic.tip != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_rounded,
                            color: accent,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'توجيه هندسي ميداني:',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: accent,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  topic.tip!,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    height: 1.4,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Bottom Actions
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
            child:
                topic.hasNavigationTarget
                    ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor:
                                  accent == AppColors.primary
                                      ? Colors.black87
                                      : Colors.white,
                              elevation: 2,
                              shadowColor: accent.withValues(alpha: 0.4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => topic.navigateToTarget(context),
                            icon: const Icon(
                              Icons.arrow_outward_rounded,
                              size: 20,
                            ),
                            label: Text(
                              topic.actionButtonLabel ??
                                  'الانتقال إلى ${topic.targetName ?? topic.title} ➔',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 38,
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              'إغلاق الشرح والبقاء هنا',
                              style: GoogleFonts.cairo(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                    : SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor:
                              accent == AppColors.primary
                                  ? Colors.black87
                                  : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'فهمت ذلك، ابدأ الآن',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
          ),
        ],
      ),
    );
  }
}

/// زر مساعدة سياقي موضعية `(?)` صغير يوضع بجانب أي عنوان أو حقل
class HelpIconButton extends StatelessWidget {
  final String topicId;
  final double size;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final String? tooltip;

  const HelpIconButton({
    super.key,
    required this.topicId,
    this.size = 18,
    this.color,
    this.padding = const EdgeInsets.all(4),
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? 'شرح الاستخدام',
      child: InkWell(
        onTap: () => AppHelpRegistry.showHelp(context, topicId),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: padding,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: (color ?? AppColors.primary).withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: (color ?? AppColors.primary).withValues(alpha: 0.35),
                width: 1,
              ),
            ),
            child: Icon(
              Icons.help_outline_rounded,
              size: size,
              color: color ?? AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// زر مساعدة لشريط الصفحة العلوي (AppBar Action)
class HelpAppBarAction extends StatelessWidget {
  final String topicId;
  final String tooltip;
  final Color? color;

  const HelpAppBarAction({
    super.key,
    required this.topicId,
    this.tooltip = 'دليل استخدام الشاشة',
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.cardBorder, width: 1),
          ),
          child: InkWell(
            onTap: () => AppHelpRegistry.showHelp(context, topicId),
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Icon(
                  Icons.help_outline_rounded,
                  color: color ?? AppColors.textPrimary,
                  size: 21,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
