import 'dart:ffi';

import 'package:ffi/ffi.dart';

import '../bindings_generated.dart' as bindings;
import 'windows_core_exception.dart';

/// Reads a string returned by the library, then releases it with `wc_free`.
String takeNativeString(Pointer<Char> ptr) {
  try {
    return ptr.cast<Utf8>().toDartString();
  } finally {
    bindings.wc_free(ptr.cast());
  }
}

/// Passes [values] as UTF-8 C strings to [call] and frees them afterwards.
T withNativeStrings<T>(List<String> values, T Function(List<Pointer<Char>> pointers) call) {
  final pointers = [for (final value in values) value.toNativeUtf8().cast<Char>()];
  try {
    return call(pointers);
  } finally {
    pointers.forEach(malloc.free);
  }
}

/// Calls a function that returns an error code and a string through an out param, then frees the string.
/// Throws [WindowsCoreException] when the code is not 0.
String takeNativeOutString(int Function(Pointer<Pointer<Char>> out) call) {
  final out = calloc<Pointer<Char>>();
  try {
    checkNativeCode(call(out));
    return takeNativeString(out.value);
  } finally {
    calloc.free(out);
  }
}

/// Throws [WindowsCoreException] when [code] is not 0.
void checkNativeCode(int code) {
  if (code != 0) throw WindowsCoreException(code);
}
