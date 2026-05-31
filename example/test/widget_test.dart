import 'package:flutter_test/flutter_test.dart';

import 'package:egui_example/main.dart';

void main() {
  testWidgets('showcase app renders', (tester) async {
    await tester.pumpWidget(const EguiShowcaseApp());

    expect(find.text('Transform'), findsWidgets);
    expect(find.text('Material'), findsWidgets);
  });
}
