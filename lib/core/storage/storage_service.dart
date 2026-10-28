import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // Token Keys
  static const String _keyAccessToken = 'mti_access_token';
  static const String _keyRefreshToken = 'mti_refresh_token';
  static const String _keyUser = 'mti_user_data';
  static const String _keyLastSync = 'mti_last_sync_timestamp';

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

  // Clear Session on Logout
  Future<void> clearAll() async {
    await init();
    await _secureStorage.deleteAll();
    await _prefs?.remove(_keyUser);
    await _prefs?.remove(_keyLastSync);
  }
}
