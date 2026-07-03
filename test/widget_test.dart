import 'package:flutter_test/flutter_test.dart';
import 'package:astralift/main.dart';

void main() {
  testWidgets('AstraLift splash screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AstraLiftApp());
    await tester.pump();

    // Verify the splash screen renders
    expect(find.text('ASTRA LIFT'), findsOneWidget);
    expect(find.text('PER ASPERA AD ASTRA'), findsOneWidget);
  });
}
