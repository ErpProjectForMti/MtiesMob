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
  bool _isRefreshing = false;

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
          if ((error.type == DioExceptionType.connectionTimeout ||
                  error.type == DioExceptionType.connectionError) &&
              error.requestOptions.baseUrl == ApiConstants.baseUrl &&
              ApiConstants.baseUrl != ApiConstants.fallbackBaseUrl) {
            try {
              final opts = error.requestOptions;
              final fallbackOpts = opts.copyWith(
                baseUrl: ApiConstants.fallbackBaseUrl,
              );
              final fallbackResponse = await dio.fetch(fallbackOpts);
              return handler.resolve(fallbackResponse);
            } catch (_) {}
          }

          // Handle 401 Unauthorized with token refresh
          if (error.response?.statusCode == 401 &&
              error.requestOptions.path != ApiConstants.login &&
              error.requestOptions.path != ApiConstants.refreshToken) {
            if (!_isRefreshing) {
              _isRefreshing = true;
              try {
                final refreshToken = await _storage.getRefreshToken();
                if (refreshToken != null && refreshToken.isNotEmpty) {
                  final refreshResponse = await dio.post(
                    ApiConstants.refreshToken,
                    data: {'refreshToken': refreshToken},
                    options: Options(headers: {'Authorization': ''}),
                  );

                  if (refreshResponse.statusCode == 200 &&
                      refreshResponse.data['success'] == true) {
                    final newAccessToken =
                        refreshResponse.data['data']['accessToken'];
                    final newRefreshToken =
                        refreshResponse.data['data']['refreshToken'];

                    await _storage.saveAccessToken(newAccessToken);
                    if (newRefreshToken != null) {
                      await _storage.saveRefreshToken(newRefreshToken);
                    }

                    // Reconnect SignalR with fresh token if disconnected
                    if (!SignalRService().isConnected) {
                      SignalRService().connect();
                    }

                    // Retry original request with new token
                    final opts = error.requestOptions;
                    opts.headers['Authorization'] = 'Bearer $newAccessToken';
                    final clonedRequest = await dio.request(
                      opts.path,
                      options: Options(
                        method: opts.method,
                        headers: opts.headers,
                      ),
                      data: opts.data,
                      queryParameters: opts.queryParameters,
                    );
                    _isRefreshing = false;
                    return handler.resolve(clonedRequest);
                  } else {
                    await _storage.clearAll();
                    onSessionExpired?.call();
                  }
                } else {
                  await _storage.clearAll();
                  onSessionExpired?.call();
                }
              } catch (e) {
                // Refresh failed: clear storage and expire session
                await _storage.clearAll();
                onSessionExpired?.call();
              } finally {
                _isRefreshing = false;
              }
            }
          }
          return handler.next(error);
        },
      ),
    );
  }
}
