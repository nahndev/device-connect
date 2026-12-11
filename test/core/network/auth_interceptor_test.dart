import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/auth/token_provider.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/core/network/api_client.dart';
import 'package:device_connect/core/network/services/device_service.dart';

import '../../fake_http_adapter.dart';
import '../../fakes.dart';
import '../../helpers.dart';

Matcher _throwsCode(String code) => throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  late int tokenCount;
  late ResponseBody Function(RequestOptions options) respondJobs;
  late FakeHttpAdapter adapter;
  late ApiClient api;
  late TokenProvider tokens;

  setUp(() {
    tokenCount = 0;
    respondJobs = (_) => jsonBody({'jobs': []});
    adapter = FakeHttpAdapter(
      (options) => switch (options.path) {
        '/token' => jsonBody({'access_token': 'at-${++tokenCount}', 'expires_in': 900, 'mercure_token': 'mt'}),
        _ => respondJobs(options),
      },
    );
    api = fakeApiClient(adapter);
    tokens = TokenProvider(DeviceService(api), FakeDeviceKey(), FakeCredentialsStore(testCredentials), testConfig());
    api.authenticate(tokens);
  });

  List<RequestOptions> jobRequests() => adapter.requests.where((r) => r.path == '/jobs').toList();

  test('adds the Bearer access token', () async {
    await api.get<Map<String, Object?>>('/jobs');

    expect(jobRequests().single.headers['Authorization'], 'Bearer at-1');
  });

  test('public calls carry no token', () async {
    await api.post<Map<String, Object?>>('/jobs', isPublic: true);

    expect(tokenCount, 0);
    expect(jobRequests().single.headers['Authorization'], isNull);
  });

  test('renews the token and retries once after a 401', () async {
    final sentTokens = <Object?>[];
    respondJobs = (options) {
      sentTokens.add(options.headers['Authorization']);
      return sentTokens.length == 1 ? jsonBody({'error': 'TOKEN_EXPIRED'}, 401) : jsonBody({'jobs': []});
    };

    expect(await api.get<Map<String, Object?>>('/jobs'), {'jobs': []});
    expect(sentTokens, ['Bearer at-1', 'Bearer at-2']);
  });

  test('gives up after the retry', () async {
    respondJobs = (_) => jsonBody({'error': 'TOKEN_EXPIRED'}, 401);

    await expectLater(api.get<Map<String, Object?>>('/jobs'), _throwsCode(ErrorCode.unknown));
    expect(jobRequests(), hasLength(2));
  });

  test('a revoked device is reported, not retried', () async {
    respondJobs = (_) => jsonBody({'error': 'DEVICE_REVOKED', 'message': 'x'}, 401);
    final revocations = tokens.revocations.toList();

    await expectLater(api.get<Map<String, Object?>>('/jobs'), _throwsCode(ErrorCode.deviceRevoked));
    await tokens.dispose();

    expect(jobRequests(), hasLength(1));
    expect(await revocations, hasLength(1));
  });

  test('a token failure keeps its error code', () async {
    final offline = fakeApiClient(
      FakeHttpAdapter((options) => throw DioException.connectionError(requestOptions: options, reason: 'offline')),
    );
    offline.authenticate(
      TokenProvider(DeviceService(offline), FakeDeviceKey(), FakeCredentialsStore(testCredentials), testConfig()),
    );

    expect(offline.get<void>('/jobs'), _throwsCode(ErrorCode.noNetwork));
  });
}
