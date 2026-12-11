import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/features/pairing/data/pkce.dart';

void main() {
  test('S256 challenge matches the RFC 7636 example', () {
    expect(
      Pkce.challengeOf('dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk'),
      'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
    );
  });

  test('generates a 43-character unreserved verifier and a fresh state each time', () {
    final first = Pkce.generate();
    final second = Pkce.generate();

    expect(first.codeVerifier, matches(RegExp(r'^[A-Za-z0-9_-]{43}$')));
    expect(first.codeChallenge, Pkce.challengeOf(first.codeVerifier));
    expect(first.state, isNot(second.state));
    expect(first.codeVerifier, isNot(second.codeVerifier));
  });
}
