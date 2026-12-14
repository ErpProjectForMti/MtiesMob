import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Clean high-FPS Swiss Minimalist canvas background for all MTI screens.
/// Replaces the heavy ShaderMask + photo + radial-blur stack that caused
/// frame drops and visual clutter on Android field devices.
class CorporateGlassBackground extends StatelessWidget {
  final Widget child;
  final bool showFactoryBackground;
  final double factoryOpacity;

  const CorporateGlassBackground({
    super.key,
    required this.child,
    this.showFactoryBackground = false,
    this.factoryOpacity = 0.0,
    bool? showLogo,
    double? logoOpacity,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: child,
    );
  }
}
