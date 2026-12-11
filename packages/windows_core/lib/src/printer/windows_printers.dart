import 'dart:ffi';

import 'package:ffi/ffi.dart';

import '../bindings_generated.dart' as bindings;
import '../common/native_strings.dart';

/// Printers installed in Windows (`native/WindowsCore/Printer`). Throws `WindowsCoreException`.
abstract final class WindowsPrinters {
  /// JSON array of `{id, name, status, isDefault}`; `id` is stable across renames,
  /// `status` is `ready`, `busy`, `offline` or `error`.
  static String listJson() => takeNativeOutString(bindings.wc_list_printers);

  /// Waits up to [timeout] for a printer to be added, removed, renamed or to change state; true on a change.
  /// Blocks: call it in a loop off the UI isolate. Changes between calls are not lost.
  static bool waitForChange(Duration timeout) {
    final isChanged = calloc<Int32>();
    try {
      checkNativeCode(bindings.wc_wait_printer_change(timeout.inMilliseconds, isChanged));
      return isChanged.value == 1;
    } finally {
      calloc.free(isChanged);
    }
  }
}
