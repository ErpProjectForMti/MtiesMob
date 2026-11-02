import 'dart:io';
import 'package:biometric_signature/biometric_signature.dart'
    hide BiometricType;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/storage_service.dart';
import '../data/models/registered_device_model.dart';
import '../data/user_model.dart';

enum BiometricCapabilityType { none, fingerprint, face, generic }

class BiometricAuthService {
  static final BiometricAuthService _instance =
      BiometricAuthService._internal();
  factory BiometricAuthService() => _instance;
  BiometricAuthService._internal();

  final LocalAuthentication _localAuth = LocalAuthentication();
  final BiometricSignature _biometricSignature = BiometricSignature();
  final StorageService _storage = StorageService();
  final DioClient _dioClient = DioClient();

  static const String defaultKeyId = 'device-key-v1';

  /// Check hardware and OS support for biometrics
  Future<bool> isBiometricsSupportedOnDevice() async {
    try {
      final bool canCheck = await _localAuth.canCheckBiometrics;
      final bool isDeviceSupported = await _localAuth.isDeviceSupported();
      return canCheck || isDeviceSupported;
    } catch (e) {
      debugPrint('[BiometricAuthService] Error checking support: $e');
      return false;
    }
  }

  /// Detect which biometric type the device supports (Face ID, Fingerprint, or generic)
  Future<BiometricCapabilityType> getSupportedBiometricType() async {
    try {
      final bool supported = await isBiometricsSupportedOnDevice();
      if (!supported) return BiometricCapabilityType.none;

      final List<BiometricType> available =
          await _localAuth.getAvailableBiometrics();
      if (available.contains(BiometricType.face)) {
        return BiometricCapabilityType.face;
      } else if (available.contains(BiometricType.fingerprint)) {
        return BiometricCapabilityType.fingerprint;
      } else if (available.isNotEmpty) {
        return BiometricCapabilityType.generic;
      }
      return BiometricCapabilityType.generic;
    } catch (_) {
      return BiometricCapabilityType.none;
    }
  }

  /// Return user-friendly Arabic text for the supported biometric
  Future<String> getBiometricLabel() async {
    final type = await getSupportedBiometricType();
    switch (type) {
      case BiometricCapabilityType.face:
        return 'بصمة الوجه (Face ID)';
      case BiometricCapabilityType.fingerprint:
        return 'بصمة الإصبع';
      case BiometricCapabilityType.generic:
        return 'البصمة الحيوية';
      case BiometricCapabilityType.none:
        return 'البصمة';
    }
  }

  /// Return matching IconData
  Future<IconData> getBiometricIcon() async {
    final type = await getSupportedBiometricType();
    switch (type) {
      case BiometricCapabilityType.face:
        return Icons.face_rounded;
      case BiometricCapabilityType.fingerprint:
        return Icons.fingerprint_rounded;
      default:
        return Icons.fingerprint_rounded;
    }
  }

  /// Check if the biometric login button should be visible on LoginScreen:
  /// 1. Device hardware supports biometrics
  /// 2. User has enabled biometric login
  /// 3. Device biometric credential (signing key) exists locally
  Future<bool> canShowBiometricLogin() async {
    try {
      final isSupported = await isBiometricsSupportedOnDevice();
      if (!isSupported) return false;

      final isEnabled = await _storage.isBiometricEnabled();
      if (!isEnabled) return false;

      final keyId = await _storage.getBiometricKeyId();
      final keyExists = await _biometricSignature.biometricKeyExists(
        keyAlias: keyId,
      );
      return keyExists;
    } catch (e) {
      debugPrint('[BiometricAuthService] Error in canShowBiometricLogin: $e');
      return false;
    }
  }

  /// Gather device metadata for registration without external native plugin conflicts
  Map<String, String> _getDeviceMetadata() {
    String deviceName =
        Platform.isAndroid
            ? 'هاتف أندرويد'
            : (Platform.isIOS ? 'جهاز آبل iOS' : 'جهاز ذكي');
    String platformName = Platform.isIOS ? 'iOS' : 'Android';
    String platformVersion = Platform.operatingSystemVersion;
    String appVersion = '1.0.0';

    return {
      'deviceName': deviceName,
      'platform': platformName,
      'platformVersion': platformVersion,
      'appVersion': appVersion,
    };
  }

