import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leaneo_connect/app/app.dart';

import '../../fakes.dart';
import '../../helpers.dart';

void main() {
  testWidgets('shows the spec message for an invalid code', (tester) async {
    await tester.pumpWidget(
      App(config: testConfig(), trayRepository: FakeTrayRepository(), printersRepository: FakePrintersRepository()),
    );

    await tester.enterText(find.byType(TextField), 'ilo');
    await tester.tap(find.text('Kết nối'));
    await tester.pump();

    expect(find.text('Mã không hợp lệ hoặc đã được dùng. Hãy xin mã mới từ quản trị viên Leaneo.'), findsOneWidget);
  });
}
