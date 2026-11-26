import 'package:flutter_test/flutter_test.dart';
import 'package:alpa_nawi/main.dart';

void main() {
  testWidgets('App renders splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(AppAlpaNawi(camaras: []));
    await tester.pump();
    expect(find.text('AlpaNawi'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });
}