  /// Enroll / Register the current device with biometric public key
  Future<bool> registerBiometric({
    required String jwtToken,
    required String userId,
    String? userName,
  }) async {
    try {
      final deviceId = await _storage.getOrCreateDeviceId();
      final keyId = defaultKeyId;

      // 1. Generate Hardware-backed Keypair
      final keyResult = await _biometricSignature.createKeys(
        keyAlias: keyId,
        promptMessage: 'تأكيد البصمة لتسجيل هذا الجهاز وتأمين الحساب',
      );

      final publicKey = keyResult.publicKey;
      if (publicKey == null || publicKey.isEmpty) {
        throw Exception(
          keyResult.error ?? 'تعذر توليد مفتاح الأمان المشفر على الجهاز.',
        );
      }

      // 2. Identify biometric type
      final capType = await getSupportedBiometricType();
      String biometricTypeStr = 'Biometric';
      if (capType == BiometricCapabilityType.face) {
        biometricTypeStr = 'Face';
      } else if (capType == BiometricCapabilityType.fingerprint) {
        biometricTypeStr = 'Fingerprint';
      }

      // 3. Collect device metadata
      final metadata = _getDeviceMetadata();

      // 4. Send to Backend
      final response = await _dioClient.dio.post(
        ApiConstants.biometricRegister,
        options: Options(headers: {'Authorization': 'Bearer $jwtToken'}),
        data: {
          'deviceId': deviceId,
          'deviceName': metadata['deviceName'],
          'platform': metadata['platform'],
          'platformVersion': metadata['platformVersion'],
          'appVersion': metadata['appVersion'],
          'publicKey': publicKey,
          'keyId': keyId,
          'biometricType': biometricTypeStr,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        await _storage.setBiometricEnabled(true);
        await _storage.setBiometricUserId(userId);
        if (userName != null) {
          await _storage.setBiometricUserName(userName);
        }
        await _storage.setBiometricType(biometricTypeStr);
        await _storage.setBiometricKeyId(keyId);
        return true;
      } else {
        final msg =
            response.data?['message'] ?? 'فشل تسجيل بيانات البصمة على الخادم';
        throw Exception(msg);
      }
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          'فشل الاتصال بالخادم أثناء تسجيل البصمة';
      throw Exception(msg);
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  /// Perform Biometric Login
  /// Returns UserModel if successful, or null if user cancelled the local prompt.
  Future<UserModel?> loginWithBiometrics() async {
    final deviceId = await _storage.getOrCreateDeviceId();
    final keyId = await _storage.getBiometricKeyId();

    // 1. Check local key existence
    final keyExists = await _biometricSignature.biometricKeyExists(
      keyAlias: keyId,
    );
    if (!keyExists) {
      throw Exception(
        'لم يتم العثور على مفتاح البصمة المسجل لهذا الجهاز. يرجى تسجيل الدخول بكلمة المرور أولاً.',
      );
    }

    // 2. Request Biometric Challenge from Backend
    String challengeId;
    String challengePayload;

    try {
      final challengeResponse = await _dioClient.dio.post(
        ApiConstants.biometricChallenge,
        data: {'deviceId': deviceId},
      );

      if (challengeResponse.statusCode == 200 &&
          (challengeResponse.data['success'] == true ||
              challengeResponse.data['data'] != null ||
              challengeResponse.data['challenge'] != null)) {
        final body = challengeResponse.data['data'] ?? challengeResponse.data;
        challengeId = body['challengeId']?.toString() ?? '';
        challengePayload = body['challenge']?.toString() ?? '';

        if (challengeId.isEmpty || challengePayload.isEmpty) {
          throw Exception('استجابة التحدي الأمني غير مكتملة من الخادم.');
        }
      } else {
        final msg =
            challengeResponse.data?['message'] ??
            'فشل طلب التحدي الأمني من الخادم.';
        throw Exception(msg);
      }
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          'تعذر الاتصال بالخادم لطلب التحدي الأمني.';
      throw Exception(msg);
    }

    // 3. Prompt OS Biometric & Sign Challenge Locally
    // CRITICAL: If biometric fails locally or is cancelled, DO NOT CALL backend!
    final SignatureResult sigResult;
    try {
      sigResult = await _biometricSignature.createSignature(
        payload: challengePayload,
        keyAlias: keyId,
        promptMessage: 'تأكيد الهوية لتسجيل الدخول إلى منظومة MTI',
      );
    } catch (e) {
      debugPrint('[BiometricAuthService] Local signature exception: $e');
      throw Exception('فشل التحقق من البصمة على الجهاز.');
    }

    if (sigResult.code == BiometricError.userCanceled ||
        sigResult.error?.toLowerCase().contains('cancel') == true) {
      // User voluntarily dismissed the biometric dialog -> return null to allow normal password login
      return null;
    }

    if (sigResult.error != null && sigResult.error!.isNotEmpty) {
      throw Exception(sigResult.error!);
    }

    final signature = sigResult.signature;
    if (signature == null || signature.isEmpty) {
      // Prompt dismissed or empty
      return null;
    }

    // 4. Send Signed Challenge to Backend Biometric Login Endpoint
    try {
      final loginResponse = await _dioClient.dio.post(
        ApiConstants.biometricLogin,
        data: {
          'deviceId': deviceId,
          'challengeId': challengeId,
          'signature': signature,
          'keyId': keyId,
        },
      );

      if (loginResponse.statusCode == 200 &&
          (loginResponse.data['success'] == true ||
              loginResponse.data['data'] != null)) {
        final data = loginResponse.data['data'] ?? loginResponse.data;
        final accessToken = data['accessToken'] as String;
        final refreshToken = data['refreshToken'] as String?;
        final userJson = data['user'] as Map<String, dynamic>;
        final assignedProjects =
            data['assignedProjectIds'] ?? data['assignedProjects'] ?? [];
        final assignedSites =
            data['assignedSiteIds'] ?? data['assignedSites'] ?? [];

        await _storage.saveAccessToken(accessToken);
        if (refreshToken != null) {
          await _storage.saveRefreshToken(refreshToken);
        }

        final user = UserModel.fromJson(
          userJson,
          assignedProjects: assignedProjects,
          assignedSites: assignedSites,
        );
        await _storage.saveUser(user.toJson());
        await _storage.setBiometricUserId(user.id);
        await _storage.setBiometricUserName(user.fullName);

        return user;
      } else {
        final msg =
            loginResponse.data?['message'] ??
            'فشل التحقق من تسجيل الدخول بالبصمة.';
        throw Exception(msg);
      }
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          'تعذر اعتماد تسجيل الدخول بالبصمة من الخادم.';
      throw Exception(msg);
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  /// Disable biometric login for this device
  Future<void> disableBiometric() async {
    final deviceId = await _storage.getOrCreateDeviceId();
    final keyId = await _storage.getBiometricKeyId();

    try {
      await _dioClient.dio.post(
        ApiConstants.biometricDisable,
        data: {'deviceId': deviceId},
      );
    } catch (e) {
      debugPrint('[BiometricAuthService] Server disable warning: $e');
    }

    try {
      await _biometricSignature.deleteKeys(keyAlias: keyId);
    } catch (_) {}

    await _storage.clearBiometricCredentials();
  }

  /// Re-enable biometric login for this device
  Future<void> enableBiometric() async {
    final deviceId = await _storage.getOrCreateDeviceId();
    try {
      await _dioClient.dio.post(
        ApiConstants.biometricEnable,
        data: {'deviceId': deviceId},
      );
    } catch (e) {
      debugPrint('[BiometricAuthService] Server enable warning: $e');
    }

    await _storage.setBiometricEnabled(true);
  }

  /// Fetch list of registered devices for the current user
  Future<List<RegisteredDeviceModel>> fetchRegisteredDevices() async {
    final currentDeviceId = await _storage.getOrCreateDeviceId();
    try {
      final response = await _dioClient.dio.get(ApiConstants.biometricDevices);
      if (response.statusCode == 200) {
        final dynamic rawData = response.data['data'] ?? response.data;
        if (rawData is List) {
          return rawData
              .where((item) {
                if (item is! Map<String, dynamic>) return false;
                // Exclude devices that are already explicitly revoked
                return item['revokedAt'] == null;
              })
              .map(
                (item) => RegisteredDeviceModel.fromJson(
                  item as Map<String, dynamic>,
                  currentDeviceId: currentDeviceId,
                ),
              )
              .toList();
        }
      }
      return [];
    } catch (e) {
      debugPrint('[BiometricAuthService] fetchRegisteredDevices error: $e');
      return [];
    }
  }

  /// Revoke a registered device
  Future<bool> revokeDevice(String deviceIdToRevoke) async {
    if (deviceIdToRevoke.trim().isEmpty) return false;
    final currentDeviceId = await _storage.getOrCreateDeviceId();
    final keyId = await _storage.getBiometricKeyId();

    try {
      final response = await _dioClient.dio.delete(
        ApiConstants.biometricDeviceRevoke(deviceIdToRevoke),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        if (deviceIdToRevoke == currentDeviceId) {
          try {
            await _biometricSignature.deleteKeys(keyAlias: keyId);
          } catch (_) {}
          await _storage.clearBiometricCredentials();
        }
        return true;
      }
      return false;
    } on DioException catch (e) {
      // 404 indicates device is already non-existent/revoked on the server
      if (e.response?.statusCode == 404) {
        debugPrint(
          '[BiometricAuthService] Device already removed on server (404): $deviceIdToRevoke',
        );
        if (deviceIdToRevoke == currentDeviceId) {
          try {
            await _biometricSignature.deleteKeys(keyAlias: keyId);
          } catch (_) {}
          await _storage.clearBiometricCredentials();
        }
        return true;
      }
      debugPrint('[BiometricAuthService] revokeDevice error: $e');
      return false;
    } catch (e) {
      debugPrint('[BiometricAuthService] revokeDevice unexpected error: $e');
      return false;
    }
  }
}
