import '../../connection/domain/connection_status.dart';
import 'tray_action.dart';

/// System tray icon and main window visibility.
abstract interface class TrayRepository {
  /// Clicks on the tray icon and its menu.
  Stream<TrayAction> get actions;

  /// Shows the tray icon; closing the window then hides it to the tray.
  Future<void> init();

  Future<void> showStatus(ConnectionStatus status);

  Future<void> showWindow();

  Future<void> quit();

  Future<void> dispose();
}
