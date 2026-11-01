import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      resetOnError: true,
    ),
  );
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // Token Keys
  static const String _keyAccessToken = 'mti_access_token';
  static const String _keyRefreshToken = 'mti_refresh_token';
  static const String _keyUser = 'mti_user_data';
  static const String _keyLastSync = 'mti_last_sync_timestamp';

  // Biometric & Device Keys
  static const String _keyDeviceId = 'mti_device_id';
  static const String _keyBiometricEnabled = 'mti_biometric_enabled';
  static const String _keyBiometricUserId = 'mti_biometric_user_id';
  static const String _keyBiometricUserName = 'mti_biometric_user_name';
  static const String _keyBiometricType = 'mti_biometric_type';
  static const String _keyBiometricKeyId = 'mti_biometric_key_id';
  static const String _keyBiometricDismissed = 'mti_biometric_dismissed';

  // Access Token
  Future<void> saveAccessToken(String token) async {
    await _secureStorage.write(key: _keyAccessToken, value: token);
  }

  Future<String?> getAccessToken() async {
    return await _secureStorage.read(key: _keyAccessToken);
  }

  // Refresh Token
  Future<void> saveRefreshToken(String token) async {
    await _secureStorage.write(key: _keyRefreshToken, value: token);
  }

  Future<String?> getRefreshToken() async {
    return await _secureStorage.read(key: _keyRefreshToken);
  }

  // User Profile Data
  Future<void> saveUser(Map<String, dynamic> userData) async {
    await init();
    await _prefs?.setString(_keyUser, jsonEncode(userData));
  }

  Future<Map<String, dynamic>?> getUser() async {
    await init();
    final data = _prefs?.getString(_keyUser);
    if (data == null) return null;
    try {
      return jsonDecode(data) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // Last Sync Timestamp
  Future<void> saveLastSync(String isoTimestamp) async {
    await init();
    await _prefs?.setString(_keyLastSync, isoTimestamp);
  }

  Future<String?> getLastSync() async {
    await init();
    return _prefs?.getString(_keyLastSync);
  }

  // Device ID Management
  Future<String> getOrCreateDeviceId() async {
    await init();
    String? deviceId = await _secureStorage.read(key: _keyDeviceId);
    if (deviceId == null || deviceId.isEmpty) {
      deviceId = _prefs?.getString(_keyDeviceId);
    }
    if (deviceId == null || deviceId.isEmpty) {
      deviceId = const Uuid().v4();
      await _secureStorage.write(key: _keyDeviceId, value: deviceId);
      await _prefs?.setString(_keyDeviceId, deviceId);
    }
    return deviceId;
  }

  // Biometric Enrollment State
  Future<bool> isBiometricEnabled() async {
    await init();
    final prefVal = _prefs?.getBool(_keyBiometricEnabled);
    if (prefVal != null) return prefVal;
    final secVal = await _secureStorage.read(key: _keyBiometricEnabled);
    return secVal == 'true';
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await init();
    await _prefs?.setBool(_keyBiometricEnabled, enabled);
    await _secureStorage.write(
      key: _keyBiometricEnabled,
      value: enabled ? 'true' : 'false',
    );
  }

  Future<String?> getBiometricUserId() async {
    await init();
    return _prefs?.getString(_keyBiometricUserId) ??
        await _secureStorage.read(key: _keyBiometricUserId);
  }

  Future<void> setBiometricUserId(String? userId) async {
    await init();
    if (userId != null) {
      await _prefs?.setString(_keyBiometricUserId, userId);
      await _secureStorage.write(key: _keyBiometricUserId, value: userId);
    } else {
      await _prefs?.remove(_keyBiometricUserId);
      await _secureStorage.delete(key: _keyBiometricUserId);
    }
  }

  Future<String?> getBiometricUserName() async {
    await init();
    return _prefs?.getString(_keyBiometricUserName) ??
        await _secureStorage.read(key: _keyBiometricUserName);
  }

  Future<void> setBiometricUserName(String? name) async {
    await init();
    if (name != null) {
      await _prefs?.setString(_keyBiometricUserName, name);
      await _secureStorage.write(key: _keyBiometricUserName, value: name);
    } else {
      await _prefs?.remove(_keyBiometricUserName);
      await _secureStorage.delete(key: _keyBiometricUserName);
    }
  }

  Future<String?> getBiometricType() async {
    await init();
    return _prefs?.getString(_keyBiometricType) ??
        await _secureStorage.read(key: _keyBiometricType);
  }

  Future<void> setBiometricType(String? type) async {
    await init();
    if (type != null) {
      await _prefs?.setString(_keyBiometricType, type);
      await _secureStorage.write(key: _keyBiometricType, value: type);
    } else {
      await _prefs?.remove(_keyBiometricType);
      await _secureStorage.delete(key: _keyBiometricType);
    }
  }

  Future<String> getBiometricKeyId() async {
    await init();
    final keyId = _prefs?.getString(_keyBiometricKeyId) ??
        await _secureStorage.read(key: _keyBiometricKeyId);
    return keyId ?? 'device-key-v1';
  }

  Future<void> setBiometricKeyId(String keyId) async {
    await init();
    await _prefs?.setString(_keyBiometricKeyId, keyId);
    await _secureStorage.write(key: _keyBiometricKeyId, value: keyId);
  }

  Future<bool> hasDismissedBiometricPrompt() async {
    await init();
    return _prefs?.getBool(_keyBiometricDismissed) ?? false;
  }

  Future<void> setDismissedBiometricPrompt(bool dismissed) async {
    await init();
    await _prefs?.setBool(_keyBiometricDismissed, dismissed);
  }

  // Clear Session on Logout (Preserves Device ID & Biometrics Registration)
  Future<void> clearSessionKeepBiometrics() async {
    await init();
    await _secureStorage.delete(key: _keyAccessToken);
    await _secureStorage.delete(key: _keyRefreshToken);
    await _prefs?.remove(_keyUser);
    await _prefs?.remove(_keyLastSync);
  }

  // Clear Biometric Registration (When disabled or revoked)
  Future<void> clearBiometricCredentials() async {
    await init();
    await setBiometricEnabled(false);
    await setBiometricUserId(null);
    await setBiometricUserName(null);
    await setBiometricType(null);
    await _prefs?.remove(_keyBiometricKeyId);
    await _secureStorage.delete(key: _keyBiometricKeyId);
  }

  // Full Reset
  Future<void> clearAll() async {
    await init();
    await _secureStorage.deleteAll();
    await _prefs?.remove(_keyUser);
    await _prefs?.remove(_keyLastSync);
  }
}
