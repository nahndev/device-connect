import 'package:flutter_test/flutter_test.dart';
import 'package:leaneo_connect/app/app.dart';

import 'helpers.dart';

void main() {
  testWidgets('shows the pairing screen when not paired', (tester) async {
    await tester.pumpWidget(App(config: testConfig()));

    expect(find.text('Kết nối với Leaneo'), findsOneWidget);
    expect(find.text('Mã ghép nối'), findsOneWidget);
  });
}
