import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../storage/token_storage.dart';

typedef SessionExpiredCallback = Future<void> Function();

class ApiClient {
  final Dio dio;
  final Dio _refreshDio;
  final TokenStorage tokenStorage;
  SessionExpiredCallback? onSessionExpired;

  Completer<bool>? _refreshCompleter;

  ApiClient({
    required this.tokenStorage,
    this.onSessionExpired,
    String? baseUrl,
  })  : dio = Dio(
          BaseOptions(
            baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
            connectTimeout: AppConfig.connectTimeout,
            receiveTimeout: AppConfig.receiveTimeout,
            headers: const {'Accept': 'application/json'},
          ),
        ),
        _refreshDio = Dio(
          BaseOptions(
            baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
            connectTimeout: AppConfig.connectTimeout,
            receiveTimeout: AppConfig.receiveTimeout,
            headers: const {'Accept': 'application/json'},
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onError: _onError,
      ),
    );
  }

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final skipAuth = options.extra['skipAuth'] == true;
    if (!skipAuth) {
      final token = await tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  Future<void> _onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final req = err.requestOptions;
    final status = err.response?.statusCode;
    final isAuthEndpoint = req.path.startsWith('/auth/login') ||
        req.path.startsWith('/auth/register') ||
        req.path.startsWith('/auth/refresh');
    final alreadyRetried = req.extra['retried'] == true;

    if (status == 401 && !isAuthEndpoint && !alreadyRetried) {
      final refreshed = await _tryRefreshToken();
      if (refreshed) {
        final newAccess = await tokenStorage.getAccessToken();
        if (newAccess != null && newAccess.isNotEmpty) {
          req.headers['Authorization'] = 'Bearer $newAccess';
          req.extra['retried'] = true;
          try {
            final retryResponse = await dio.fetch<dynamic>(req);
            return handler.resolve(retryResponse);
          } on DioException catch (retryErr) {
            return handler.next(retryErr);
          }
        }
      } else {
        await tokenStorage.clearTokens();
        if (onSessionExpired != null) {
          await onSessionExpired!();
        }
      }
    }

    handler.next(err);
  }

  /// Synchronizes concurrent 401 responses so only ONE refresh call hits the server,
  /// preventing refresh-token rotation reuse detection from triggering falsely.
  Future<bool> _tryRefreshToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<bool>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        completer.complete(false);
        return false;
      }

      final response = await _refreshDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );

      final data = response.data?['data'] as Map<String, dynamic>?;
      final newAccess = data?['accessToken']?.toString();
      final newRefresh = data?['refreshToken']?.toString();

      if (newAccess != null &&
          newAccess.isNotEmpty &&
          newRefresh != null &&
          newRefresh.isNotEmpty) {
        await tokenStorage.saveTokens(
          accessToken: newAccess,
          refreshToken: newRefresh,
        );
        completer.complete(true);
        return true;
      }

      completer.complete(false);
      return false;
    } catch (_) {
      completer.complete(false);
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(tokenStorageProvider);
  return ApiClient(tokenStorage: storage);
});
