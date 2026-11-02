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

  Future<UserModel?> checkAuth() async {
    final token = await _storage.getAccessToken();
    if (token == null || token.isEmpty) return null;

    final cachedUser = await _storage.getUser();
    if (cachedUser != null) {
      return UserModel.fromJson(cachedUser);
    }
    return null;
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
