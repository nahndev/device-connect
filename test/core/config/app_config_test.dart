import 'package:flutter_test/flutter_test.dart';
import 'package:leaneo_connect/core/config/app_config.dart';

import '../../helpers.dart';

void main() {
  test('builds the Mercure topic of a Connect', () {
    expect(testConfig().mercureTopic('abc'), '/connect/abc/jobs');
  });

  test('reports missing server keys when no config file is given', () {
    expect(AppConfig.fromEnvironment().missingKeys, contains('API_BASE_URL'));
  });
}
