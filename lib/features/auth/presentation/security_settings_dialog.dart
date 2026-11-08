import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/storage/storage_service.dart';
import '../../../core/theme/app_colors.dart';
import '../data/models/registered_device_model.dart';
import '../data/user_model.dart';
import '../services/biometric_auth_service.dart';

class SecuritySettingsDialog extends StatefulWidget {
  final UserModel user;

  const SecuritySettingsDialog({super.key, required this.user});

  static Future<void> show(BuildContext context, UserModel user) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SecuritySettingsDialog(user: user),
    );
  }

  @override
  State<SecuritySettingsDialog> createState() => _SecuritySettingsDialogState();
}

class _SecuritySettingsDialogState extends State<SecuritySettingsDialog> {
  final BiometricAuthService _biometricService = BiometricAuthService();
  final StorageService _storage = StorageService();

  bool _isHardwareSupported = false;
  bool _isBiometricEnabled = false;
  bool _isAppLockEnabled = true;
  String _biometricLabel = 'بصمة الإصبع / Face ID';
  IconData _biometricIcon = Icons.fingerprint_rounded;

  bool _isLoadingDevices = true;
  bool _isProcessingToggle = false;
  List<RegisteredDeviceModel> _devices = [];

  @override
  void initState() {
    super.initState();
    _loadInitialState();
  }

  Future<void> _loadInitialState() async {
    final supported = await _biometricService.isBiometricsSupportedOnDevice();
    final enabled = await _storage.isBiometricEnabled();
    final appLock = await _storage.isAppLockEnabled();
    final label = await _biometricService.getBiometricLabel();
    final icon = await _biometricService.getBiometricIcon();

    if (mounted) {
      setState(() {
        _isHardwareSupported = supported;
        _isBiometricEnabled = enabled;
        _isAppLockEnabled = appLock;
        _biometricLabel = label;
        _biometricIcon = icon;
      });
    }

    await _fetchDevices();
  }

  Future<void> _fetchDevices() async {
    setState(() => _isLoadingDevices = true);
    final devices = await _biometricService.fetchRegisteredDevices();
    if (mounted) {
      setState(() {
        _devices = devices;
        _isLoadingDevices = false;
      });
    }
  }

  Future<void> _handleToggleBiometric(bool enable) async {
    if (_isProcessingToggle) return;
    setState(() => _isProcessingToggle = true);

    try {
      if (enable) {
        final token = await _storage.getAccessToken();
        if (token == null) {
          throw Exception('جلسة العمل منتهية، يرجى إعادة تسجيل الدخول.');
        }

        final success = await _biometricService.registerBiometric(
          jwtToken: token,
          userId: widget.user.id,
          userName: widget.user.fullName,
        );

        if (success) {
          setState(() => _isBiometricEnabled = true);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'تم تفعيل تسجيل الدخول بـ $_biometricLabel بنجاح!',
                  style: GoogleFonts.cairo(),
                ),
                backgroundColor: AppColors.emerald,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          await _fetchDevices();
        }
      } else {
        await _biometricService.disableBiometric();
        setState(() => _isBiometricEnabled = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تم إلغاء تفعيل تسجيل الدخول الحيوي لهذا الجهاز.',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: AppColors.primary,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        await _fetchDevices();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceAll('Exception: ', ''),
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.rose,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessingToggle = false);
    }
  }

