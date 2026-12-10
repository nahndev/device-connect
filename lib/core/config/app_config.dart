/// Build-time configuration (spec §4.3), injected with
/// `--dart-define-from-file=config/<env>.env`. Not editable by end users.
class AppConfig {
  const AppConfig({
    required this.env,
    required this.webBaseUrl,
    required this.apiBaseUrl,
    required this.mercureHubUrl,
    required this.endpointPair,
    required this.endpointConnectPage,
    required this.endpointToken,
    required this.endpointJobDetail,
    required this.endpointJobStatus,
    required this.endpointPrintersSync,
    required this.mercureTopicFormat,
    required this.mercureEventNewJob,
    required this.mercureEventConfigChanged,
    required this.pairingCodeLength,
    required this.pairingCodeAlphabet,
    required this.pairingCodeGroupSize,
    required this.apiDataVersion,
    required this.deepLinkScheme,
    required this.deepLinkCallbackPath,
    required this.oauthClientId,
    required this.oauthScope,
    required this.connectTimeout,
    required this.reconnectMaxDelay,
    this.appVersion = '',
  });

  factory AppConfig.fromEnvironment() => const AppConfig(
    env: String.fromEnvironment('ENV'),
    webBaseUrl: String.fromEnvironment('WEB_BASE_URL'),
    apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
    mercureHubUrl: String.fromEnvironment('MERCURE_HUB_URL'),
    endpointPair: String.fromEnvironment('ENDPOINT_PAIR'),
    endpointConnectPage: String.fromEnvironment('ENDPOINT_CONNECT_PAGE'),
    endpointToken: String.fromEnvironment('ENDPOINT_TOKEN'),
    endpointJobDetail: String.fromEnvironment('ENDPOINT_JOB_DETAIL'),
    endpointJobStatus: String.fromEnvironment('ENDPOINT_JOB_STATUS'),
    endpointPrintersSync: String.fromEnvironment('ENDPOINT_PRINTERS_SYNC'),
    mercureTopicFormat: String.fromEnvironment('MERCURE_TOPIC_FORMAT', defaultValue: '/connect/{connectId}/jobs'),
    mercureEventNewJob: String.fromEnvironment('MERCURE_EVENT_NEW_JOB'),
    mercureEventConfigChanged: String.fromEnvironment('MERCURE_EVENT_CONFIG_CHANGED'),
    pairingCodeLength: int.fromEnvironment('PAIRING_CODE_LENGTH', defaultValue: 9),
    pairingCodeAlphabet: String.fromEnvironment(
      'PAIRING_CODE_ALPHABET',
      defaultValue: '0123456789ABCDEFGHJKMNPQRSTVWXYZ',
    ),
    pairingCodeGroupSize: int.fromEnvironment('PAIRING_CODE_GROUP_SIZE', defaultValue: 3),
    apiDataVersion: String.fromEnvironment('API_DATA_VERSION', defaultValue: '1'),
    deepLinkScheme: String.fromEnvironment('DEEP_LINK_SCHEME', defaultValue: 'leaneo-connect'),
    deepLinkCallbackPath: String.fromEnvironment('DEEP_LINK_CALLBACK_PATH', defaultValue: '/auth'),
    oauthClientId: String.fromEnvironment('OAUTH_CLIENT_ID'),
    oauthScope: String.fromEnvironment('OAUTH_SCOPE'),
    connectTimeout: Duration(seconds: int.fromEnvironment('CONNECT_TIMEOUT_SECONDS', defaultValue: 30)),
    reconnectMaxDelay: Duration(seconds: int.fromEnvironment('RECONNECT_MAX_DELAY_SECONDS', defaultValue: 60)),
    appVersion: String.fromEnvironment('FLUTTER_BUILD_NAME'),
  );

  final String env;
  final String webBaseUrl;
  final String apiBaseUrl;
  final String mercureHubUrl;
  final String endpointPair;
  final String endpointConnectPage;
  final String endpointToken;
  final String endpointJobDetail;
  final String endpointJobStatus;
  final String endpointPrintersSync;
  final String mercureTopicFormat;
  final String mercureEventNewJob;
  final String mercureEventConfigChanged;
  final int pairingCodeLength;
  final String pairingCodeAlphabet;
  final int pairingCodeGroupSize;
  final String apiDataVersion;
  final String deepLinkScheme;
  final String deepLinkCallbackPath;
  final String oauthClientId;
  final String oauthScope;
  final Duration connectTimeout;
  final Duration reconnectMaxDelay;

  /// Set by `flutter build` / `flutter run` from the pubspec version.
  final String appVersion;

  /// Missing required keys, e.g. when run without `--dart-define-from-file`.
  List<String> get missingKeys => [
    if (webBaseUrl.isEmpty) 'WEB_BASE_URL',
    if (apiBaseUrl.isEmpty) 'API_BASE_URL',
    if (mercureHubUrl.isEmpty) 'MERCURE_HUB_URL',
  ];

  String mercureTopic(String connectId) => mercureTopicFormat.replaceAll('{connectId}', connectId);
}
