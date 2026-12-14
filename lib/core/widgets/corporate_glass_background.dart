import 'package:flutter/material.dart';
import '../constants/app_assets.dart';
import '../theme/app_colors.dart';

/// MTI Corporate Background with the company building exterior image.
/// Uses [RepaintBoundary] + `cacheWidth: 1080` so the feathered backdrop is
/// cached once on the GPU for 60fps scrolling in both Light and Dark modes.
class CorporateGlassBackground extends StatelessWidget {
  final Widget child;
  final bool showFactoryBackground;
  final double factoryOpacity;

  const CorporateGlassBackground({
    super.key,
    required this.child,
    this.showFactoryBackground = true,
    this.factoryOpacity = 0.38,
    bool? showLogo,
    double? logoOpacity,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveOpacity =
        AppColors.isDark
            ? (factoryOpacity * 0.42).clamp(0.12, 0.28)
            : factoryOpacity.clamp(0.0, 0.70);

    return Stack(
      children: [
        // Layer 1: Base theme canvas (#F2F4F9 Light / #0E1320 Dark)
        Positioned.fill(child: ColoredBox(color: AppColors.background)),

        // Layer 2: Centered MTI Company Building Backdrop (GPU-cached via RepaintBoundary)
        if (showFactoryBackground && effectiveOpacity > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: Opacity(
                      opacity: effectiveOpacity,
                      child: ShaderMask(
                        shaderCallback: (rect) {
                          return const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black,
                              Colors.black,
                              Colors.transparent,
                            ],
                            stops: [0.0, 0.12, 0.88, 1.0],
                          ).createShader(rect);
                        },
                        blendMode: BlendMode.dstIn,
                        child: Image.asset(
                          AppAssets.buildingExterior,
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.center,
                          cacheWidth: 1080,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Layer 3: Screen Content
        Positioned.fill(child: child),
      ],
    );
  }
}
