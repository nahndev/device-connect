import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/features/printers/data/printers_service.dart';

import '../../fake_http_adapter.dart';

void main() {
  test('syncs printers and returns the server settings', () async {
    final server = {'id': 'p1', 'displayName': 'Quầy', 'enabled': true};
    final adapter = FakeHttpAdapter(
      (_) => jsonBody({
        'printers': [server],
      }),
    );
    final printers = [
      {'id': 'p1', 'windowsName': 'HP', 'status': 'ready'},
    ];

    final result = await PrintersService(fakeApiClient(adapter)).sync(isFull: true, printers: printers);

    expect(result, [server]);
    expect(adapter.requests.single.path, '/printers/sync');
    expect(adapter.requests.single.data, {'full': true, 'printers': printers});
  });
}
