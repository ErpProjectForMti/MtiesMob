import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';

class ForgotPasswordOtpScreen extends StatefulWidget {
  const ForgotPasswordOtpScreen({super.key});

  @override
  State<ForgotPasswordOtpScreen> createState() =>
      _ForgotPasswordOtpScreenState();
}

class _ForgotPasswordOtpScreenState extends State<ForgotPasswordOtpScreen> {
  final DioClient _dio = DioClient();

  int _currentStep = 1; // 1: Phone, 2: OTP, 3: New Password
  final _phoneController = TextEditingController(text: '+20');
  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;
  String? _resetToken;

  Timer? _countdownTimer;
  int _secondsRemaining = 600; // 10 minutes per spec

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    setState(() => _secondsRemaining = 600);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        t.cancel();
      }
    });
  }

  String _formatTimer() {
    final m = _secondsRemaining ~/ 60;
    final s = _secondsRemaining % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _normalizePhone(String raw) {
    var p = raw.trim().replaceAll(' ', '').replaceAll('-', '');
    if (p.startsWith('01') && p.length == 11) {
      return '+20${p.substring(1)}';
    } else if (p.startsWith('201') && p.length == 12) {
      return '+$p';
    }
    return p;
  }

  Future<void> _sendOtp() async {
    final phone = _normalizePhone(_phoneController.text);
    if (phone.length < 9) {
      setState(
        () => _errorMessage = 'يرجى إدخال رقم هاتف صحيح بالصيغة الدولية.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _dio.dio.post(
        ApiConstants.forgotPasswordSendOtp,
        data: {
          'Phone': phone,
          'phone': phone,
          'phoneNumber': phone,
          'PhoneNumber': phone,
        },
      );

      final resData = res.data;
      String successMsg =
          'تم إرسال رمز التحقق بنجاح إلى هاتفك المسجل (واتساب أو رسالة نصية SMS) 📲';
      if (resData is Map &&
          resData['data'] is Map &&
          resData['data']['message'] != null) {
        successMsg = resData['data']['message'].toString();
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
          _currentStep = 2;
        });
        _startTimer();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMsg, style: GoogleFonts.cairo()),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    } on DioException catch (e) {
      final resData = e.response?.data;
      String errMsg = 'تعذر إرسال رمز التحقق. تأكد من أن الرقم مسجل وصحيح.';
      if (resData is Map) {
        if (resData['message'] != null &&
            resData['message'].toString().trim().isNotEmpty) {
          errMsg = resData['message'].toString();
        } else if (resData['errors'] is Map) {
          final errs = (resData['errors'] as Map).values
              .map((v) => v is List ? v.join(', ') : v.toString())
              .join('\n');
          if (errs.isNotEmpty) errMsg = errs;
        }
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = errMsg;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errMsg, style: GoogleFonts.cairo()),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'حدث خطأ في الاتصال بالسيرفر. يرجى إعادة المحاولة.';
        });
      }
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpController.text.trim();
    if (code.length < 4) {
      setState(
        () => _errorMessage = 'يرجى إدخال كود التحقق المكون من 6 أرقام.',
      );
      return;
    }

    final phone = _normalizePhone(_phoneController.text);

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _dio.dio.post(
        ApiConstants.verifyOtp,
        data: {
          'Phone': phone,
          'phone': phone,
          'phoneNumber': phone,
          'PhoneNumber': phone,
          'Code': code,
          'code': code,
        },
      );

      final data = res.data;
      if (data is Map &&
          data['data'] is Map &&
          data['data']['resetToken'] != null) {
        _resetToken = data['data']['resetToken'].toString();
      } else if (data is Map && data['resetToken'] != null) {
        _resetToken = data['resetToken'].toString();
      } else {
        _resetToken = 'token_${DateTime.now().millisecondsSinceEpoch}';
      }

      if (mounted) {
        _countdownTimer?.cancel();
        setState(() {
          _isLoading = false;
          _currentStep = 3;
        });
      }
    } on DioException catch (e) {
      final resData = e.response?.data;
      String errMsg = 'كود التحقق غير صحيح أو انتهت صلاحيته.';
      if (resData is Map &&
          resData['message'] != null &&
          resData['message'].toString().trim().isNotEmpty) {
        errMsg = resData['message'].toString();
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = errMsg;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'تعذر التحقق من الكود، يرجى المحاولة مرة أخرى.';
        });
      }
    }
  }

  Future<void> _resetPassword() async {
    final newPass = _newPasswordController.text;
    final confirmPass = _confirmPasswordController.text;

    if (newPass.length < 6) {
      setState(
        () => _errorMessage = 'كلمة المرور يجب أن لا تقل عن 6 أحرف/أرقام.',
      );
      return;
    }
    if (newPass != confirmPass) {
      setState(() => _errorMessage = 'كلمتا المرور غير متطابقتين.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _dio.dio.post(
        ApiConstants.resetPasswordOtp,
        data: {
          'phoneNumber': _phoneController.text.trim(),
          'Phone': _normalizePhone(_phoneController.text),
          'phone': _normalizePhone(_phoneController.text),
          'PhoneNumber': _normalizePhone(_phoneController.text),
          'ResetToken': _resetToken,
          'resetToken': _resetToken,
          'NewPassword': newPass,
          'newPassword': newPass,
        },
      );

      if (mounted) {
        setState(() => _isLoading = false);
        showDialog(
          context: context,
          barrierDismissible: false,
          builder:
              (ctx) => AlertDialog(
                backgroundColor: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.emerald,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تم التعيين بنجاح',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                content: Text(
                  'تم تحديث كلمة المرور الخاصة بحسابك بنجاح. يمكنك الآن تسجيل الدخول بكلمة المرور الجديدة.',
                  style: GoogleFonts.cairo(fontSize: 13),
                ),
                actions: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.black87,
                    ),
                    onPressed: () {
                      Navigator.pop(ctx); // Close dialog
                      Navigator.pop(context); // Return to login
                    },
                    child: Text(
                      'الذهاب لتسجيل الدخول',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'حدث خطأ أثناء تعيين كلمة المرور. يرجى المحاولة مرة أخرى.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'استعادة كلمة المرور',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Icon & WhatsApp Badge
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.emerald.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.chat_rounded,
                    color: AppColors.emerald,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'استعادة كلمة المرور عبر رمز التحقق',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'خدمة التحقق الفوري الآمن المدعومة بمنظومة Akedly Shield المتقدمة',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 24),

              // Step Progress Indicator
              Row(
                children: [
                  _buildStepCircle(1, 'الهاتف'),
                  Expanded(
                    child: Container(
                      height: 2,
                      color:
                          _currentStep >= 2
                              ? AppColors.primary
                              : AppColors.cardBorder,
                    ),
                  ),
                  _buildStepCircle(2, 'رمز التحقق'),
                  Expanded(
                    child: Container(
                      height: 2,
                      color:
                          _currentStep >= 3
                              ? AppColors.primary
                              : AppColors.cardBorder,
                    ),
                  ),
                  _buildStepCircle(3, 'كلمة المرور'),
                ],
              ),
              const SizedBox(height: 28),

              // Error Display
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.rose.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.rose.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.rose,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: GoogleFonts.cairo(
                            color: AppColors.rose,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],

              // STEP 1: Phone Number
              if (_currentStep == 1) ...[
                Text(
                  'رقم الهاتف المعتمد بالحساب',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    hintText: '+201012345678',
                    prefixIcon: Icon(
                      Icons.phone_iphone_rounded,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'سيصلك رمز التحقق عبر هاتفك المسجل (واتساب أو رسالة نصية SMS)',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _isLoading ? null : _sendOtp,
                  child:
                      _isLoading
                          ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black87,
                            ),
                          )
                          : Text(
                            'إرسال رمز التحقق 📲',
                            style: GoogleFonts.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                ),
              ],

              // STEP 2: Enter OTP Code
              if (_currentStep == 2) ...[
                Text(
                  'أدخل كود التحقق (6 أرقام)',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 24,
                    letterSpacing: 8,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    hintText: '000000',
                    counterText: '',
                    prefixIcon: Icon(
                      Icons.lock_clock_rounded,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'صلاحية الكود: ${_formatTimer()}',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: _secondsRemaining <= 0 ? _sendOtp : null,
                      child: Text(
                        'إعادة إرسال الكود',
                        style: GoogleFonts.cairo(fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.emerald,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _isLoading ? null : _verifyOtp,
                  child:
                      _isLoading
                          ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : Text(
                            'التحقق والمتابعة ✓',
                            style: GoogleFonts.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                ),
              ],

              // STEP 3: New Password
              if (_currentStep == 3) ...[
                Text(
                  'كلمة المرور الجديدة',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _newPasswordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    hintText: 'أدخل كلمة مرور قوية',
                    prefixIcon: const Icon(
                      Icons.lock_rounded,
                      color: AppColors.textMuted,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed:
                          () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'تأكيد كلمة المرور الجديدة',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _confirmPasswordController,
                  obscureText: _obscurePassword,
                  decoration: const InputDecoration(
                    hintText: 'أعد كتابة كلمة المرور للتأكيد',
                    prefixIcon: Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _isLoading ? null : _resetPassword,
                  child:
                      _isLoading
                          ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black87,
                            ),
                          )
                          : Text(
                            'حفظ كلمة المرور الجديدة',
                            style: GoogleFonts.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepCircle(int step, String label) {
    final isDone = _currentStep > step;
    final isActive = _currentStep == step;

    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color:
                isDone
                    ? AppColors.emerald
                    : isActive
                    ? AppColors.primary
                    : AppColors.card,
            shape: BoxShape.circle,
            border: Border.all(
              color:
                  isActive || isDone ? AppColors.primary : AppColors.cardBorder,
            ),
          ),
          child: Center(
            child:
                isDone
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text(
                      '$step',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isActive ? Colors.black87 : AppColors.textMuted,
                      ),
                    ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 10,
            color: isActive ? AppColors.primary : AppColors.textMuted,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
