/// Set at build time, e.g.
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8001        (Android emulator)
///   flutter build apk --dart-define=API_BASE_URL=https://loans.example.com
class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8001',
  );

  /// Shown under "Talk to us". Placeholders until the real support line is set.
  static const supportPhone = String.fromEnvironment(
    'SUPPORT_PHONE',
    defaultValue: '+91 00000 00000',
  );
  static const supportEmail = String.fromEnvironment(
    'SUPPORT_EMAIL',
    defaultValue: 'support@example.com',
  );
}
