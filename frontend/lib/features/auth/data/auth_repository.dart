import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'auth_models.dart';

class AuthRepository {
  final ApiClient _apiClient;
  final bool _demoMode;

  AuthRepository(this._apiClient, {bool? demoMode})
      : _demoMode = demoMode ?? AppConfig.isDemoMode;

  Future<AuthSessionResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (_demoMode) {
      throw const ApiException(
        message: 'Pendaftaran tidak tersedia di akun demo offline.',
      );
    }
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
        },
        options: Options(extra: {'skipAuth': true}),
      );
      return _parseSession(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AuthSessionResult> login({
    required String email,
    required String password,
  }) async {
    if (_demoMode) {
      if (email.trim().toLowerCase() != AppConfig.demoEmail ||
          password != AppConfig.demoPassword) {
        throw const ApiException(message: 'Email atau password demo salah.');
      }
      return AuthSessionResult(
        user: _demoUser,
        accessToken: AppConfig.demoAccessToken,
        refreshToken: AppConfig.demoRefreshToken,
      );
    }
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': email.trim(),
          'password': password,
        },
        options: Options(extra: {'skipAuth': true}),
      );
      return _parseSession(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AuthSessionResult> refresh({required String refreshToken}) async {
    if (_demoMode) {
      return AuthSessionResult(
        user: _demoUser,
        accessToken: AppConfig.demoAccessToken,
        refreshToken: AppConfig.demoRefreshToken,
      );
    }
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
        options: Options(extra: {'skipAuth': true}),
      );
      return _parseSession(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ProfileResult> me() async {
    if (_demoMode) {
      return ProfileResult(user: _demoUser, totalContacts: 15);
    }
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/auth/me');
      final data = response.data?['data'] as Map<String, dynamic>? ?? {};
      final userJson = data['user'] as Map<String, dynamic>? ?? {};
      final stats = data['stats'] as Map<String, dynamic>? ?? {};
      return ProfileResult(
        user: UserModel.fromJson(userJson),
        totalContacts: (stats['totalContacts'] as num?)?.toInt() ?? 0,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> logout({String? refreshToken}) async {
    if (_demoMode) return;
    try {
      await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/logout',
        data: {
          if (refreshToken != null && refreshToken.isNotEmpty)
            'refreshToken': refreshToken,
        },
      );
    } on DioException {
      // Logout tetap membersihkan token lokal meskipun jaringan sedang offline.
    }
  }

  static const UserModel _demoUser = UserModel(
    id: 'offline-demo-user',
    name: 'Pengguna Demo',
    email: AppConfig.demoEmail,
  );

  AuthSessionResult _parseSession(Map<String, dynamic>? body) {
    final data = body?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ApiException(message: 'Respons autentikasi tidak valid.');
    }
    final userJson = data['user'] as Map<String, dynamic>? ?? {};
    final accessToken = (data['accessToken'] ?? '').toString();
    final refreshToken = (data['refreshToken'] ?? '').toString();
    if (accessToken.isEmpty || refreshToken.isEmpty) {
      throw const ApiException(message: 'Token autentikasi tidak lengkap.');
    }
    return AuthSessionResult(
      user: UserModel.fromJson(userJson),
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});
