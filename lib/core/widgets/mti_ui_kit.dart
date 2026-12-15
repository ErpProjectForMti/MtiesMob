import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../../features/home/presentation/main_navigation_screen.dart';

/// Crisp Swiss-style flat card with 1px hairline border and subtle elevation.
class MtiCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double radius;

  const MtiCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.onTap,
    this.color,
    this.borderColor,
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? AppColors.cardBorder,
          width: 1,
        ),
        boxShadow:
            AppColors.isDark
                ? const []
                : const [
                  BoxShadow(
                    color: AppColors.lightCardEdge,
                    blurRadius: 0,
                    offset: Offset(0, 2),
                  ),
                  BoxShadow(
                    color: Color(0x10101828),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        child:
            onTap != null
                ? InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(radius),
                  child: Padding(padding: padding, child: child),
                )
                : Padding(padding: padding, child: child),
      ),
    );
    return content;
  }
}

/// Executive KPI tile matching the approved MTI 2x2 Dashboard grid mockup.
class MtiKpiTile extends StatelessWidget {
  final String label;
  final String value;
  final String? unit;
  final IconData icon;
  final Color iconColor;
  final VoidCallback? onTap;

  const MtiKpiTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.unit,
    this.iconColor = AppColors.primary,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MtiCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_left_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (unit != null && unit!.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(
                  unit!,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// High-contrast semantic pill badge (Emerald / Amber / Crimson / Blue).
class MtiStatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const MtiStatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        AppColors.isDark
            ? (color == AppColors.primary
                ? AppColors.darkPrimaryText
                : color == AppColors.accent
                ? AppColors.darkAccentText
                : color)
            : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: effectiveColor.withValues(alpha: AppColors.isDark ? 0.16 : 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: effectiveColor.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: effectiveColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: effectiveColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Section header with optional trailing action button.
class MtiSectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const MtiSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: const Size(44, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel!,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Standard Empty State (UI State #3).
class MtiEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const MtiEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Icon(icon, size: 26, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Standard Error State with Retry (UI State #4).
class MtiErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const MtiErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.roseSoft,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.rose.withValues(alpha: 0.3)),
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 28,
                color: AppColors.rose,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clean placeholder skeleton card (UI State #2 — zero heavy shimmer jank).
class MtiSkeletonCard extends StatelessWidget {
  final double height;

  const MtiSkeletonCard({super.key, this.height = 88});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 12,
            width: 140,
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 10,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ],
      ),
    );
  }
}

/// Minimalist geometric vector MTI Brand Logo matching the approved Login mockup:
/// Crimson M + Electric Blue T + Crimson i (with Blue geometric dot) + white wordmark.
class MtiBrandLogo extends StatelessWidget {
  final double scale;
  final bool showSubtitle;

  const MtiBrandLogo({
    super.key,
    this.scale = 1.0,
    this.showSubtitle = true,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(146 * scale, 64 * scale),
            painter: _MtiGeometricMarkPainter(),
          ),
          if (showSubtitle) ...[
            SizedBox(height: 14 * scale),
            Text(
              'MTI Engineering Solutions',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 16.5 * scale,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MtiGeometricMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final redPaint =
        Paint()
          ..color = const Color(0xFFE5242A)
          ..style = PaintingStyle.fill
          ..isAntiAlias = true;

    final bluePaint =
        Paint()
          ..color = const Color(0xFF1EA1E5)
          ..style = PaintingStyle.fill
          ..isAntiAlias = true;

    // 1. Interlocking Crimson Red "M" (left leg + inner V + upper-right chevron blade)
    final mRedPath =
        Path()
          ..moveTo(w * 0.00, h * 0.02)
          ..lineTo(w * 0.235, h * 0.44)
          ..lineTo(w * 0.31, h * 0.31)
          ..lineTo(w * 0.47, h * 0.31)
          ..lineTo(w * 0.235, h * 0.72)
          ..lineTo(w * 0.118, h * 0.50)
          ..lineTo(w * 0.118, h * 1.00)
          ..lineTo(w * 0.00, h * 1.00)
          ..close();
    canvas.drawPath(mRedPath, redPaint);

    // 2. Electric Blue right leg of "M" (diagonal bevel parallel to the red blade)
    final mBlueLeg =
        Path()
          ..moveTo(w * 0.365, h * 0.62)
          ..lineTo(w * 0.482, h * 0.41)
          ..lineTo(w * 0.482, h * 1.00)
          ..lineTo(w * 0.365, h * 1.00)
          ..close();
    canvas.drawPath(mBlueLeg, bluePaint);

    // 3. Electric Blue "T" (diagonal-beveled left bar interlocking above M + vertical stem)
    final tPath =
        Path()
          ..moveTo(w * 0.47, h * 0.02)
          ..lineTo(w * 0.84, h * 0.02)
          ..lineTo(w * 0.84, h * 0.235)
          ..lineTo(w * 0.725, h * 0.235)
          ..lineTo(w * 0.725, h * 1.00)
          ..lineTo(w * 0.605, h * 1.00)
          ..lineTo(w * 0.605, h * 0.235)
          ..lineTo(w * 0.345, h * 0.235)
          ..close();
    canvas.drawPath(tPath, bluePaint);

    // 4. Crimson Red square dot of "i"
    canvas.drawRect(
      Rect.fromLTWH(w * 0.875, h * 0.02, w * 0.125, h * 0.215),
      redPaint,
    );

    // 5. Electric Blue beveled stem of "i"
    final iStem =
        Path()
          ..moveTo(w * 0.875, h * 0.47)
          ..lineTo(w * 1.00, h * 0.30)
          ..lineTo(w * 1.00, h * 1.00)
          ..lineTo(w * 0.875, h * 1.00)
          ..close();
    canvas.drawPath(iStem, bluePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Square 38x38 bordered icon button matching NewMockup Section 3.1.
class MtiHeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? iconColor;
  final Widget? child;

  const MtiHeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconColor,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: tooltip,
      button: true,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: AppColors.cardBorder, width: 1),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 38,
              height: 38,
              child: Center(
                child:
                    child ??
                    Icon(
                      icon,
                      size: 19,
                      color: iconColor ?? AppColors.textPrimary,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Unified back button for all screens (pops pushed routes, or returns to Home tab).
class MtiBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String tooltip;

  const MtiBackButton({
    super.key,
    this.onPressed,
    this.tooltip = 'رجوع',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: MtiHeaderIconButton(
        icon: Icons.arrow_back_rounded,
        tooltip: tooltip,
        onPressed:
            onPressed ??
            () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                MainNavigationScreen.onSwitchTab?.call(0);
              }
            },
      ),
    );
  }
}

/// AppBar title that never truncates with "..." or hides behind action icons.
/// Renders at full size when space allows, and scales smoothly down for long titles.
class MtiAppBarTitle extends StatelessWidget {
  final String title;
  final double fontSize;
  final Color? color;

  const MtiAppBarTitle(
    this.title, {
    super.key,
    this.fontSize = 17.5,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        title,
        maxLines: 1,
        softWrap: false,
        style: GoogleFonts.cairo(
          fontWeight: FontWeight.w800,
          fontSize: fontSize,
          color: color ?? AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Tab item model for [MtiPillTabBar].
class MtiPillTabItem {
  final String label;
  final IconData? icon;

  const MtiPillTabItem({required this.label, this.icon});
}

/// Full-capsule Pill TabBar matching NewMockup Section 3.2:
/// Sits directly on `#F2F4F9`, height 44, inactive = white + 1.5px `#C5CEE0` + `#33405A`,
/// active = solid `#1F4FD8` + white text.
class MtiPillTabBar extends StatelessWidget implements PreferredSizeWidget {
  final TabController controller;
  final List<MtiPillTabItem> items;

  const MtiPillTabBar({
    super.key,
    required this.controller,
    required this.items,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final useEqualWidth =
        items.length <= 2 && items.every((e) => e.label.length <= 18);

    return Container(
      height: 56,
      width: double.infinity,
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
      child: AnimatedBuilder(
        animation: controller.animation ?? controller,
        builder: (context, _) {
          final activeIndex =
              (controller.animation?.value.round() ?? controller.index).clamp(
                0,
                items.length - 1,
              );

          Widget buildPill(int index) {
            final item = items[index];
            final isSelected = activeIndex == index;
            return InkWell(
              onTap: () => controller.animateTo(index),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 90),
                curve: Curves.easeOut,
                height: 44,
                padding: EdgeInsets.symmetric(
                  horizontal: useEqualWidth ? 10 : 16,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.outline,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisSize:
                      useEqualWidth ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (item.icon != null) ...[
                      Icon(
                        item.icon,
                        size: 16,
                        color: isSelected ? Colors.white : AppColors.tabText,
                      ),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w700,
                          color: isSelected ? Colors.white : AppColors.tabText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (useEqualWidth) {
            return Row(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: buildPill(i)),
                ],
              ],
            );
          }

          return ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, index) => buildPill(index),
          );
        },
      ),
    );
  }
}
