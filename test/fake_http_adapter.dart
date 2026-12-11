import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:device_connect/core/network/api_client.dart';

import 'helpers.dart';

/// Answers dio requests with [respond] and records them.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(Object? body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

/// The app's API client (test config) answering with [adapter].
ApiClient fakeApiClient(FakeHttpAdapter adapter) => ApiClient(testConfig(), httpClientAdapter: adapter);
