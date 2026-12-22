import 'package:flutter_test/flutter_test.dart';
import 'package:wooden_customer_app/main.dart';

void main() {
  testWidgets('Customer app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const WoodenCustomerApp());
    expect(find.text('Suresh Timbers'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 600));
  });
}
