import 'package:flutter_test/flutter_test.dart';
import 'package:mochi_catch/main.dart';

void main() {
  testWidgets('Mochi Catch abre corretamente', (WidgetTester tester) async {
    await tester.pumpWidget(const MochiCatchApp());
    expect(find.text('Mochi Catch'), findsOneWidget);
  });
}
