import 'package:flutter_test/flutter_test.dart';

import 'package:sl3/main.dart';

void main() {
  testWidgets('app renders UI elements', (WidgetTester tester) async {
    await tester.pumpWidget(const PaySimulatorApp());

    expect(find.text('HIGH-3 RETIREMENT CALC'), findsOneWidget);
    expect(find.text('System:'), findsOneWidget);
    expect(find.text('AFADB:'), findsOneWidget);
    expect(find.text('PEBD:'), findsOneWidget);
    expect(find.text('Retirement Date:'), findsOneWidget);
    expect(find.text('Final Grade:'), findsOneWidget);
    expect(find.text('Retired Pay:'), findsOneWidget);
  });
}
