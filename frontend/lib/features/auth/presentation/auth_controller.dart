import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';

enum AuthStatus { initializing, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final int totalContacts;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    required this.status,
    this.user,
    this.totalContacts = 0,
    this.isLoading = false,
    this.errorMessage,
  });

  const AuthState.initializing() : this(status: AuthStatus.initializing);

  const AuthState.unauthenticated({String? errorMessage})
      : this(
          status: AuthStatus.unauthenticated,
          errorMessage: errorMessage,
        );

  const AuthState.authenticated({
    required UserModel user,
    int totalContacts = 0,
  }) : this(
          status: AuthStatus.authenticated,
          user: user,
          totalContacts: totalContacts,
        );

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    int? totalContacts,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      totalContacts: totalContacts ?? this.totalContacts,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    final apiClient = ref.read(apiClientProvider);
    apiClient.onSessionExpired = _handleSessionExpired;
    Future.microtask(checkSession);
    return const AuthState.initializing();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);
  TokenStorage get _storage => ref.read(tokenStorageProvider);

  Future<void> _handleSessionExpired() async {
    await _storage.clearTokens();
    state = const AuthState.unauthenticated(
      errorMessage: 'Sesi Anda telah berakhir. Silakan login kembali.',
    );
  }

  /// Memeriksa token tersimpan saat aplikasi dibuka.
  /// Jika access token kedaluwarsa, interceptor Dio akan otomatis melakukan refresh rotation.
  Future<void> checkSession() async {
    state = const AuthState.initializing();
    try {
      final tokens = await _storage.getTokens();
      if (AppConfig.isDemoMode) {
        if (tokens?.accessToken != AppConfig.demoAccessToken) {
          await _storage.clearTokens();
          state = const AuthState.unauthenticated();
          return;
        }
        final profile = await _repo.me();
        state = AuthState.authenticated(
          user: profile.user,
          totalContacts: profile.totalContacts,
        );
        return;
      }
      if (tokens == null) {
        state = const AuthState.unauthenticated();
        return;
      }

      final profile = await _repo.me();
      state = AuthState.authenticated(
        user: profile.user,
        totalContacts: profile.totalContacts,
      );
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        // Jika offline saat cek awal, jangan langsung menghapus token secara paksa;
        // tampilkan halaman login dengan pesan jaringan agar pengguna bisa coba lagi.
        state = AuthState.unauthenticated(errorMessage: e.message);
      } else {
        await _storage.clearTokens();
        state = const AuthState.unauthenticated();
      }
    } catch (_) {
      await _storage.clearTokens();
      state = const AuthState.unauthenticated();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await _repo.login(email: email, password: password);
      await _storage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      int count = 0;
      try {
        final profile = await _repo.me();
        count = profile.totalContacts;
      } catch (_) {}
      state = AuthState.authenticated(
        user: session.user,
        totalContacts: count,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal login. Silakan coba lagi.',
      );
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await _repo.register(
        name: name,
        email: email,
        password: password,
      );
      await _storage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      state = AuthState.authenticated(
        user: session.user,
        totalContacts: 0,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal mendaftar. Silakan coba lagi.',
      );
      return false;
    }
  }

  Future<void> refreshProfile() async {
    if (state.status != AuthStatus.authenticated) return;
    if (AppConfig.isDemoMode) return;
    try {
      final profile = await _repo.me();
      state = state.copyWith(
        user: profile.user,
        totalContacts: profile.totalContacts,
      );
    } catch (_) {}
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    final refreshToken = await _storage.getRefreshToken();
    await _repo.logout(refreshToken: refreshToken);
    await _storage.clearTokens();
    state = const AuthState.unauthenticated();
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);
