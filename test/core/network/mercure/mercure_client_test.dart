import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/core/network/mercure/mercure_client.dart';
import 'package:device_connect/core/network/mercure/mercure_event.dart';

import '../../../fake_http_adapter.dart';
import '../../../helpers.dart';

Matcher _throwsCode(String code) => throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  test('subscribes to the topic with the token and Last-Event-ID, then streams events', () async {
    final adapter = FakeHttpAdapter(
      (_) => ResponseBody.fromString(
        ': heartbeat\n\nid: e2\nevent: job.created\ndata: {"jobId":"j1"}\n\n',
        200,
        headers: {
          Headers.contentTypeHeader: ['text/event-stream'],
        },
      ),
    );

    final events = await MercureClient(
      testConfig(),
      httpClientAdapter: adapter,
    ).subscribe(topic: '/connect/c-1', token: 'mt', lastEventId: 'e1');

    expect(await events.toList(), [const MercureEvent(id: 'e2', type: 'job.created', data: '{"jobId":"j1"}')]);
    final request = adapter.requests.single;
    expect(request.uri.toString(), 'https://leaneo.test/.well-known/mercure?topic=%2Fconnect%2Fc-1');
    expect(request.headers['Authorization'], 'Bearer mt');
    expect(request.headers['Last-Event-ID'], 'e1');
  });

  test('a refused token is unauthorized', () {
    final client = MercureClient(
      testConfig(),
      httpClientAdapter: FakeHttpAdapter((_) => ResponseBody.fromString(jsonEncode('Unauthorized'), 401)),
    );
    expect(client.subscribe(topic: '/connect/c-1', token: 'mt'), _throwsCode(ErrorCode.unauthorized));
  });

  test('connection errors mean no network', () {
    final client = MercureClient(
      testConfig(),
      httpClientAdapter: FakeHttpAdapter(
        (options) => throw DioException.connectionError(requestOptions: options, reason: 'offline'),
      ),
    );
    expect(client.subscribe(topic: '/connect/c-1', token: 'mt'), _throwsCode(ErrorCode.noNetwork));
  });
}
