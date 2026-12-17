/// Konfigurasi runtime aplikasi mobile ZISWAF Masjid Al Falah.
/// Endpoint API wajib disuntikkan melalui `--dart-define=API_BASE_URL=...`.
abstract final class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );

  static String get normalizedApiBaseUrl =>
      apiBaseUrl.endsWith('/') ? apiBaseUrl.substring(0, apiBaseUrl.length - 1) : apiBaseUrl;

  static const Duration connectTimeout = Duration(seconds: 15);
}
