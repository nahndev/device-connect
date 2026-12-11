/// Build-time configuration (spec §4.3), injected with
/// `--dart-define-from-file=config/<env>.env`. Not editable by end users.
class AppConfig {
  const AppConfig({
    required this.env,
    required this.serverApiUrl,
    required this.serverConnectPageUrl,
    required this.mercureHubUrl,
    required this.oauthClientId,
    this.appVersion = '',
  });

  factory AppConfig.fromEnvironment() => const AppConfig(
    env: String.fromEnvironment('ENV'),
    serverApiUrl: String.fromEnvironment('SERVER_API_URL'),
    serverConnectPageUrl: String.fromEnvironment('SERVER_CONNECT_PAGE_URL'),
    mercureHubUrl: String.fromEnvironment('MERCURE_HUB_URL'),
    oauthClientId: String.fromEnvironment('OAUTH_CLIENT_ID'),
    appVersion: String.fromEnvironment('FLUTTER_BUILD_NAME'),
  );

  final String env;

  /// Root of the Connect API, prefix included (e.g. `https://www.leaneo.com/api/connect`).
  final String serverApiUrl;

  /// Web page for browser pairing (OAuth + PKCE).
  final String serverConnectPageUrl;
  final String mercureHubUrl;

  /// Client id Leaneo registered for browser pairing (OAuth + PKCE).
  final String oauthClientId;

  /// Set by `flutter build` / `flutter run` from the pubspec version.
  final String appVersion;

  /// Missing required keys, e.g. when run without `--dart-define-from-file`.
  List<String> get missingKeys => [
    if (serverApiUrl.isEmpty) 'SERVER_API_URL',
    if (serverConnectPageUrl.isEmpty) 'SERVER_CONNECT_PAGE_URL',
    if (mercureHubUrl.isEmpty) 'MERCURE_HUB_URL',
    if (oauthClientId.isEmpty) 'OAUTH_CLIENT_ID',
  ];
}
