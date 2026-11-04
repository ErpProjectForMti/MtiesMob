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

  bool get isLocked => isLockedNotifier.value;

  void initialize() {
    if (_isInitialized) return;
    _isInitialized = true;
    WidgetsBinding.instance.addObserver(this);
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _isInitialized = false;
  }

  /// Check whether the app should be locked on initial launch
  Future<void> checkInitialLock() async {
    final hasUser = (await _storage.getUser()) != null;
    final token = await _storage.getAccessToken();
    if (hasUser && token != null && token.isNotEmpty) {
      final supported = await _biometricService.isBiometricsSupportedOnDevice();
      final enabled = await _storage.isBiometricEnabled();
      final appLock = await _storage.isAppLockEnabled();

      if (supported && (enabled || appLock)) {
        lock();
        // Automatically prompt for biometric authentication
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unlockWithBiometrics();
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      if (!isExemptFromLock) {
        _pausedAt = DateTime.now();
        // Immediately protect the UI
        _checkAndLockImmediately();
      }
    } else if (state == AppLifecycleState.resumed) {
      _handleAppResumed();
    }
  }

  Future<void> _checkAndLockImmediately() async {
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

  Future<void> _handleAppResumed() async {
    if (isExemptFromLock) {
      isExemptFromLock = false;
      _pausedAt = null;
      return;
    }

    final pausedTime = _pausedAt;
    _pausedAt = null;

    if (pausedTime != null || isLockedNotifier.value) {
      final hasUser = (await _storage.getUser()) != null;
      final token = await _storage.getAccessToken();
      if (hasUser && token != null && token.isNotEmpty) {
        final supported = await _biometricService.isBiometricsSupportedOnDevice();
        final enabled = await _storage.isBiometricEnabled();
        final appLock = await _storage.isAppLockEnabled();

        if (supported && (enabled || appLock)) {
          lock();
          // Short delay to allow activity to settle before showing native BiometricPrompt
          Future.delayed(const Duration(milliseconds: 300), () {
            unlockWithBiometrics();
          });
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
        unlock();
        return true;
      }
      return false;
    } finally {
      _isAuthenticating = false;
    }
  }
}

