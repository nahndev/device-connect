import 'startup_status.dart';

/// Start at Windows login (spec A7). Throws `AppError`.
abstract interface class StartupRepository {
  Future<StartupStatus> load();

  /// New status; Windows keeps a task turned off by the user or by policy as it is.
  Future<StartupStatus> setEnabled({required bool isEnabled});

  /// Opens Windows Settings > Apps > Startup.
  Future<void> openSystemSettings();
}
