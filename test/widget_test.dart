import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_send_beta/main.dart';

const _channel = MethodChannel('com.supersend.app/platform');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'getInstalledApps') {
        return <Map<String, Object>>[
          <String, Object>{
            'name': 'Camera',
            'packageName': 'com.example.camera',
            'icon': Uint8List(0),
          },
          <String, Object>{
            'name': 'Gallery',
            'packageName': 'com.example.gallery',
            'icon': Uint8List(0),
          },
        ];
      }
      if (call.method == 'pickFiles') return <Map<String, Object>>[];
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  testWidgets('opens the redesigned Home dashboard', (tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pumpAndSettle();

    expect(find.text('Super Send'), findsOneWidget);
    expect(find.text('Your files, moving freely.'), findsOneWidget);
    expect(find.text('Send'), findsOneWidget);
    expect(find.text('Receive'), findsOneWidget);
    expect(find.text('Quick access'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('opens the installed apps grid and selects apps for sharing',
      (tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Apps'));
    await tester.pumpAndSettle();

    expect(find.text('Apps'), findsNWidgets(2));
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);

    await tester.tap(find.text('Camera'));
    await tester.pumpAndSettle();
    expect(find.text('Share 1 apps'), findsOneWidget);
  });

  testWidgets('opens the Files screen from bottom navigation',
      (tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Files'));
    await tester.pumpAndSettle();

    expect(find.text('Browse your files'), findsOneWidget);
    expect(find.text('Choose folder'), findsOneWidget);
    expect(find.text('Pick individual files'), findsOneWidget);
    expect(find.text('No files added yet'), findsOneWidget);
  });

  testWidgets('More screen contains local profile and preferences',
      (tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();

    expect(find.text('Local profile'), findsOneWidget);
    expect(find.text('Preferences'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Version'), findsOneWidget);
    expect(find.text('0.1.5'), findsOneWidget);
  });

  testWidgets('Apps screen supports pull to refresh without a top bar action',
      (tester) async {
    await tester.pumpWidget(const SuperSendApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Apps'));
    await tester.pumpAndSettle();

    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.byTooltip('Refresh apps'), findsNothing);
  });

  testWidgets('can open the native file picker', (tester) async {
    var called = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'getInstalledApps') {
        return <Map<String, Object>>[];
      }
      if (call.method == 'pickFiles') {
        called = true;
        return <Map<String, Object>>[
          <String, Object>{
            'name': 'notes.pdf',
            'uri': 'content://test/notes',
            'size': 2048,
            'mimeType': 'application/pdf',
          },
        ];
      }
      return null;
    });

    await tester.pumpWidget(const SuperSendApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Files'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick individual files'));
    await tester.pumpAndSettle();

    expect(called, isTrue);
    expect(find.text('notes.pdf'), findsOneWidget);
    expect(find.text('2.0 KB'), findsOneWidget);
  });
}
