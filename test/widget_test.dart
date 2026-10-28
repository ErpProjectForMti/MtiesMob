import 'package:flutter_test/flutter_test.dart';
import 'package:mti_engineering_solution/main.dart';

void main() {
  testWidgets('App basic smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MtiEngineeringApp());
    expect(find.byType(MtiEngineeringApp), findsOneWidget);
  });
}
