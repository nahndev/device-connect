import 'package:device_connect/core/config/app_config.dart';

AppConfig testConfig() => const AppConfig(
  env: 'test',
  serverApiUrl: 'https://leaneo.test/api/connect',
  serverConnectPageUrl: 'https://leaneo.test/settings/printing/connect',
  mercureHubUrl: 'https://leaneo.test/.well-known/mercure',
  oauthClientId: 'leaneo-connect',
);
