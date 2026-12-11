import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/config/app_config.dart';

void main() {
  test('reports missing server keys when no config file is given', () {
    expect(AppConfig.fromEnvironment().missingKeys, [
      'SERVER_API_URL',
      'SERVER_CONNECT_PAGE_URL',
      'MERCURE_HUB_URL',
      'OAUTH_CLIENT_ID',
    ]);
  });
}
