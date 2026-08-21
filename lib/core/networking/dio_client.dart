import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../errors/app_exception.dart';
import '../storage/secure_token_store.dart';

/// Builds the shared [Dio] instance: base URL, timeouts, bearer token
/// injection and Problem Details -> [AppException] mapping.
class DioClient {
  DioClient({
    required SecureTokenStore tokenStore,
    Future<bool> Function()? onRefresh,
  }) : _tokenStore = tokenStore,
       _onRefresh = onRefresh {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: const {'Accept': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStore.readAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          // A single refresh attempt on 401, then replay the original request.
          if (error.response?.statusCode == 401 && _onRefresh != null) {
            final refreshed = await _onRefresh();
            if (refreshed) {
              try {
                final retried = await dio.fetch(error.requestOptions);
                return handler.resolve(retried);
              } on DioException catch (e) {
                return handler.reject(e);
              }
            }
          }
          handler.reject(error);
        },
      ),
    );
  }

  late final Dio dio;
  final SecureTokenStore _tokenStore;
  final Future<bool> Function()? _onRefresh;

  /// Translates a [DioException] into the app-level error type.
  static AppException mapError(Object error) {
    if (error is AppException) return error;
    if (error is! DioException) return AppException.unknown;

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.connectionError:
        return AppException.network;
      default:
        break;
    }

    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      return AppException(
        code: (data['code'] as String?) ?? 'HTTP_${error.response?.statusCode}',
        message: data['detail'] as String? ?? data['title'] as String?,
        statusCode: error.response?.statusCode,
        traceId: data['traceId'] as String?,
      );
    }
    return AppException(
      code: 'HTTP_${error.response?.statusCode ?? 'UNKNOWN'}',
      statusCode: error.response?.statusCode,
    );
  }
}
