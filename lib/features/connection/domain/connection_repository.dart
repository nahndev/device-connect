import '../../../core/network/mercure/mercure_event.dart';
import '../../../core/storage/credentials.dart';
import 'connection_change.dart';

/// Keeps one Mercure subscription open while paired (spec A3, §4.2).
abstract interface class ConnectionRepository {
  /// `unpaired` (with `DEVICE_REVOKED`) means Leaneo revoked this Connect; local credentials and key are already gone.
  Stream<ConnectionChange> get changes;

  Stream<MercureEvent> get events;

  /// Fires after each successful (re)connection, to fetch jobs and printer settings missed meanwhile.
  Stream<void> get connected;

  Future<Credentials?> loadCredentials();

  /// Starts the connection loop; does nothing when already running.
  void start();

  /// Drops the current connection and connects again now.
  void reconnect();

  /// Tells Leaneo (best effort), then deletes the credentials and the device key.
  Future<void> unpair();

  Future<void> dispose();
}
