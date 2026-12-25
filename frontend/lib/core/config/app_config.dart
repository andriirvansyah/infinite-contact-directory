/// Konfigurasi lingkungan aplikasi Infinite Contact Directory.
///
/// Penting untuk Android:
/// - Emulator Android Studio: gunakan `http://10.0.2.2:5000/api`
/// - Emulator Genymotion: gunakan `http://10.0.3.2:5000/api`
/// - Perangkat fisik (Wi-Fi lokal): gunakan `http://<IP_KOMPUTER>:5000/api`
/// - Produksi: gunakan `https://api.domain-anda.com/api`
///
/// Jalankan atau build dengan:
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api`
/// `flutter build apk --release --dart-define=API_BASE_URL=https://api.domain-anda.com/api`
class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000/api',
  );
  static const bool isDemoMode = bool.fromEnvironment('DEMO_MODE');
  static const String demoEmail = 'demo@example.com';
  static const String demoPassword = 'Demo1234';
  static const String demoAccessToken = 'offline-demo-access-token';
  static const String demoRefreshToken = 'offline-demo-refresh-token';

  static const int defaultPageSize = 50;
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration searchDebounce = Duration(milliseconds: 350);

  /// Mengembalikan origin server tanpa suffix `/api`, digunakan untuk
  /// membentuk URL penuh file gambar yang tersimpan di `/uploads/...`.
  static String get serverOrigin {
    final trimmed = apiBaseUrl.endsWith('/')
        ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
        : apiBaseUrl;
    if (trimmed.endsWith('/api')) {
      return trimmed.substring(0, trimmed.length - 4);
    }
    return trimmed;
  }

  /// Mengubah path relatif `/uploads/xxx.jpg` menjadi URL absolut.
  static String resolveMediaUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return '';
    final url = rawUrl.trim();
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    if (url.startsWith('/')) {
      return '$serverOrigin$url';
    }
    return '$serverOrigin/$url';
  }
}
