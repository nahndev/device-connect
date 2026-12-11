import 'dart:ffi';

import 'package:ffi/ffi.dart';

import '../bindings_generated.dart' as bindings;
import '../common/native_strings.dart';

/// `Windows.ApplicationModel.StartupTaskState`, in its native order.
enum StartupTaskState { disabled, disabledByUser, enabled, disabledByPolicy, enabledByPolicy }

/// MSIX startup task of the app (`native/WindowsCore/Startup`). Throws `WindowsCoreException`
/// (`notPackaged` when the app does not run from its MSIX package).
abstract final class WindowsStartupTask {
  static StartupTaskState state(String taskId) =>
      _call(taskId, (id, out) => bindings.wc_get_startup_task_state(id, out));

  /// New state; a task disabled by the user or by policy is not changed.
  static StartupTaskState setEnabled(String taskId, {required bool isEnabled}) =>
      _call(taskId, (id, out) => bindings.wc_set_startup_task_enabled(id, isEnabled ? 1 : 0, out));

  static StartupTaskState _call(String taskId, int Function(Pointer<Char> id, Pointer<Int32> out) call) {
    final out = calloc<Int32>();
    try {
      withNativeStrings([taskId], (p) => checkNativeCode(call(p[0], out)));
      return StartupTaskState.values[out.value];
    } finally {
      calloc.free(out);
    }
  }
}
