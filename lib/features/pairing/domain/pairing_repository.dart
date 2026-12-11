import '../../../core/storage/credentials.dart';

abstract interface class PairingRepository {
  /// Registers this device with a normalized pairing code and saves the credentials (spec §4.1).
  Future<Credentials> pairWithCode(String code);
}
