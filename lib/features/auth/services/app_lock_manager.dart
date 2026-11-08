import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/storage/storage_service.dart';
import 'biometric_auth_service.dart';

class AppLockManager with WidgetsBindingObserver {
  static final AppLockManager _instance = AppLockManager._internal();
  factory AppLockManager() => _instance;
  AppLockManager._internal();

  final StorageService _storage = StorageService();
  final BiometricAuthService _biometricService = BiometricAuthService();

  final ValueNotifier<bool> isLockedNotifier = ValueNotifier<bool>(false);

  bool _isInitialized = false;
  bool _isAuthenticating = false;
  bool isExemptFromLock = false;
  DateTime? _pausedAt;
  DateTime? _lastAuthenticatedAt;

  // 30 seconds grace period to prevent immediate re-locking
  static const Duration gracePeriod = Duration(seconds: 30);

  bool get isLocked => isLockedNotifier.value;
  bool get isAuthenticating => _isAuthenticating;

  void initialize() {
    if (_isInitialized) return;
    _isInitialized = true;
    WidgetsBinding.instance.addObserver(this);
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _isInitialized = false;
  }

  /// Call whenever user successfully authenticates (login, biometric, or app lock)
  void notifyAuthenticated() {
    _lastAuthenticatedAt = DateTime.now();
    isExemptFromLock = true;
    _pausedAt = null;
    unlock();
  }

  /// Reset all lock and authentication state (e.g. on logout)
  void reset() {
    _lastAuthenticatedAt = null;
    _pausedAt = null;
    isExemptFromLock = false;
    _isAuthenticating = false;
    unlock();
  }

  /// Check whether the app should be locked on initial launch
  Future<void> checkInitialLock() async {
    // If user authenticated recently (within grace period), do NOT lock
    if (_lastAuthenticatedAt != null &&
        DateTime.now().difference(_lastAuthenticatedAt!) < gracePeriod) {
      return;
    }

    final hasUser = (await _storage.getUser()) != null;
    final token = await _storage.getAccessToken();
    if (hasUser && token != null && token.isNotEmpty) {
      final supported = await _biometricService.isBiometricsSupportedOnDevice();
      final enabled = await _storage.isBiometricEnabled();
      final appLock = await _storage.isAppLockEnabled();

      if (supported && (enabled || appLock)) {
        lock();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // CRITICAL: If the biometric prompt itself is on-screen, ignore lifecycle changes!
    if (_isAuthenticating || isExemptFromLock) {
      if (state == AppLifecycleState.resumed) {
        isExemptFromLock = false;
        _pausedAt = null;
      }
      return;
    }

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      _handleAppResumed();
    }
  }

  Future<void> _handleAppResumed() async {
    if (_isAuthenticating) return;

    if (isExemptFromLock) {
      isExemptFromLock = false;
      _pausedAt = null;
      return;
    }

    final pausedTime = _pausedAt;
    _pausedAt = null;

    // 1. If user recently authenticated within grace period, skip lock
    if (_lastAuthenticatedAt != null &&
        DateTime.now().difference(_lastAuthenticatedAt!) < gracePeriod) {
      debugPrint('[AppLockManager] Within grace period (<30s). Skipping lock.');
      return;
    }

    // 2. If app was paused for less than 15s (e.g. system dialog or notification shade peek), skip lock
    if (pausedTime != null &&
        DateTime.now().difference(pausedTime).inSeconds < 15) {
      debugPrint('[AppLockManager] Pause was momentary (<15s). Skipping lock.');
      return;
    }

    if (pausedTime != null || isLockedNotifier.value) {
      final hasUser = (await _storage.getUser()) != null;
      final token = await _storage.getAccessToken();
      if (hasUser && token != null && token.isNotEmpty) {
        final supported =
            await _biometricService.isBiometricsSupportedOnDevice();
        final enabled = await _storage.isBiometricEnabled();
        final appLock = await _storage.isAppLockEnabled();

        if (supported && (enabled || appLock)) {
          lock();
        }
      }
    }
  }

  void lock() {
    if (!isLockedNotifier.value) {
      isLockedNotifier.value = true;
    }
  }

  void unlock() {
    if (isLockedNotifier.value) {
      isLockedNotifier.value = false;
    }
  }

  Future<bool> unlockWithBiometrics() async {
    if (_isAuthenticating) return false;
    _isAuthenticating = true;

    try {
      final success = await _biometricService.authenticateLocally(
        reason: 'يرجى تأكيد البصمة للوصول إلى منظومة MTI',
      );
      if (success) {
        notifyAuthenticated();
        return true;
      }
      return false;
    } finally {
      _isAuthenticating = false;
    }
  }
}
