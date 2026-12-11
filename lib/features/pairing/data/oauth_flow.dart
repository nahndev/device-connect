import 'dart:async';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';
import '../pairing_constants.dart';
import 'pkce.dart';

/// Gives up when the browser never comes back (closed tab, wrong account…).
const _timeout = Duration(minutes: 10);

typedef BrowserAuthorization = ({String authorizationCode, String codeVerifier, String redirectUri});

/// Browser pairing (OAuth 2.0 authorization code + PKCE, spec §4.1): opens `SERVER_CONNECT_PAGE_URL`, where the
/// admin picks a site, then waits for Leaneo to send the browser back to `leaneo-connect:/auth?code&state`.
class OAuthFlow {
  OAuthFlow(this._config, {required this._links, required this._launch, Pkce Function()? pkce})
    : _pkce = pkce ?? Pkce.generate;

  static final redirectUri = '$deepLinkScheme:$deepLinkCallbackPath';

  final AppConfig _config;
  final Stream<Uri> _links;
  final Future<bool> Function(Uri url) _launch;
  final Pkce Function() _pkce;
  Completer<BrowserAuthorization>? _pending;

  /// Throws [ErrorCode.pairingCancelled] after [cancel], [ErrorCode.browserPairingFailed] when the browser cannot
  /// be opened, Leaneo returns an error, the `state` does not match, or nothing comes back in time.
  Future<BrowserAuthorization> authorize() async {
    cancel();
    final pkce = _pkce();
    final pending = _pending = Completer<BrowserAuthorization>();
    final subscription = _links.where(_isCallback).listen((link) {
      if (pending.isCompleted) return;
      try {
        pending.complete(_read(link, pkce));
      } on AppError catch (error) {
        pending.completeError(error);
      }
    });
    try {
      if (!await _launch(_authorizeUrl(pkce))) throw const AppError(ErrorCode.browserPairingFailed);
      return await pending.future.timeout(
        _timeout,
        onTimeout: () => throw const AppError(ErrorCode.browserPairingFailed),
      );
    } finally {
      await subscription.cancel();
      if (identical(_pending, pending)) _pending = null;
    }
  }

  /// Stops waiting for the browser.
  void cancel() {
    final pending = _pending;
    if (pending != null && !pending.isCompleted) pending.completeError(const AppError(ErrorCode.pairingCancelled));
  }

  Uri _authorizeUrl(Pkce pkce) {
    final page = Uri.parse(_config.serverConnectPageUrl);
    return page.replace(
      queryParameters: {
        ...page.queryParameters,
        'response_type': 'code',
        'client_id': _config.oauthClientId,
        'redirect_uri': redirectUri,
        'scope': oauthScope,
        'state': pkce.state,
        'code_challenge': pkce.codeChallenge,
        'code_challenge_method': 'S256',
      },
    );
  }

  /// `leaneo-connect:/auth`, also as `leaneo-connect://auth` in case the browser or Windows normalizes it.
  bool _isCallback(Uri link) =>
      link.scheme == deepLinkScheme &&
      (link.path == deepLinkCallbackPath ||
          ('/${link.host}' == deepLinkCallbackPath && (link.path.isEmpty || link.path == '/')));

  BrowserAuthorization _read(Uri link, Pkce pkce) {
    final query = link.queryParameters;
    if (query['state'] != pkce.state) throw const AppError(ErrorCode.browserPairingFailed);
    return switch (query) {
      {'error': 'access_denied'} => throw const AppError(ErrorCode.pairingCancelled),
      {'code': final code} when code.isNotEmpty => (
        authorizationCode: code,
        codeVerifier: pkce.codeVerifier,
        redirectUri: redirectUri,
      ),
      _ => throw const AppError(ErrorCode.browserPairingFailed),
    };
  }
}
