import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_send_beta/main.dart';

const _appsChannel = MethodChannel('com.supersend.app/apps');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appsChannel, (call) async {
      if (call.method == 'getInstalledApps') return <Map<String, Object>>[];
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appsChannel, null);
  });

  testWidgets('shows the Super Send home screen', (tester) async {
    await tester.pumpWidget(const SuperSendApp());

    expect(find.text('Super Send'), findsOneWidget);
    expect(find.text('Ready to share?'), findsOneWidget);
    expect(find.text('Browse installed apps'), findsOneWidget);
  });

  testWidgets('opens the installed apps screen', (tester) async {
    await tester.pumpWidget(const SuperSendApp());

    await tester.tap(find.text('Browse installed apps'));
    await tester.pumpAndSettle();

    expect(find.text('Apps'), findsOneWidget);
    expect(find.text('0 installed apps'), findsOneWidget);
    expect(find.text('No launchable apps found'), findsOneWidget);
  });

  testWidgets('navigation drawer opens Settings', (tester) async {
    await tester.pumpWidget(const SuperSendApp());

    await tester.tap(find.byTooltip('Open menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();

    expect(find.text('Preferences'), findsOneWidget);
    expect(find.text('App version'), findsOneWidget);
  });

  testWidgets('opens Share and Receive options', (tester) async {
    await tester.pumpWidget(const SuperSendApp());

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Start a transfer'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Receive'), findsOneWidget);
  });
}
