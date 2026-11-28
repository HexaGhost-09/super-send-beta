import 'package:flutter_test/flutter_test.dart';
import 'package:super_send_beta/main.dart';

void main() {
  testWidgets('shows splash screen then transitions to Home dashboard',
      (tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pump();

    expect(find.text('Super Send'), findsOneWidget);
    expect(find.text('Good things. Shared simply.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Recent shares'), findsOneWidget);
    expect(find.text('Quick share'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('All Shares'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('switches between Home, All Shares, and Profile tabs',
      (tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await tester.tap(find.text('All Shares').last);
    await tester.pumpAndSettle();
    expect(find.text('LIBRARY'), findsOneWidget);
    expect(find.text('Today'.toUpperCase()), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('YOUR PREFERENCES'), findsOneWidget);
    expect(find.text('Room for more.'), findsOneWidget);
  });
}
