import 'dart:async';
import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../storage/storage_service.dart';
import 'signalr_service.dart';

class DioClient {
  static final DioClient _instance = DioClient._internal();
  factory DioClient() => _instance;

  static void Function()? onSessionExpired;

  late final Dio dio;
  final StorageService _storage = StorageService();
  Completer<String?>? _refreshCompleter;

  static bool _isIdempotentRequest(RequestOptions opts) {
    final method = opts.method.toUpperCase();
    return method == 'GET' ||
        method == 'HEAD' ||
        opts.headers.containsKey('Idempotency-Key');
  }

  DioClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 25),
        receiveTimeout: const Duration(seconds: 25),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Skip auth header for login
          if (options.path == ApiConstants.login) {
            return handler.next(options);
          }

          final token = await _storage.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          // If connection to primary domain failed, fallback to secondary server
          // ONLY for idempotent requests (GET/HEAD or explicit Idempotency-Key).
          if ((error.type == DioExceptionType.connectionTimeout ||
                  error.type == DioExceptionType.connectionError) &&
              error.requestOptions.baseUrl == ApiConstants.baseUrl &&
              ApiConstants.baseUrl != ApiConstants.fallbackBaseUrl &&
              error.requestOptions.extra['_retriedFallback'] != true &&
              _isIdempotentRequest(error.requestOptions)) {
            try {
              final opts = error.requestOptions;
              final fallbackOpts = opts.copyWith(
                baseUrl: ApiConstants.fallbackBaseUrl,
                extra: {...opts.extra, '_retriedFallback': true},
              );
              final fallbackResponse = await dio.fetch(fallbackOpts);
              return handler.resolve(fallbackResponse);
            } catch (_) {}
          }

          // Handle 401 Unauthorized with single-flight queued token refresh
          if (error.response?.statusCode == 401 &&
              error.requestOptions.path != ApiConstants.login &&
              error.requestOptions.path != ApiConstants.refreshToken &&
              error.requestOptions.extra['_retriedAuth'] != true) {
            final newToken = await _refreshAccessToken();
            if (newToken != null && newToken.isNotEmpty) {
              try {
                final opts = error.requestOptions;
                opts.headers['Authorization'] = 'Bearer $newToken';
                opts.extra['_retriedAuth'] = true;
                final clonedRequest = await dio.fetch(opts);
                return handler.resolve(clonedRequest);
              } on DioException catch (retryError) {
                return handler.next(retryError);
              }
            }
          }
          return handler.next(error);
        },
      ),
    );
  }

  Future<String?> _refreshAccessToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await _storage.clearSessionKeepBiometrics();
        onSessionExpired?.call();
        completer.complete(null);
        return null;
      }

      final refreshResponse = await dio.post(
        ApiConstants.refreshToken,
        data: {'refreshToken': refreshToken},
        options: Options(headers: {'Authorization': ''}),
      );

      if (refreshResponse.statusCode == 200 &&
          refreshResponse.data['success'] == true) {
        final newAccessToken =
            refreshResponse.data['data']['accessToken']?.toString();
        final newRefreshToken =
            refreshResponse.data['data']['refreshToken']?.toString();

        if (newAccessToken != null && newAccessToken.isNotEmpty) {
          await _storage.saveAccessToken(newAccessToken);
          if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
            await _storage.saveRefreshToken(newRefreshToken);
          }

          // Reconnect SignalR with fresh token if disconnected
          if (!SignalRService().isConnected) {
            SignalRService().connect();
          }

          completer.complete(newAccessToken);
          return newAccessToken;
        }
      }

      await _storage.clearSessionKeepBiometrics();
      onSessionExpired?.call();
      completer.complete(null);
      return null;
    } catch (_) {
      await _storage.clearSessionKeepBiometrics();
      onSessionExpired?.call();
      if (!completer.isCompleted) {
        completer.complete(null);
      }
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }
}
