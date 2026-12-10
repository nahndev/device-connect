import 'package:flutter/services.dart';

/// Upper-cases and groups the code as it is typed, e.g. `ABC-DEF-123`.
class PairingCodeFormatter extends TextInputFormatter {
  PairingCodeFormatter({required this.length, required this.groupSize});

  final int length;
  final int groupSize;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text.toUpperCase().replaceAll(RegExp('[^0-9A-Z]'), '');
    final chars = raw.substring(0, raw.length.clamp(0, length));
    final buffer = StringBuffer();
    for (var i = 0; i < chars.length; i++) {
      if (i > 0 && i % groupSize == 0) buffer.write('-');
      buffer.write(chars[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
