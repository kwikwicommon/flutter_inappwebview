import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_inappwebview_windows/src/in_app_webview/custom_platform_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(
    'com.pichillilorenzo/flutter_inappwebview_manager',
  );
  late List<MethodCall> calls;
  late Completer<int> creation;

  setUp(() {
    calls = [];
    creation = Completer<int>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'createInAppWebView') return creation.future;
          return null;
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test(
    'late native creation is released without publishing a disposed view',
    () async {
      final controller = CustomPlatformViewController();
      var created = false;
      var notified = false;
      controller.addListener(() => notified = true);
      final initializing = controller.initialize(
        onPlatformViewCreated: (_) => created = true,
      );
      await Future<void>.delayed(Duration.zero);
      final disposing = controller.dispose();
      creation.complete(42);
      await initializing;
      await disposing;
      await controller.dispose();
      expect(created, isFalse);
      expect(notified, isFalse);
      final releases = calls.where((call) => call.method == 'dispose').toList();
      expect(releases.length, 1);
      expect(releases.single.arguments, {'id': 42});
    },
  );

  test('a controller can be disposed before initialization', () async {
    final controller = CustomPlatformViewController();
    await controller.dispose();
    await controller.ready;
    await controller.initialize();
    expect(calls, isEmpty);
  });

  test('an initialized view is released exactly once', () async {
    const events = MethodChannel(
      'com.pichillilorenzo/custom_platform_view_7_events',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(events, (_) async => null);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(events, null),
    );
    final controller = CustomPlatformViewController();
    creation.complete(7);
    await controller.initialize();
    expect(controller.value.isInitialized, isTrue);
    await controller.dispose();
    await controller.dispose();
    expect(calls.where((call) => call.method == 'dispose').length, 1);
  });

  test('failed native creation does not block disposal', () async {
    final controller = CustomPlatformViewController();
    final initializing = controller.initialize();
    final expectation = expectLater(
      initializing,
      throwsA(isA<PlatformException>()),
    );
    creation.completeError(PlatformException(code: 'creation_failed'));
    await expectation;
    await controller.dispose();
    expect(calls.where((call) => call.method == 'dispose'), isEmpty);
  });

  testWidgets(
    'unmounting during creation cancels widget and geometry callbacks',
    (tester) async {
      var created = false;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: CustomPlatformView(
            onPlatformViewCreated: (_) => created = true,
          ),
        ),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      creation.complete(43);
      for (
        var attempt = 0;
        attempt < 20 && calls.where((call) => call.method == 'dispose').isEmpty;
        attempt++
      ) {
        await tester.pump(const Duration(milliseconds: 20));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
      }
      expect(created, isFalse);
      expect(calls.where((call) => call.method == 'dispose').length, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
