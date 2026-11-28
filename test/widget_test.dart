import 'package:flutter_test/flutter_test.dart';
import 'package:super_send_beta/main.dart';

void main() {
  testWidgets('shows splash then the real home dashboard', (tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pump();
    expect(find.text('Super Send'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Quick share'), findsOneWidget);
    expect(find.text('Recent transfers'), findsOneWidget);
    expect(find.text('All Shares'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('navigation opens the library and profile', (tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Shares').last);
    await tester.pumpAndSettle();
    expect(find.text('Your transfer library'), findsOneWidget);
    expect(find.text('No transfers yet'), findsOneWidget);
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('ABOUT'), findsOneWidget);
    expect(find.text('Application version'), findsOneWidget);
  });
}