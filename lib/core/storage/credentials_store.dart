import 'credentials.dart';

abstract interface class CredentialsStore {
  /// `null` when not paired, or when the stored file cannot be read.
  Future<Credentials?> load();

  Future<void> save(Credentials credentials);

  Future<void> clear();
}
