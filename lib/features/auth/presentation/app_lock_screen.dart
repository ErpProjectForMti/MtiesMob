import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/storage/storage_service.dart';
import '../../../core/theme/app_colors.dart';
import '../logic/auth_cubit.dart';
import '../services/app_lock_manager.dart';
import '../services/biometric_auth_service.dart';

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen>
    with SingleTickerProviderStateMixin {
  final StorageService _storage = StorageService();
  final BiometricAuthService _biometricService = BiometricAuthService();

  String _engineerName = 'مهندس الميدان';
  String _biometricLabel = 'بصمة الإصبع';
  IconData _biometricIcon = Icons.fingerprint_rounded;
  bool _isAuthenticating = false;

  late AnimationController _animController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _loadUserInfo();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _promptBiometric();
    });
  }

  Future<void> _loadUserInfo() async {
    final userMap = await _storage.getUser();
    final name = (await _storage.getBiometricUserName()) ??
        userMap?['fullName'] ??
        userMap?['firstName'] ??
        'مهندس الموقع';
    final label = await _biometricService.getBiometricLabel();
    final icon = await _biometricService.getBiometricIcon();

    if (mounted) {
      setState(() {
        _engineerName = name;
        _biometricLabel = label;
        _biometricIcon = icon;
      });
    }
  }

  Future<void> _promptBiometric() async {
    if (_isAuthenticating) return;
    setState(() => _isAuthenticating = true);
    final success = await AppLockManager().unlockWithBiometrics();
    if (mounted) {
      setState(() => _isAuthenticating = false);
      if (!success) {
        // User cancelled or failed -> keep lock screen and show brief message
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background 1: Blueprint Night Image
          Positioned.fill(
            child: Image.asset(
              AppAssets.blueprintNight,
              fit: BoxFit.cover,
            ),
          ),

          // Background 2: Deep Dark Glass Overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.background.withValues(alpha: 0.92),
                    AppColors.background.withValues(alpha: 0.98),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          // Main Lock Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppColors.card.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          blurRadius: 36,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // MTI Logo
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: AppColors.cardBorder,
                                width: 1.2,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Image.asset(
                              AppAssets.logoWithSlogan,
                              height: 75,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Title
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.lock_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'قفل الأمان البيومتري',
                              style: GoogleFonts.cairo(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Engineer Name Greeting
                        Text(
                          'مرحباً، $_engineerName',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'منظومة إدارة المشروعات مؤمنة بالبصمة الحيوية لحماية البيانات الميدانية',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Animated Biometric Icon Button
                        ScaleTransition(
                          scale: _pulseAnimation,
                          child: GestureDetector(
                            onTap: _promptBiometric,
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary.withValues(alpha: 0.12),
                                border: Border.all(
                                  color: AppColors.primary,
                                  width: 2.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.35),
                                    blurRadius: 24,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Icon(
                                _biometricIcon,
                                size: 52,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'المس المستشعر لتأكيد $_biometricLabel',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Unlock Button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.black87,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 4,
                            ),
                            icon: Icon(_biometricIcon, size: 22),
                            label: Text(
                              'فتح التطبيق بـ $_biometricLabel',
                              style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onPressed: _promptBiometric,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Switch Account / Logout Option
                        TextButton.icon(
                          icon: const Icon(
                            Icons.logout_rounded,
                            size: 16,
                            color: AppColors.rose,
                          ),
                          label: Text(
                            'تسجيل الخروج أو استخدام كلمة المرور',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: AppColors.rose,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () async {
                            AppLockManager().unlock();
                            await context.read<AuthCubit>().logout();
                          },
                        ),
                      ],
                    ),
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
