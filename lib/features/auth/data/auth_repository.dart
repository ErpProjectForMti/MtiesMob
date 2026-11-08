import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/storage_service.dart';
import '../services/biometric_auth_service.dart';
import 'user_model.dart';

class AuthRepository {
  final DioClient _dioClient = DioClient();
  final StorageService _storage = StorageService();
  final BiometricAuthService _biometricAuthService = BiometricAuthService();

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final deviceId = await _storage.getOrCreateDeviceId();
      final deviceInfo =
          Platform.isAndroid
              ? 'Android Mobile (${Platform.operatingSystemVersion})'
              : (Platform.isIOS
                  ? 'iOS Device (${Platform.operatingSystemVersion})'
                  : 'Flutter Mobile Client');

      final response = await _dioClient.dio.post(
        ApiConstants.login,
        data: {
          'identifier': email.trim(),
          'email': email.trim(),
          'password': password,
          'deviceId': deviceId,
          'deviceInfo': deviceInfo,
        },
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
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
        await _storage.saveBiometricCredentials(email, password);
        await _storage.setBiometricUserId(user.id);
        await _storage.setBiometricUserName(user.fullName);
        await _storage.setBiometricEnabled(true);
        await _storage.setAppLockEnabled(true);

        return user;
      } else {
        final message = response.data['message'] ?? 'فشل تسجيل الدخول';
        throw Exception(message);
      }
    } on DioException catch (e) {
      final serverMsg = e.response?.data?['message'];
      if (serverMsg != null) {
        if (serverMsg.toString().toLowerCase().contains(
          'invalid credentials',
        )) {
          throw Exception('اسم المستخدم أو كلمة المرور غير صحيحة');
        }
        throw Exception(serverMsg.toString());
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw Exception(
          'تعذر الاتصال بخادم MTI، يرجى التأكد من اتصال الإنترنت.',
        );
      }
      throw Exception('تعذر الاتصال بالخادم. يرجى التحقق من الشبكة.');
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<UserModel?> loginWithBiometrics() async {
    return await _biometricAuthService.loginWithBiometrics();
  }

  bool _isTokenExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final resp = utf8.decode(base64Url.decode(normalized));
      final data = json.decode(resp);
      if (data is Map<String, dynamic> && data['exp'] != null) {
        final exp = DateTime.fromMillisecondsSinceEpoch(
          (data['exp'] as int) * 1000,
        );
        // If expired or expires within next 2 minutes
        return DateTime.now().isAfter(exp.subtract(const Duration(minutes: 2)));
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<UserModel?> checkAuth() async {
    final token = await _storage.getAccessToken();
    if (token == null || token.isEmpty) return null;

    final cachedUser = await _storage.getUser();
    if (cachedUser == null) return null;

    // Proactive JWT Expiry Verification:
    // If the access token is already expired, refresh it quietly before starting services
    if (_isTokenExpired(token)) {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        try {
          final refreshResponse = await _dioClient.dio.post(
            ApiConstants.refreshToken,
            data: {'refreshToken': refreshToken},
            options: Options(headers: {'Authorization': ''}),
          );
          if (refreshResponse.statusCode == 200 &&
              refreshResponse.data['success'] == true) {
            final newAccessToken = refreshResponse.data['data']['accessToken'];
            final newRefreshToken =
                refreshResponse.data['data']['refreshToken'];
            await _storage.saveAccessToken(newAccessToken);
            if (newRefreshToken != null) {
              await _storage.saveRefreshToken(newRefreshToken);
            }
            return UserModel.fromJson(cachedUser);
          }
        } catch (_) {
          // Token session expired on backend; clear session quietly without 401 avalanche
          await _storage.clearSessionKeepBiometrics();
          return null;
        }
      } else {
        await _storage.clearSessionKeepBiometrics();
        return null;
      }
    }

    return UserModel.fromJson(cachedUser);
  }

  Future<void> logout() async {
    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken != null) {
        await _dioClient.dio.post(
          ApiConstants.logout,
          data: {'refreshToken': refreshToken},
        );
      }
    } catch (_) {}
    // Preserves biometric enrollment so the user can easily log in next time with fingerprint/Face ID
    await _storage.clearSessionKeepBiometrics();
  }
}
