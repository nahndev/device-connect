import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/features/pairing/data/oauth_flow.dart';

import '../../helpers.dart';

Matcher _throwsCode(String code) => throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  late StreamController<Uri> links;
  late List<Uri> launched;
  late bool canLaunch;
  late OAuthFlow flow;

  setUp(() {
    links = StreamController<Uri>.broadcast();
    launched = [];
    canLaunch = true;
    flow = OAuthFlow(
      testConfig(),
      links: links.stream,
      launch: (url) async {
        launched.add(url);
        return canLaunch;
      },
    );
  });

  tearDown(() => links.close());

  /// Starts the flow, then answers like the browser would, with the launched `state` unless [state] is given.
  Future<BrowserAuthorization> answer(String query, {String? state}) async {
    final result = flow.authorize();
    await Future<void>.delayed(Duration.zero);
    links.add(Uri.parse('leaneo-connect:/auth?$query&state=${state ?? launched.single.queryParameters['state']}'));
    return result;
  }

  test('opens the connect page with client id, redirect, scope, state and S256 challenge', () async {
    unawaited(flow.authorize().catchError((Object _) => (authorizationCode: '', codeVerifier: '', redirectUri: '')));
    await Future<void>.delayed(Duration.zero);
    flow.cancel();

    final url = launched.single;
    expect(url.replace(query: '').toString(), 'https://leaneo.test/settings/printing/connect?');
    expect(url.queryParameters, {
      'response_type': 'code',
      'client_id': 'leaneo-connect',
      'redirect_uri': 'leaneo-connect:/auth',
      'scope': 'print',
      'state': isNotEmpty,
      'code_challenge': matches(RegExp(r'^[A-Za-z0-9_-]{43}$')),
      'code_challenge_method': 'S256',
    });
  });

  test('returns the code and verifier when the browser comes back with the same state', () async {
    final authorization = await answer('code=auth-1');

    expect(authorization.authorizationCode, 'auth-1');
    expect(authorization.redirectUri, 'leaneo-connect:/auth');
    expect(authorization.codeVerifier, hasLength(43));
  });

  test('accepts the callback written as leaneo-connect://auth', () async {
    final result = flow.authorize();
    await Future<void>.delayed(Duration.zero);
    links.add(Uri.parse('leaneo-connect://auth/?code=auth-3&state=${launched.single.queryParameters['state']}'));

    expect((await result).authorizationCode, 'auth-3');
  });

  test('rejects a different state', () {
    expect(answer('code=auth-1', state: 'forged'), _throwsCode(ErrorCode.browserPairingFailed));
  });

  test('a refusal in Leaneo cancels, other errors fail', () async {
    await expectLater(answer('error=access_denied'), _throwsCode(ErrorCode.pairingCancelled));
    launched.clear();
    await expectLater(answer('error=server_error'), _throwsCode(ErrorCode.browserPairingFailed));
  });

  test('ignores links that are not the callback', () async {
    final result = flow.authorize();
    await Future<void>.delayed(Duration.zero);
    links.add(Uri.parse('leaneo-connect:/other?code=x'));
    links.add(Uri.parse('leaneo-connect:/auth?code=auth-2&state=${launched.single.queryParameters['state']}'));

    expect((await result).authorizationCode, 'auth-2');
  });

  test('fails when the browser cannot be opened', () {
    canLaunch = false;
    expect(flow.authorize(), _throwsCode(ErrorCode.browserPairingFailed));
  });

  test('cancel stops waiting', () async {
    final result = flow.authorize();
    await Future<void>.delayed(Duration.zero);
    flow.cancel();

    await expectLater(result, _throwsCode(ErrorCode.pairingCancelled));
  });
}
