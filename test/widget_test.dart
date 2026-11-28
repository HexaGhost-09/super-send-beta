import 'package:flutter_test/flutter_test.dart';
import 'package:super_send_beta/main.dart';

void main() {
  testWidgets('shows the Super Send home screen', (tester) async {
    await tester.pumpWidget(const SuperSendApp());

    expect(find.text('Super Send'), findsOneWidget);
    expect(find.text('No transfers yet'), findsOneWidget);
    expect(
      find.text('Your recent transfers will appear here.'),
      findsOneWidget,
    );
    expect(find.textContaining('Flutter Demo'), findsNothing);
  });

  testWidgets('opens Share and Receive options', (tester) async {
    await tester.pumpWidget(const SuperSendApp());

    await tester.tap(find.byTooltip('Start a transfer'));
    await tester.pumpAndSettle();

    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Receive'), findsOneWidget);
  });
}
