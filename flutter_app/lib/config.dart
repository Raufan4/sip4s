class AppConfig {
  /// Alamat backend. Ubah saat build:
  ///   flutter run --dart-define=API_URL=http://192.168.1.10:3000
  /// 10.0.2.2 = localhost komputer jika memakai emulator Android.
  static const String baseUrl = String.fromEnvironment('API_URL',
      defaultValue: 'http://192.168.1.4:3000');
}
