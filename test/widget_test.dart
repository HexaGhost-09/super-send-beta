import 'package:flutter_test/flutter_test.dart';
import 'package:super_send_beta/main.dart';

void main() {
  Future<void> openDashboard(WidgetTester tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pump();
    expect(find.text('Super Send'), findsOneWidget);
    // Advance past the splash timer and finish only the route transition.
    // pumpAndSettle is unsuitable because the dashboard contains live indicators.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('shows splash then the real home dashboard', (tester) async {
    await openDashboard(tester);
    expect(find.text('Quick share'), findsOneWidget);
    expect(find.text('Recent transfers'), findsOneWidget);
    expect(find.text('All Shares'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('navigation opens the library and profile', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('All Shares').last);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Your transfer library'), findsOneWidget);
    expect(find.text('No transfers yet'), findsOneWidget);
    await tester.tap(find.text('Profile').last);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('ABOUT'), findsOneWidget);
    expect(find.text('Application version'), findsOneWidget);
  });
}