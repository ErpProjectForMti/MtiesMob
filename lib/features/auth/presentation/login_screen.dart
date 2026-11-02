import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/storage/storage_service.dart';
import '../../../core/theme/app_colors.dart';
import '../logic/auth_cubit.dart';
import '../logic/auth_state.dart';
import '../services/biometric_auth_service.dart';
import 'forgot_password_otp_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  bool _canUseBiometrics = false;
  String _biometricLabel = 'بصمة الإصبع / Face ID';
  IconData _biometricIcon = Icons.fingerprint_rounded;
  String? _biometricUserName;

  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
  }

  Future<void> _checkBiometricAvailability() async {
    final canUse = await BiometricAuthService().canShowBiometricLogin();
    if (canUse && mounted) {
      final label = await BiometricAuthService().getBiometricLabel();
      final icon = await BiometricAuthService().getBiometricIcon();
      final userMap = await StorageService().getUser();
      final user = (await StorageService().getBiometricUserName()) ??
          userMap?['fullName'] ??
          userMap?['firstName'];
      if (mounted) {
        setState(() {
          _canUseBiometrics = true;
          _biometricLabel = label;
          _biometricIcon = icon;
          _biometricUserName = user;
        });
      }
    }
  }

  void _fillCredentials(String email, String password, [String? roleLabel]) {
    setState(() {
      _emailController.text = email;
      _passwordController.text = password;
    });
    if (roleLabel != null && mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم إدراج بيانات حساب: $roleLabel ($email)'),
          backgroundColor: AppColors.secondary,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 700;

    return Scaffold(
      body: Stack(
        children: [
          // Background 1: High-Tech Blueprint Image
          Positioned.fill(
            child: Image.asset(AppAssets.blueprintNight, fit: BoxFit.cover),
          ),

          // Background 2: Dark Engineering Gradient Overlay for readability
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.background.withValues(alpha: 0.88),
                    AppColors.background.withValues(alpha: 0.95),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          // Main Content Form
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isDesktop ? 480 : double.infinity,
                  ),
                  child: BlocConsumer<AuthCubit, AuthState>(
                    listener: (context, state) {
                      if (state is AuthError) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 10),
                                Expanded(child: Text(state.message)),
                              ],
                            ),
                            backgroundColor: AppColors.rose,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        );
                      }
                    },
                    builder: (context, state) {
                      final isLoading = state is AuthLoading;

                      return Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.card.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: AppColors.cardBorder.withValues(alpha: 0.8),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.45),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Official MTI Brand Logo with Slogan Banner
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: AppColors.cardBorder,
                                    width: 1.5,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Image.asset(
                                  AppAssets.logoWithSlogan,
                                  height: 105,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Subtitle
                            Text(
                              'منظومة إدارة المشروعات والمواقع الميدانية',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Quick Role Selector Chips
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'الحسابات السريعة للاختبار:',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.person,
                                          size: 16,
                                          color: AppColors.primary,
                                        ),
                                        label: Text(
                                          'مهندس موقع',
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                          ),
                                        ),
                                        backgroundColor: AppColors.card,
                                        side: BorderSide(
                                          color:
                                              _emailController.text ==
                                                      'engineer@mti.com'
                                                  ? AppColors.primary
                                                  : AppColors.cardBorder,
                                        ),
                                        onPressed:
                                            () => _fillCredentials(
                                              'engineer@mti.com',
                                              'Engineer@MTI2026!',
                                              'مهندس موقع',
                                            ),
                                      ),
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.business_center,
                                          size: 16,
                                          color: AppColors.secondary,
                                        ),
                                        label: Text(
                                          'مدير مشروع',
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                          ),
                                        ),
                                        backgroundColor: AppColors.card,
                                        side: BorderSide(
                                          color:
                                              _emailController.text ==
                                                      'pm@mti.com'
                                                  ? AppColors.secondary
                                                  : AppColors.cardBorder,
                                        ),
                                        onPressed:
                                            () => _fillCredentials(
                                              'pm@mti.com',
                                              'Pm@MTI2026!',
                                              'مدير مشروع',
                                            ),
                                      ),
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.admin_panel_settings_rounded,
                                          size: 16,
                                          color: AppColors.emerald,
                                        ),
                                        label: Text(
                                          'إدارة النظام',
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                          ),
                                        ),
                                        backgroundColor: AppColors.card,
                                        side: BorderSide(
                                          color:
                                              _emailController.text ==
                                                      'admin@mti.com'
                                                  ? AppColors.emerald
                                                  : AppColors.cardBorder,
                                        ),
                                        onPressed:
                                            () => _fillCredentials(
                                              'admin@mti.com',
                                              'Admin@MTI2026!',
                                              'إدارة النظام',
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Multi-Identifier Field (Section 10.1)
                            Text(
                              'البريد الإلكتروني / اسم المستخدم / رقم الهاتف',
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.text,
                              decoration: const InputDecoration(
                                hintText:
                                    'engineer@mti.com أو +2010... أو اسم المستخدم',
                                prefixIcon: Icon(
                                  Icons.email_outlined,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Password Field
                            Text(
                              'كلمة المرور',
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                hintText: '••••••••',
                                prefixIcon: const Icon(
                                  Icons.lock_outline,
                                  color: AppColors.textMuted,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppColors.textMuted,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Akedly Shield Multi-Channel OTP Forgot Password
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                icon: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 14,
                                  color: AppColors.emerald,
                                ),
                                label: Text(
                                  'نسيت كلمة المرور؟ (رمز التحقق للهاتف)',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    color: AppColors.emerald,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (_) =>
                                              const ForgotPasswordOtpScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Login Button
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed:
                                    isLoading
                                        ? null
                                        : () {
                                          final email =
                                              _emailController.text.trim();
                                          final password =
                                              _passwordController.text.trim();
                                          if (email.isEmpty) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).hideCurrentSnackBar();
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .warning_amber_rounded,
                                                      color: Colors.white,
                                                    ),
                                                    const SizedBox(width: 10),
                                                    Text(
                                                      'يرجى إدخال اسم المستخدم أو البريد الإلكتروني',
                                                      style: GoogleFonts.cairo(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                backgroundColor: AppColors.rose,
                                                behavior:
                                                    SnackBarBehavior.floating,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                              ),
                                            );
                                            return;
                                          }
                                          if (password.isEmpty) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).hideCurrentSnackBar();
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .warning_amber_rounded,
                                                      color: Colors.white,
                                                    ),
                                                    const SizedBox(width: 10),
                                                    Text(
                                                      'يرجى إدخال كلمة المرور',
                                                      style: GoogleFonts.cairo(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                backgroundColor: AppColors.rose,
                                                behavior:
                                                    SnackBarBehavior.floating,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                              ),
                                            );
                                            return;
                                          }
                                          context.read<AuthCubit>().login(
                                            email,
                                            password,
                                          );
                                        },
                                child:
                                    isLoading
                                        ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: Colors.black87,
                                          ),
                                        )
                                        : Text(
                                          'تسجيل الدخول',
                                          style: GoogleFonts.cairo(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                              ),
                            ),

                            // Biometric Login Button (Appears only when hardware supported, enrolled, and credentials exist)
                            if (_canUseBiometrics) ...[
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: AppColors.cardBorder.withValues(
                                        alpha: 0.8,
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    child: Text(
                                      'أو الدخول السريع',
                                      style: GoogleFonts.cairo(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: AppColors.cardBorder.withValues(
                                        alpha: 0.8,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 52,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    backgroundColor: AppColors.primary
                                        .withValues(alpha: 0.08),
                                    side: const BorderSide(
                                      color: AppColors.primary,
                                      width: 1.5,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: Icon(
                                    _biometricIcon,
                                    size: 24,
                                    color: AppColors.primary,
                                  ),
                                  label: Text(
                                    '🔐 تسجيل الدخول بـ $_biometricLabel',
                                    style: GoogleFonts.cairo(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  onPressed:
                                      isLoading
                                          ? null
                                          : () =>
                                              context
                                                  .read<AuthCubit>()
                                                  .loginWithBiometrics(),
                                ),
                              ),
                              if (_biometricUserName != null &&
                                  _biometricUserName!.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'الجهاز مسجل لحساب: $_biometricUserName',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: AppColors.emerald,
                                  ),
                                ),
                              ],
                            ],
                            const SizedBox(height: 18),

                            // Secure Footnote
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.shield_outlined,
                                  size: 15,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'خادم الإنتاج مشفر ومحمي ببروتوكول SSL/TLS 1.3',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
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
