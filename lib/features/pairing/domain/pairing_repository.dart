import '../../../core/storage/credentials.dart';

abstract interface class PairingRepository {
  /// Registers this device with a normalized pairing code and saves the credentials (spec §4.1).
  Future<Credentials> pairWithCode(String code);

  /// Opens Leaneo in the browser (OAuth + PKCE), then registers this device with the returned code.
  Future<Credentials> pairWithBrowser();

  /// Stops waiting for the browser; [pairWithBrowser] then throws `pairingCancelled`.
  void cancelBrowserPairing();
}
