import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../logic/auth_cubit.dart';
import '../logic/auth_state.dart';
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

  void _fillCredentials(String email, String password) {
    setState(() {
      _emailController.text = email;
      _passwordController.text = password;
    });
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
            child: Image.asset(
              AppAssets.blueprintNight,
              fit: BoxFit.cover,
            ),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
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
                                const Icon(Icons.error_outline,
                                    color: Colors.white),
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
                                border:
                                    Border.all(color: AppColors.cardBorder),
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
                                        avatar: const Icon(Icons.person,
                                            size: 16, color: AppColors.primary),
                                        label: Text(
                                          'مهندس موقع',
                                          style: GoogleFonts.cairo(fontSize: 12),
                                        ),
                                        backgroundColor: AppColors.card,
                                        side: BorderSide(
                                          color: _emailController.text ==
                                                  'engineer@mti.com'
                                              ? AppColors.primary
                                              : AppColors.cardBorder,
                                        ),
                                        onPressed: () => _fillCredentials(
                                          'engineer@mti.com',
                                          'Engineer@MTI2026!',
                                        ),
                                      ),
                                      ActionChip(
                                        avatar: const Icon(
                                            Icons.business_center,
                                            size: 16,
                                            color: AppColors.secondary),
                                        label: Text(
                                          'مدير مشروع',
                                          style: GoogleFonts.cairo(fontSize: 12),
                                        ),
                                        backgroundColor: AppColors.card,
                                        side: BorderSide(
                                          color: _emailController.text ==
                                                  'pm@mti.com'
                                              ? AppColors.secondary
                                              : AppColors.cardBorder,
                                        ),
                                        onPressed: () => _fillCredentials(
                                          'pm@mti.com',
                                          'Pm@MTI2026!',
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
                                hintText: 'engineer@mti.com أو +2010... أو اسم المستخدم',
                                prefixIcon: Icon(Icons.email_outlined,
                                    color: AppColors.textMuted),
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
                                prefixIcon: const Icon(Icons.lock_outline,
                                    color: AppColors.textMuted),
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
                                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 14, color: AppColors.emerald),
                                label: Text(
                                  'نسيت كلمة المرور؟ (رمز التحقق للهاتف)',
                                  style: GoogleFonts.cairo(fontSize: 12, color: AppColors.emerald, fontWeight: FontWeight.bold),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const ForgotPasswordOtpScreen()),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Login Button
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: isLoading
                                    ? null
                                    : () {
                                        final email =
                                            _emailController.text.trim();
                                        final password =
                                            _passwordController.text.trim();
                                        if (email.isNotEmpty &&
                                            password.isNotEmpty) {
                                          context
                                              .read<AuthCubit>()
                                              .login(email, password);
                                        }
                                      },
                                child: isLoading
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
                            const SizedBox(height: 18),

                            // Secure Footnote
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.shield_outlined,
                                    size: 15, color: AppColors.textMuted),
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
