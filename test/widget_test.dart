import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_send_beta/main.dart';

const _platform = MethodChannel('com.supersend.app/platform');

void main() {
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_platform, (call) async {
      if (call.method == 'getStorageInfo') {
        const gib = 1024 * 1024 * 1024;
        return {
          'totalBytes': 128 * gib,
          'availableBytes': 48 * gib,
          'usedBytes': 80 * gib,
        };
      }
      return null;
    });
  });

  testWidgets('shows splash and the redesigned home dashboard', (tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pump();
    expect(find.text('Super Send'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Quick share'), findsOneWidget);
    expect(find.text('Recent shares'), findsOneWidget);
    expect(find.text('All Shares'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('navigation opens the library and device profile', (tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await tester.tap(find.text('All Shares').last);
    await tester.pumpAndSettle();
    expect(find.text('Your library is clear'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('This device'), findsOneWidget);
    expect(find.text('About Super Send'), findsOneWidget);
    expect(find.text('80.0 GB of 128.0 GB used'), findsOneWidget);
  });
}
