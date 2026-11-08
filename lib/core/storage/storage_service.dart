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
      storageNamespace: 'mti_secure_v2',
    ),
  );
  SharedPreferences? _prefs;
  static String? _cachedAccessToken;
  static String? get cachedAccessToken => _cachedAccessToken;

  static Map<String, String> get authHeaders {
    if (_cachedAccessToken != null && _cachedAccessToken!.isNotEmpty) {
      return {'Authorization': 'Bearer $_cachedAccessToken'};
    }
    return {};
  }

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    _cachedAccessToken ??= await getAccessToken();
  }

  // Token Keys
  static const String _keyAccessToken = 'mti_access_token';
  static const String _keyRefreshToken = 'mti_refresh_token';
  static const String _keyUser = 'mti_user_data';
  static const String _keyCachedProfile = 'mti_cached_user_profile';
  static const String _keyProfileLastUpdated = 'mti_profile_last_updated';
  static const String _keyAiConversations = 'mti_ai_conversations_cache';
  static const String _keyAiDraftPrefix = 'mti_ai_draft_';
  static const String _keyLastSync = 'mti_last_sync_timestamp';

  // Biometric & Device Keys
  static const String _keyDeviceId = 'mti_device_id';
  static const String _keyBiometricEnabled = 'mti_biometric_enabled';
  static const String _keyAppLockEnabled = 'mti_app_lock_enabled';
  static const String _keyBiometricUserId = 'mti_biometric_user_id';
  static const String _keyBiometricUserName = 'mti_biometric_user_name';
  static const String _keyBiometricType = 'mti_biometric_type';
  static const String _keyBiometricKeyId = 'mti_biometric_key_id';
  static const String _keyBiometricDismissed = 'mti_biometric_dismissed';
  static const String _keyBiometricLoginEmail = 'mti_biometric_login_email';
  static const String _keyBiometricLoginPassword =
      'mti_biometric_login_password';

  // Access Token
  Future<void> saveAccessToken(String token) async {
    _cachedAccessToken = token;
    try {
      await _secureStorage.write(key: _keyAccessToken, value: token);
    } catch (_) {
      try {
        await _secureStorage.delete(key: _keyAccessToken);
        await _secureStorage.write(key: _keyAccessToken, value: token);
      } catch (_) {}
    }
  }

  Future<String?> getAccessToken() async {
    try {
      return await _secureStorage.read(key: _keyAccessToken);
    } catch (_) {
      try {
        await _secureStorage.delete(key: _keyAccessToken);
      } catch (_) {}
      return null;
    }
  }

  // Refresh Token
  Future<void> saveRefreshToken(String token) async {
    try {
      await _secureStorage.write(key: _keyRefreshToken, value: token);
    } catch (_) {
      try {
        await _secureStorage.delete(key: _keyRefreshToken);
        await _secureStorage.write(key: _keyRefreshToken, value: token);
      } catch (_) {}
    }
  }

  Future<String?> getRefreshToken() async {
    try {
      return await _secureStorage.read(key: _keyRefreshToken);
    } catch (_) {
      try {
        await _secureStorage.delete(key: _keyRefreshToken);
      } catch (_) {}
      return null;
    }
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

  Future<String?> getCurrentUserId() async {
    final user = await getUser();
    return user?['id']?.toString() ?? user?['userId']?.toString();
  }

  // Cached User Profile & Offline Resilience
  Future<void> saveCachedProfile(Map<String, dynamic> profileData) async {
    await init();
    await _prefs?.setString(_keyCachedProfile, jsonEncode(profileData));
    await _prefs?.setString(
      _keyProfileLastUpdated,
      DateTime.now().toIso8601String(),
    );
  }

  Future<Map<String, dynamic>?> getCachedProfile() async {
    await init();
    final data = _prefs?.getString(_keyCachedProfile);
    if (data == null) return null;
    try {
      return jsonDecode(data) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<DateTime?> getProfileLastUpdated() async {
    await init();
    final str = _prefs?.getString(_keyProfileLastUpdated);
    return str != null ? DateTime.tryParse(str) : null;
  }

  // AI Assistant Cache & Local Drafts (Namespaced per User)
  Future<void> saveCachedAiConversations(
    List<Map<String, dynamic>> convos, {
    String? userId,
  }) async {
    await init();
    final uid = userId ?? await getCurrentUserId();
    final key =
        (uid != null && uid.trim().isNotEmpty)
            ? 'ai_conversations_${uid.trim().toLowerCase()}'
            : _keyAiConversations;
    await _prefs?.setString(key, jsonEncode(convos));
  }

  Future<List<Map<String, dynamic>>?> getCachedAiConversations({
    String? userId,
  }) async {
    await init();
    final uid = userId ?? await getCurrentUserId();
    final key =
        (uid != null && uid.trim().isNotEmpty)
            ? 'ai_conversations_${uid.trim().toLowerCase()}'
            : _keyAiConversations;
    final data = _prefs?.getString(key);
    if (data == null) return null;
    try {
      final decoded = jsonDecode(data);
      if (decoded is List) {
        return decoded.map((e) => e as Map<String, dynamic>).toList();
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveAiDraft(String convoId, String text) async {
    await init();
    await _prefs?.setString('$_keyAiDraftPrefix$convoId', text);
  }

  Future<String?> getAiDraft(String convoId) async {
    await init();
    return _prefs?.getString('$_keyAiDraftPrefix$convoId');
  }

  Future<void> clearAiDraft(String convoId) async {
    await init();
    await _prefs?.remove('$_keyAiDraftPrefix$convoId');
  }

  Future<void> clearAiData({String? userId}) async {
    await init();
    await _prefs?.remove(_keyAiConversations);
    final uid = userId ?? await getCurrentUserId();
    if (uid != null && uid.trim().isNotEmpty) {
      await _prefs?.remove('ai_conversations_${uid.trim().toLowerCase()}');
    }
    final keys = _prefs?.getKeys() ?? {};
    for (final k in keys) {
      if (k.startsWith(_keyAiDraftPrefix) ||
          k.startsWith('ai_conversations_')) {
        await _prefs?.remove(k);
      }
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
    String? deviceId;
    try {
      deviceId = await _secureStorage.read(key: _keyDeviceId);
    } catch (_) {}
    if (deviceId == null || deviceId.isEmpty) {
      deviceId = _prefs?.getString(_keyDeviceId);
    }
    if (deviceId == null || deviceId.isEmpty) {
      deviceId = const Uuid().v4();
      try {
        await _secureStorage.write(key: _keyDeviceId, value: deviceId);
      } catch (_) {}
      await _prefs?.setString(_keyDeviceId, deviceId);
    }
    return deviceId;
  }

  // Biometric Enrollment State
  Future<bool> isBiometricEnabled() async {
    await init();
    final prefVal = _prefs?.getBool(_keyBiometricEnabled);
    if (prefVal != null) return prefVal;
    try {
      final secVal = await _secureStorage.read(key: _keyBiometricEnabled);
      return secVal == 'true';
    } catch (_) {
      return false;
    }
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await init();
    await _prefs?.setBool(_keyBiometricEnabled, enabled);
    try {
      await _secureStorage.write(
        key: _keyBiometricEnabled,
        value: enabled ? 'true' : 'false',
      );
    } catch (_) {}
  }

  // App Lock on Open and Exit / Resume
  Future<bool> isAppLockEnabled() async {
    await init();
    final prefVal = _prefs?.getBool(_keyAppLockEnabled);
    if (prefVal != null) return prefVal;
    try {
      final secVal = await _secureStorage.read(key: _keyAppLockEnabled);
      if (secVal != null) return secVal == 'true';
    } catch (_) {}
    // Enabled by default once user has biometrics
    return true;
  }

  Future<void> setAppLockEnabled(bool enabled) async {
    await init();
    await _prefs?.setBool(_keyAppLockEnabled, enabled);
    try {
      await _secureStorage.write(
        key: _keyAppLockEnabled,
        value: enabled ? 'true' : 'false',
      );
    } catch (_) {}
  }

  Future<String?> getBiometricUserId() async {
    await init();
    final pref = _prefs?.getString(_keyBiometricUserId);
    if (pref != null) return pref;
    try {
      return await _secureStorage.read(key: _keyBiometricUserId);
    } catch (_) {
      return null;
    }
  }

  Future<void> setBiometricUserId(String? userId) async {
    await init();
    if (userId != null) {
      await _prefs?.setString(_keyBiometricUserId, userId);
      try {
        await _secureStorage.write(key: _keyBiometricUserId, value: userId);
      } catch (_) {}
    } else {
      await _prefs?.remove(_keyBiometricUserId);
      try {
        await _secureStorage.delete(key: _keyBiometricUserId);
      } catch (_) {}
    }
  }

  Future<String?> getBiometricUserName() async {
    await init();
    final pref = _prefs?.getString(_keyBiometricUserName);
    if (pref != null) return pref;
    try {
      return await _secureStorage.read(key: _keyBiometricUserName);
    } catch (_) {
      return null;
    }
  }

  Future<void> setBiometricUserName(String? name) async {
    await init();
    if (name != null) {
      await _prefs?.setString(_keyBiometricUserName, name);
      try {
        await _secureStorage.write(key: _keyBiometricUserName, value: name);
      } catch (_) {}
    } else {
      await _prefs?.remove(_keyBiometricUserName);
      try {
        await _secureStorage.delete(key: _keyBiometricUserName);
      } catch (_) {}
    }
  }

  Future<String?> getBiometricType() async {
    await init();
    final pref = _prefs?.getString(_keyBiometricType);
    if (pref != null) return pref;
    try {
      return await _secureStorage.read(key: _keyBiometricType);
    } catch (_) {
      return null;
    }
  }

  Future<void> setBiometricType(String? type) async {
    await init();
    if (type != null) {
      await _prefs?.setString(_keyBiometricType, type);
      try {
        await _secureStorage.write(key: _keyBiometricType, value: type);
      } catch (_) {}
    } else {
      await _prefs?.remove(_keyBiometricType);
      try {
        await _secureStorage.delete(key: _keyBiometricType);
      } catch (_) {}
    }
  }

  Future<String> getBiometricKeyId() async {
    await init();
    final pref = _prefs?.getString(_keyBiometricKeyId);
    if (pref != null) return pref;
    try {
      final sec = await _secureStorage.read(key: _keyBiometricKeyId);
      return sec ?? 'device-key-v1';
    } catch (_) {
      return 'device-key-v1';
    }
  }

  Future<void> setBiometricKeyId(String keyId) async {
    await init();
    await _prefs?.setString(_keyBiometricKeyId, keyId);
    try {
      await _secureStorage.write(key: _keyBiometricKeyId, value: keyId);
    } catch (_) {}
  }

  Future<bool> hasDismissedBiometricPrompt() async {
    await init();
    return _prefs?.getBool(_keyBiometricDismissed) ?? false;
  }

  Future<void> setDismissedBiometricPrompt(bool dismissed) async {
    await init();
    await _prefs?.setBool(_keyBiometricDismissed, dismissed);
  }

  // Biometric Credential Vault (Secure Keystore Storage)
  Future<void> saveBiometricCredentials(String email, String password) async {
    try {
      await _secureStorage.write(
        key: _keyBiometricLoginEmail,
        value: email.trim(),
      );
      await _secureStorage.write(
        key: _keyBiometricLoginPassword,
        value: password,
      );
    } catch (_) {
      try {
        await _secureStorage.delete(key: _keyBiometricLoginEmail);
        await _secureStorage.delete(key: _keyBiometricLoginPassword);
        await _secureStorage.write(
          key: _keyBiometricLoginEmail,
          value: email.trim(),
        );
        await _secureStorage.write(
          key: _keyBiometricLoginPassword,
          value: password,
        );
      } catch (_) {}
    }
  }

  Future<Map<String, String>?> getBiometricCredentials() async {
    try {
      final email = await _secureStorage.read(key: _keyBiometricLoginEmail);
      final password = await _secureStorage.read(
        key: _keyBiometricLoginPassword,
      );
      if (email != null &&
          email.isNotEmpty &&
          password != null &&
          password.isNotEmpty) {
        return {'email': email, 'password': password};
      }
    } catch (_) {}
    return null;
  }

  Future<bool> hasSavedBiometricCredentials() async {
    final creds = await getBiometricCredentials();
    return creds != null;
  }

  // Clear Session on Logout (Preserves Device ID & Biometrics Registration)
  Future<void> clearSessionKeepBiometrics() async {
    _cachedAccessToken = null;
    await init();
    try {
      await _secureStorage.delete(key: _keyAccessToken);
      await _secureStorage.delete(key: _keyRefreshToken);
    } catch (_) {}
    await _prefs?.remove(_keyUser);
    await _prefs?.remove(_keyLastSync);
    await clearAiData();
  }

  // Clear Biometric Registration (When disabled or revoked)
  Future<void> clearBiometricCredentials() async {
    await init();
    await setBiometricEnabled(false);
    await setBiometricUserId(null);
    await setBiometricUserName(null);
    await setBiometricType(null);
    await _prefs?.remove(_keyBiometricKeyId);
    try {
      await _secureStorage.delete(key: _keyBiometricLoginEmail);
      await _secureStorage.delete(key: _keyBiometricLoginPassword);
    } catch (_) {}
    try {
      await _secureStorage.delete(key: _keyBiometricKeyId);
    } catch (_) {}
  }

  // Full Reset
  Future<void> clearAll() async {
    await init();
    try {
      await _secureStorage.deleteAll();
    } catch (_) {}
    await _prefs?.remove(_keyUser);
    await _prefs?.remove(_keyLastSync);
    await clearAiData();
  }
}
