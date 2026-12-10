import 'package:flutter_test/flutter_test.dart';
import 'package:leaneo_connect/features/pairing/presentation/view/pairing_code_formatter.dart';

void main() {
  final formatter = PairingCodeFormatter(length: 9, groupSize: 3);

  String format(String text) => formatter.formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text)).text;

  test('upper-cases and groups the code', () {
    expect(format('abcd'), 'ABC-D');
    expect(format('abc def-123'), 'ABC-DEF-123');
  });

  test('caps the length', () => expect(format('ABCDEF1234567'), 'ABC-DEF-123'));
}
