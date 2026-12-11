import 'dart:isolate';

import 'package:url_launcher/url_launcher.dart';
import 'package:windows_core/windows_core.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';
import '../domain/startup_repository.dart';
import '../domain/startup_status.dart';
import '../startup_constants.dart';

/// MSIX startup task through `windows_core`, off the UI isolate.
class StartupRepositoryImpl implements StartupRepository {
  const StartupRepositoryImpl();

  @override
  Future<StartupStatus> load() => _run(() => WindowsStartupTask.state(startupTaskId));

  @override
  Future<StartupStatus> setEnabled({required bool isEnabled}) =>
      _run(() => WindowsStartupTask.setEnabled(startupTaskId, isEnabled: isEnabled));

  @override
  Future<void> openSystemSettings() async {
    if (!await launchUrl(startupSettingsUri)) throw const AppError(ErrorCode.startupFailed);
  }

  Future<StartupStatus> _run(StartupTaskState Function() call) async {
    try {
      return switch (await Isolate.run(call)) {
        StartupTaskState.enabled => StartupStatus.enabled,
        StartupTaskState.disabled => StartupStatus.disabled,
        StartupTaskState.disabledByUser => StartupStatus.disabledByUser,
        StartupTaskState.disabledByPolicy => StartupStatus.disabledByPolicy,
        StartupTaskState.enabledByPolicy => StartupStatus.enabledByPolicy,
      };
    } on WindowsCoreException catch (error) {
      if (error.code == WindowsCoreException.notPackaged) return StartupStatus.unavailable;
      throw AppError(ErrorCode.startupFailed, error);
    }
  }
}
