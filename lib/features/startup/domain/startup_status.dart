/// Start at Windows login (spec A7), as Windows reports it.
enum StartupStatus {
  enabled(isEnabled: true, canChange: true),
  disabled(isEnabled: false, canChange: true),

  /// Turned off in Windows Settings > Apps > Startup: only the user can turn it on there.
  disabledByUser(isEnabled: false, canChange: false),
  disabledByPolicy(isEnabled: false, canChange: false),
  enabledByPolicy(isEnabled: true, canChange: false),

  /// Not run from the MSIX package (e.g. `flutter run`).
  unavailable(isEnabled: false, canChange: false);

  const StartupStatus({required this.isEnabled, required this.canChange});

  final bool isEnabled;
  final bool canChange;
}
