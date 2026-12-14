import '../../../core/widgets/corporate_glass_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/storage/storage_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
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
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _loadUserInfo();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _promptBiometric();
    });
  }

  Future<void> _loadUserInfo() async {
    final userMap = await _storage.getUser();
    final name =
        (await _storage.getBiometricUserName()) ??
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
        // User cancelled or biometric failed; keep screen ready for retry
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
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: CorporateGlassBackground(
          logoOpacity: 0.28,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.cardBorder,
                        width: 1,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.cardEdge,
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // MTI Brand Logo
                        Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.lightBorder,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.royalBlue.withValues(
                                  alpha: 0.12,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.asset(
                              AppAssets.logoWithSlogan,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Security Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.royalBlue50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.royalBlue.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.shield_rounded,
                                size: 16,
                                color: AppColors.royalBlue,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'قفل الأمان البيومتري',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.royalBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Engineer Name Greeting
                        Text(
                          'مرحباً، $_engineerName',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: AppColors.lightTextMain,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'منظومة المشروعات مؤمنة بالبصمة لحماية بيانات الموقع والأسعار',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.lightTextSub,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Pulsing Biometric Button
                        ScaleTransition(
                          scale: _pulseAnimation,
                          child: GestureDetector(
                            onTap: _promptBiometric,
                            child: Container(
                              width: 104,
                              height: 104,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.royalBlue,
                                    Color(0xFF2563EB),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                border: Border.all(
                                  color: const Color(0xFFDBEAFE),
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.royalBlue.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 28,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Icon(
                                _biometricIcon,
                                size: 52,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'المس المستشعر لتأكيد $_biometricLabel',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.lightTextSub,
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Open App Primary Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.royalBlue,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shadowColor: AppColors.royalBlue.withValues(
                                alpha: 0.35,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(_biometricIcon, size: 22),
                            label: Text(
                              'فتح التطبيق بـ $_biometricLabel',
                              style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            onPressed: _promptBiometric,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Logout / Fallback option
                        TextButton.icon(
                          icon: const Icon(
                            Icons.logout_rounded,
                            size: 16,
                            color: AppColors.lightDanger,
                          ),
                          label: Text(
                            'تسجيل الخروج أو استخدام كلمة المرور',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: AppColors.lightDanger,
                              fontWeight: FontWeight.w700,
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
        ),
      ),
    );
  }
}
