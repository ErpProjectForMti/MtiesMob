import 'app_lock_manager.dart';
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

  /// Direct Native OS Biometric Authentication (Android BiometricPrompt / iOS LAContext)
  Future<bool> authenticateLocally({
    String reason = 'يرجى تأكيد البصمة للوصول إلى منظومة MTI',
  }) async {
    try {
      final isSupported = await isBiometricsSupportedOnDevice();
      if (!isSupported) return false;

      return await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
          sensitiveTransaction: false,
        ),
      );
    } catch (e) {
      debugPrint('[BiometricAuthService] Local auth biometricOnly error: $e');
      try {
        return await _localAuth.authenticate(
          localizedReason: reason,
          options: const AuthenticationOptions(
            biometricOnly: false,
            stickyAuth: true,
            useErrorDialogs: true,
          ),
        );
      } catch (err) {
        debugPrint('[BiometricAuthService] Local auth fallback error: $err');
        return false;
      }
    }
  }

  /// Check if the biometric login button should be visible on LoginScreen:
  Future<bool> canShowBiometricLogin() async {
    try {
      final isSupported = await isBiometricsSupportedOnDevice();
      if (!isSupported) return false;

      final isEnabled = await _storage.isBiometricEnabled();
      final hasSavedCreds = await _storage.hasSavedBiometricCredentials();
      final user = await _storage.getUser();
      final token = await _storage.getAccessToken();

      // Show biometric login if user has saved credentials OR active session OR biometric enabled
      return hasSavedCreds ||
          (isEnabled && (user != null || hasSavedCreds)) ||
          (user != null && token != null && token.isNotEmpty);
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
    // 1. Confirm biometric identity locally on device
    final didAuth = await authenticateLocally(
      reason: 'تأكيد البصمة لتسجيل هذا الجهاز وتأمين الحساب',
    );
    if (!didAuth) {
      throw Exception('تم إلغاء تأكيد البصمة.');
    }

    // Always enable local biometric & app lock
    await _storage.setBiometricEnabled(true);
    await _storage.setAppLockEnabled(true);
    await _storage.setBiometricUserId(userId);
    if (userName != null) {
      await _storage.setBiometricUserName(userName);
    }

    // 2. Identify biometric type
    final capType = await getSupportedBiometricType();
    String biometricTypeStr = 'Biometric';
    if (capType == BiometricCapabilityType.face) {
      biometricTypeStr = 'Face';
    } else if (capType == BiometricCapabilityType.fingerprint) {
      biometricTypeStr = 'Fingerprint';
    }
    await _storage.setBiometricType(biometricTypeStr);

    // 3. Attempt hardware-backed key enrollment with Backend
    try {
      final deviceId = await _storage.getOrCreateDeviceId();
      final keyId = defaultKeyId;

      final keyResult = await _biometricSignature.createKeys(
        keyAlias: keyId,
        promptMessage: 'تأكيد البصمة لتسجيل هذا الجهاز وتأمين الحساب',
      );

      final publicKey = keyResult.publicKey;
      if (publicKey != null && publicKey.isNotEmpty) {
        final metadata = _getDeviceMetadata();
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
          await _storage.setBiometricKeyId(keyId);
        }
      }
    } catch (e) {
      debugPrint(
        '[BiometricAuthService] Note: Backend key registration note: $e',
      );
    }

    return true;
  }

  /// Perform Biometric Login
  /// Returns UserModel if successful, or null if user cancelled the local prompt.
  Future<UserModel?> loginWithBiometrics() async {
    // 1. Authenticate with device biometric sensor (Fingerprint / Face ID)
    final didAuth = await authenticateLocally(
      reason: 'تأكيد البصمة لتسجيل الدخول إلى منظومة MTI',
    );
    if (!didAuth) {
      // User cancelled the prompt
      return null;
    }
    AppLockManager().notifyAuthenticated();

    // 2. Check for active saved session in storage
    final token = await _storage.getAccessToken();
    final userMap = await _storage.getUser();

    if (token != null && token.isNotEmpty && userMap != null) {
      final user = UserModel.fromJson(userMap);
      await _storage.setBiometricEnabled(true);
      await _storage.setAppLockEnabled(true);
      await _storage.setBiometricUserId(user.id);
      await _storage.setBiometricUserName(user.fullName);

      // Verify token freshness with /api/Auth/me in background
      try {
        final meResp = await _dioClient.dio.get(ApiConstants.me);
        if (meResp.statusCode == 200 && meResp.data['data'] != null) {
          final meUser = meResp.data['data']['user'] as Map<String, dynamic>?;
          if (meUser != null) {
            final freshUser = UserModel.fromJson(
              meUser,
              assignedProjects:
                  meResp.data['data']['assignedProjects'] ??
                  user.assignedProjectIds,
              assignedSites:
                  meResp.data['data']['assignedSites'] ?? user.assignedSiteIds,
            );
            await _storage.saveUser(freshUser.toJson());
            return freshUser;
          }
        }
      } catch (_) {}

      return user;
    }

    // 3. Authenticate using Saved Biometric Vault Credentials (Local Keystore)
    final savedCreds = await _storage.getBiometricCredentials();
    if (savedCreds != null &&
        savedCreds['email'] != null &&
        savedCreds['password'] != null) {
      try {
        final response = await _dioClient.dio.post(
          ApiConstants.login,
          data: {
            'email': savedCreds['email'],
            'password': savedCreds['password'],
          },
        );

        if (response.statusCode == 200 && response.data != null) {
          final data = response.data['data'];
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
          await _storage.setBiometricEnabled(true);
          await _storage.setAppLockEnabled(true);

          return user;
        }
      } on DioException catch (e) {
        final code = e.response?.statusCode;
        if (code == 401 || code == 400) {
          // Password was changed or credentials invalidated
          await _storage.clearBiometricCredentials();
          throw Exception(
            'تم تعديل كلمة المرور، يرجى تسجيل الدخول باسم المستخدم وكلمة المرور لتحديث البصمة.',
          );
        }
        rethrow;
      }
    }

    // 4. Fallback: Request Biometric Challenge from Backend if key exists
    try {
      final deviceId = await _storage.getOrCreateDeviceId();
      final keyId = await _storage.getBiometricKeyId();
      final keyExists = await _biometricSignature.biometricKeyExists(
        keyAlias: keyId,
      );

      if (keyExists) {
        final challengeResponse = await _dioClient.dio.post(
          ApiConstants.biometricChallenge,
          data: {'deviceId': deviceId},
        );

        if (challengeResponse.statusCode == 200 &&
            challengeResponse.data != null) {
          final body = challengeResponse.data['data'] ?? challengeResponse.data;
          final challengeId = body['challengeId']?.toString() ?? '';
          final challengePayload = body['challenge']?.toString() ?? '';

          if (challengeId.isNotEmpty && challengePayload.isNotEmpty) {
            final sigResult = await _biometricSignature.createSignature(
              payload: challengePayload,
              keyAlias: keyId,
              promptMessage: 'تأكيد الهوية لتسجيل الدخول إلى منظومة MTI',
            );

            final signature = sigResult.signature;
            if (signature != null && signature.isNotEmpty) {
              final loginResponse = await _dioClient.dio.post(
                ApiConstants.biometricLogin,
                data: {
                  'deviceId': deviceId,
                  'challengeId': challengeId,
                  'signature': signature,
                  'keyId': keyId,
                },
              );

              if (loginResponse.statusCode == 200) {
                final data = loginResponse.data['data'] ?? loginResponse.data;
                final accessToken = data['accessToken'] as String;
                final refreshToken = data['refreshToken'] as String?;
                final userJson = data['user'] as Map<String, dynamic>;
                final assignedProjects =
                    data['assignedProjectIds'] ??
                    data['assignedProjects'] ??
                    [];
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
                await _storage.setBiometricEnabled(true);
                await _storage.setAppLockEnabled(true);
                await _storage.setBiometricUserId(user.id);
                await _storage.setBiometricUserName(user.fullName);

                return user;
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[BiometricAuthService] Backend challenge error: $e');
    }

    throw Exception(
      'يرجى تسجيل الدخول باسم المستخدم وكلمة المرور لمرة واحدة لربط البصمة بهذا الجهاز.',
    );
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
