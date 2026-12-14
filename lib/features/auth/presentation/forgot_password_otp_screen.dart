import '../../../core/widgets/corporate_glass_background.dart';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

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
            content: Text(
              successMsg,
              style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
            ),
            backgroundColor: AppColors.lightSuccess,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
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
            content: Text(
              errMsg,
              style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
            ),
            backgroundColor: AppColors.lightDanger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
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
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                title: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.lightSuccess,
                      size: 26,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تم التعيين بنجاح',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: const Color(0xFF0F172A),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                content: Text(
                  'تم تحديث كلمة المرور الخاصة بحسابك بنجاح. يمكنك الآن تسجيل الدخول بكلمة المرور الجديدة.',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF475569),
                    height: 1.5,
                  ),
                ),
                actions: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.royalBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pop(context);
                    },
                    child: Text(
                      'الذهاب لتسجيل الدخول',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
        );
      }
    } catch (_) {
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
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 64,
          title: Text(
            'استعادة كلمة المرور',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 19,
              color: AppColors.textPrimary,
            ),
          ),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            color: AppColors.textPrimary,
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: CorporateGlassBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 28,
                    ),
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
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Icon & WhatsApp Badge
                        Center(
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: AppColors.lightSuccess50,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFBBF7D0),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.lightSuccess.withValues(
                                    alpha: 0.15,
                                  ),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.chat_bubble_rounded,
                              color: AppColors.lightSuccess,
                              size: 32,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'استعادة كلمة المرور عبر OTP',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'خدمة التحقق الفوري الآمن المدعومة برمز WhatsApp أو SMS',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Step Progress Indicator
                        Row(
                          children: [
                            _buildStepCircle(1, 'الهاتف'),
                            Expanded(
                              child: Container(
                                height: 2,
                                color:
                                    _currentStep >= 2
                                        ? AppColors.royalBlue
                                        : const Color(0xFFCBD5E1),
                              ),
                            ),
                            _buildStepCircle(2, 'رمز التحقق'),
                            Expanded(
                              child: Container(
                                height: 2,
                                color:
                                    _currentStep >= 3
                                        ? AppColors.royalBlue
                                        : const Color(0xFFCBD5E1),
                              ),
                            ),
                            _buildStepCircle(3, 'كلمة المرور'),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Error Display
                        if (_errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.lightDanger50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.lightDanger.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  color: AppColors.lightDanger,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: GoogleFonts.cairo(
                                      color: AppColors.lightDanger,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],

                        // STEP 1: Phone Number (High Contrast)
                        if (_currentStep == 1) ...[
                          Text(
                            'رقم الهاتف المعتمد بالحساب',
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            textDirection: TextDirection.ltr,
                            cursorColor: AppColors.royalBlue,
                            style: GoogleFonts.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              hintText: '+201012345678',
                              hintStyle: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                              prefixIcon: const Icon(
                                Icons.phone_iphone_rounded,
                                size: 22,
                                color: Color(0xFF1E293B),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 15,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Color(0xFF94A3B8),
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.royalBlue,
                                  width: 2.0,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'سيصلك رمز التحقق المكون من 6 أرقام عبر WhatsApp فوراً لتفادي مشاكل الشبكة.',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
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
                              onPressed: _isLoading ? null : _sendOtp,
                              child:
                                  _isLoading
                                      ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                      : Text(
                                        'إرسال رمز التحقق عبر WhatsApp 📲',
                                        style: GoogleFonts.cairo(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                            ),
                          ),
                        ],

                        // STEP 2: Enter OTP Code (High Contrast)
                        if (_currentStep == 2) ...[
                          Text(
                            'أدخل كود التحقق (6 أرقام)',
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _otpController,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            textAlign: TextAlign.center,
                            cursorColor: AppColors.royalBlue,
                            style: GoogleFonts.outfit(
                              fontSize: 26,
                              letterSpacing: 8,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF0F172A),
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              hintText: '000000',
                              hintStyle: GoogleFonts.outfit(
                                fontSize: 24,
                                letterSpacing: 8,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF64748B),
                              ),
                              counterText: '',
                              prefixIcon: const Icon(
                                Icons.pin_rounded,
                                size: 22,
                                color: Color(0xFF1E293B),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 15,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Color(0xFF94A3B8),
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.royalBlue,
                                  width: 2.0,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'صلاحية الكود: ${_formatTimer()}',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  color: AppColors.royalBlue,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              TextButton(
                                onPressed:
                                    _secondsRemaining <= 0 ? _sendOtp : null,
                                child: Text(
                                  'إعادة إرسال الكود',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color:
                                        _secondsRemaining <= 0
                                            ? AppColors.royalBlue
                                            : const Color(0xFF94A3B8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.lightSuccess,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shadowColor: AppColors.lightSuccess.withValues(
                                  alpha: 0.35,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _isLoading ? null : _verifyOtp,
                              child:
                                  _isLoading
                                      ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                      : Text(
                                        'التحقق والمتابعة ✓',
                                        style: GoogleFonts.cairo(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                            ),
                          ),
                        ],

                        // STEP 3: New Password (High Contrast)
                        if (_currentStep == 3) ...[
                          Text(
                            'كلمة المرور الجديدة',
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _newPasswordController,
                            obscureText: _obscurePassword,
                            cursorColor: AppColors.royalBlue,
                            style: GoogleFonts.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                              letterSpacing: _obscurePassword ? 2.0 : 0.0,
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              hintText:
                                  'أدخل كلمة مرور قوية (6 خانات على الأقل)',
                              hintStyle: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                              prefixIcon: const Icon(
                                Icons.lock_rounded,
                                size: 22,
                                color: Color(0xFF1E293B),
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 22,
                                  color: const Color(0xFF1E293B),
                                ),
                                onPressed:
                                    () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 15,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Color(0xFF94A3B8),
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.royalBlue,
                                  width: 2.0,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'تأكيد كلمة المرور الجديدة',
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _confirmPasswordController,
                            obscureText: _obscurePassword,
                            cursorColor: AppColors.royalBlue,
                            style: GoogleFonts.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                              letterSpacing: _obscurePassword ? 2.0 : 0.0,
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              hintText: 'أعد كتابة كلمة المرور للتأكيد',
                              hintStyle: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                                size: 22,
                                color: Color(0xFF1E293B),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 15,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Color(0xFF94A3B8),
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.royalBlue,
                                  width: 2.0,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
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
                              onPressed: _isLoading ? null : _resetPassword,
                              child:
                                  _isLoading
                                      ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                      : Text(
                                        'حفظ كلمة المرور الجديدة',
                                        style: GoogleFonts.cairo(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                            ),
                          ),
                        ],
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

  Widget _buildStepCircle(int step, String label) {
    final isDone = _currentStep > step;
    final isActive = _currentStep == step;

    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color:
                isDone
                    ? AppColors.lightSuccess
                    : isActive
                    ? AppColors.royalBlue
                    : const Color(0xFFF1F5F9),
            shape: BoxShape.circle,
            border: Border.all(
              color:
                  isActive || isDone
                      ? Colors.transparent
                      : const Color(0xFF94A3B8),
              width: 1.5,
            ),
            boxShadow:
                isActive
                    ? [
                      BoxShadow(
                        color: AppColors.royalBlue.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                    : null,
          ),
          child: Center(
            child:
                isDone
                    ? const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: Colors.white,
                    )
                    : Text(
                      '$step',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color:
                            isActive ? Colors.white : const Color(0xFF475569),
                      ),
                    ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 11,
            color: isActive ? AppColors.royalBlue : const Color(0xFF475569),
            fontWeight: isActive ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
