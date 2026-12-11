import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// PKCE (RFC 7636, S256) and the OAuth `state`, both random per attempt.
class Pkce {
  Pkce._(this.codeVerifier, this.state) : codeChallenge = challengeOf(codeVerifier);

  factory Pkce.generate([Random? random]) {
    final source = random ?? Random.secure();
    return Pkce._(_randomBase64Url(source, _verifierBytes), _randomBase64Url(source, _stateBytes));
  }

  /// 32 bytes give the 43-character verifier the RFC recommends.
  static const _verifierBytes = 32;
  static const _stateBytes = 16;

  final String codeVerifier;
  final String codeChallenge;
  final String state;

  static String challengeOf(String codeVerifier) => _base64Url(sha256.convert(ascii.encode(codeVerifier)).bytes);
}

String _randomBase64Url(Random random, int length) => _base64Url(List.generate(length, (_) => random.nextInt(256)));

String _base64Url(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');
