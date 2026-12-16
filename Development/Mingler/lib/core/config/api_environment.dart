enum ApiEnvironment {
  production(baseUrl: 'https://gomingle-api.vercel.app/mingler/api/v1/'),
  // Staging uses the live API until a separate staging API exists.
  staging(baseUrl: 'https://gomingle-api.vercel.app/mingler/api/v1/'),
  // The Android emulator reaches the computer's localhost at 10.0.2.2.
  development(baseUrl: 'http://10.0.2.2:4000/mingler/api/v1/');

  const ApiEnvironment({required this.baseUrl});

  /// Default API address for this flavor. Override it at build time with
  /// `--dart-define=API_BASE_URL=https://...` (see [resolvedBaseUrl]).
  final String baseUrl;

  static const String _baseUrlOverride = String.fromEnvironment('API_BASE_URL');

  /// The URL requests are sent to: the `API_BASE_URL` dart-define when given,
  /// otherwise this flavor's [baseUrl]. Always ends with a slash.
  String get resolvedBaseUrl {
    final url = _baseUrlOverride.isNotEmpty ? _baseUrlOverride : baseUrl;
    return url.endsWith('/') ? url : '$url/';
  }

  /// GoMingle's Google OAuth web client (the same one as the Partner Portal):
  /// Google issues the app's ID tokens for it, and the API checks them against
  /// `GOOGLE_CLIENT_ID`. Not a secret. Override with
  /// `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '483850760291-kjohootvqma8k2p3gpfme54tid7ekthc.apps.googleusercontent.com',
  );

  bool get isProduction => this == ApiEnvironment.production;
  bool get isStaging => this == ApiEnvironment.staging;
  bool get isDevelopment => this == ApiEnvironment.development;

  static ApiEnvironment current = ApiEnvironment.development;
}
