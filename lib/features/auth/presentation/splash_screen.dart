import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/widgets/mti_ui_kit.dart';

/// Modern executive MTI Splash Screen with smooth brand reveal & subtle glow.
class MtiSplashScreen extends StatefulWidget {
  const MtiSplashScreen({super.key});

  @override
  State<MtiSplashScreen> createState() => _MtiSplashScreenState();
}

class _MtiSplashScreenState extends State<MtiSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;
  late final Animation<double> _slideUp;
  late final Animation<double> _barProgress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _fadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _scaleIn = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.60, curve: Curves.easeOutCubic),
      ),
    );
    _slideUp = Tween<double>(begin: 14.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.18, 0.70, curve: Curves.easeOutCubic),
      ),
    );
    _barProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 1.0, curve: Curves.easeInOutCubic),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E1320),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Deep MTI Executive Navy Gradient
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0A1020),
                  Color(0xFF0E1320),
                  Color(0xFF131D35),
                ],
              ),
            ),
          ),

          // 2. Subtle MTI Company Building Silhouette Watermark
          Positioned.fill(
            child: IgnorePointer(
              child: Image.asset(
                AppAssets.buildingExterior,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                opacity: const AlwaysStoppedAnimation<double>(0.08),
                cacheWidth: 720,
              ),
            ),
          ),

          // 3. Soft Ambient Blue Glow behind Logo
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF1F4FD8).withValues(alpha: 0.24),
                    const Color(0xFFE5242A).withValues(alpha: 0.06),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),

          // 4. Main Brand Centerpiece + Progress Bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return Opacity(
                        opacity: _fadeIn.value,
                        child: Transform.scale(
                          scale: _scaleIn.value,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                  vertical: 22,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF171E2F)
                                      .withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: const Color(0xFF2A3550),
                                    width: 1.2,
                                  ),
                                ),
                                child: const MtiBrandLogo(
                                  scale: 1.02,
                                  showSubtitle: true,
                                ),
                              ),
                              const SizedBox(height: 22),
                              Transform.translate(
                                offset: Offset(0, _slideUp.value),
                                child: Text(
                                  'منظومة المشروعات والعمليات الهندسية',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.cairo(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFA9B4CC),
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const Spacer(flex: 3),

                  // 5. Sleek Animated Accent Bar + Footer
                  AnimatedBuilder(
                    animation: _barProgress,
                    builder: (context, _) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 148,
                            height: 3.5,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: Stack(
                                children: [
                                  Container(color: const Color(0xFF222D45)),
                                  FractionallySizedBox(
                                    widthFactor:
                                        _barProgress.value.clamp(0.08, 1.0),
                                    child: Container(
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Color(0xFF1EA1E5),
                                            Color(0xFF1F4FD8),
                                            Color(0xFFE5242A),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'MTI Holding • Field ERP',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF6B7894),
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
