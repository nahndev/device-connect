import 'dart:ffi';

import 'package:ffi/ffi.dart';

import '../bindings_generated.dart' as bindings;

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
