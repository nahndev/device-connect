import 'package:device_connect/core/network/mercure/mercure_contract.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('topic is one per Connect', () {
    expect(
      MercureContract.topic('0b6f6c1e-0000-4000-8000-000000000001'),
      '/connect/0b6f6c1e-0000-4000-8000-000000000001',
    );
  });
}