  Future<void> _confirmRevokeDevice(RegisteredDeviceModel device) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.cardBorder),
            ),
            title: Text(
              'إلغاء اعتماد الجهاز',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            content: Text(
              device.isCurrentDevice
                  ? 'هل أنت متأكد من إلغاء اعتماد هذا الجهاز الحالي (${device.deviceName})؟ سيتم إلغاء تفعيل البصمة عليه.'
                  : 'هل أنت متأكد من إزالة اعتماد الجهاز (${device.deviceName})؟ لن يتمكن من تسجيل الدخول بالبصمة بعد الآن.',
              style: GoogleFonts.cairo(fontSize: 13),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.rose,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  'نعم، إزالة الجهاز',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      final success = await _biometricService.revokeDevice(device.deviceId);
      if (success) {
        if (device.isCurrentDevice) {
          setState(() => _isBiometricEnabled = false);
        }
        await _fetchDevices();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تمت إزالة الجهاز بنجاح من قائمة الأجهزة المعتمدة.',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: AppColors.emerald,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تعذر إزالة الجهاز، يرجى المحاولة مرة أخرى.',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: AppColors.rose,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.85;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.cardBorder, width: 1.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.textMuted.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.security_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الأمان وتسجيل الدخول الحيوي',
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'إدارة البصمة والأجهزة المعتمدة لحسابك',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.cardBorder, height: 24),

          // Body Content
          Flexible(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                // Section 1: Biometric Switch
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _biometricIcon,
                            color: AppColors.primary,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'الدخول السريع بـ $_biometricLabel',
                              style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (_isProcessingToggle)
                            const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            Switch(
                              value: _isBiometricEnabled,
                              onChanged:
                                  _isHardwareSupported
                                      ? (val) => _handleToggleBiometric(val)
                                      : null,
                              activeColor: AppColors.primary,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isHardwareSupported
                            ? 'استخدم بصمتك لتسجيل الدخول السريع والفوري للتطبيق دون الحاجة لإدخال كلمة المرور في كل مرة.'
                            : 'جهازك الحالي لا يدعم التحقق الحيوي أو لم يتم إعداد بصمة فيه بعد في إعدادات النظام.',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const Divider(color: AppColors.cardBorder, height: 24),
                      Row(
                        children: [
                          const Icon(
                            Icons.lock_clock_rounded,
                            color: AppColors.secondary,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'قفل التطبيق بالبصمة عند الخروج والرجوع',
                                  style: GoogleFonts.cairo(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'طلب البصمة تلقائياً عند فتح التطبيق أو العودة إليه لحماية البيانات الهندسية',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: _isAppLockEnabled,
                            onChanged:
                                _isHardwareSupported
                                    ? (val) async {
                                      await _storage.setAppLockEnabled(val);
                                      if (mounted) {
                                        setState(() => _isAppLockEnabled = val);
                                      }
                                    }
                                    : null,
                            activeColor: AppColors.secondary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Section 2: Registered Devices
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'الأجهزة المسجلة والمعتمدة (${_devices.length})',
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.refresh_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      onPressed: _isLoadingDevices ? null : _fetchDevices,
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (_isLoadingDevices)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  )
                else if (_devices.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.card.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.devices_other_rounded,
                          size: 40,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'لا توجد أجهزة معتمدة مسجلة حالياً',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'قم بتفعيل المفتاح بالأعلى لتسجيل هذا الجهاز',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ..._devices.map((device) => _buildDeviceCard(device)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceCard(RegisteredDeviceModel device) {
    final isIos = device.platform.toLowerCase().contains('ios');
    final formattedDate =
        device.lastActiveAt != null
            ? DateFormat(
              'yyyy/MM/dd - hh:mm a',
              'ar',
            ).format(device.lastActiveAt!)
            : (device.createdAt != null
                ? DateFormat('yyyy/MM/dd', 'ar').format(device.createdAt!)
                : 'غير متوفر');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              device.isCurrentDevice
                  ? AppColors.primary.withValues(alpha: 0.5)
                  : AppColors.cardBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color:
                  device.isCurrentDevice
                      ? AppColors.primary.withValues(alpha: 0.15)
                      : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isIos ? Icons.phone_iphone_rounded : Icons.phone_android_rounded,
              color:
                  device.isCurrentDevice
                      ? AppColors.primary
                      : AppColors.textSecondary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        device.deviceName,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (device.isCurrentDevice)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.primary),
                        ),
                        child: Text(
                          'هذا الجهاز',
                          style: GoogleFonts.cairo(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${device.platform} • نوع البصمة: ${device.biometricType ?? "بيومتري"}',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'آخر نشاط: $formattedDate',
                  style: GoogleFonts.cairo(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (device.deviceId.isNotEmpty)
            IconButton(
              tooltip: 'إلغاء هذا الجهاز',
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.rose,
                size: 20,
              ),
              onPressed: () => _confirmRevokeDevice(device),
            ),
        ],
      ),
    );
  }
}

/// Helper function to show the prompt right after normal login
Future<void> showBiometricEnrollmentPromptIfNeeded(
  BuildContext context,
  UserModel user,
) async {
  final storage = StorageService();
  final service = BiometricAuthService();

  // If already dismissed or already enabled, do nothing
  final hasDismissed = await storage.hasDismissedBiometricPrompt();
  final isEnabled = await storage.isBiometricEnabled();
  if (hasDismissed || isEnabled) return;

  // Check hardware support
  final supported = await service.isBiometricsSupportedOnDevice();
  if (!supported) return;

  final label = await service.getBiometricLabel();
  final icon = await service.getBiometricIcon();

  if (!context.mounted) return;

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.cardBorder, width: 1.5),
        ),
        contentPadding: const EdgeInsets.all(24),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primary, size: 44),
              ),
              const SizedBox(height: 18),
              Text(
                'تفعيل تسجيل الدخول بـ $label؟',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'هل ترغب في استخدام $label لتسجيل الدخول السريع والآمن إلى منظومة MTI في المرات القادمة بدلاً من كتابة كلمة المرور؟',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.cardBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () async {
                        await storage.setDismissedBiometricPrompt(true);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text(
                        'ليس الآن',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black87,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        final token = await storage.getAccessToken();
                        if (token != null) {
                          try {
                            final ok = await service.registerBiometric(
                              jwtToken: token,
                              userId: user.id,
                              userName: user.fullName,
                            );
                            if (ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'تم تفعيل $label بنجاح لهذا الجهاز!',
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor: AppColors.emerald,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    e.toString().replaceAll('Exception: ', ''),
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor: AppColors.rose,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        }
                      },
                      child: Text(
                        'تفعيل',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
