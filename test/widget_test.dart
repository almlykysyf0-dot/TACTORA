import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactora/main.dart';
import 'package:tactora/application/control.dart';
import 'package:tactora/infrastructure/store.dart';
import 'package:tactora/presentation/home.dart';
import 'package:tactora/presentation/pad.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('tactora/edge');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'device' => {
          'hid': true,
          'registered': true,
          'name': 'ASUS Precision Touchpad',
          'vendor': 10248,
          'product': 514,
          'seen': false,
          'startup': false,
          'x': 4026,
          'y': 2348,
        },
        'run' => {
          'ok': true,
          'value': {'audio': 64, 'screen': 19}[call.arguments['action']],
        },
        _ => true,
      };
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));
  testWidgets(
    'Detect a player opened after launch and stop polling when hidden',
    (tester) async {
      final dir = Directory.systemTemp.createTempSync('tactora-session');
      addTearDown(() => dir.deleteSync(recursive: true));
      final c = Control(Store(dir));

      var active = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'run' && call.arguments['action'] == 'media') {
          if (call.arguments['wmp'] != true) {
            throw StateError('unexpected target');
          }
          return {
            'ok': active,
            'value': active ? 7 : -1,
            'reason': active ? 'ok' : 'noPlayer',
          };
        }
        if (call.method == 'device') return {};
        return {'ok': true, 'value': -1};
      });
      c.s.windowsPlayer = true;
      await c.start();
      c.navigate(1, edge: 3);
      await tester.pump();
      expect(c.available('fwd'), false);
      expect(c.mediaReason, 'noPlayer');
      active = true;
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(c.available('back'), true);
      expect(c.available('fwd'), true);
      await c.run(c.profile.at(3, 3));
      expect(calls.last.arguments['wmp'], true);
      expect(calls.last.arguments['step'], 5);
      expect(calls.last.arguments['action'], 'fwd');
      await c.event(const MethodCall('visible', false));
      final count = calls.length;
      await tester.pump(const Duration(seconds: 8));
      expect(calls.length, count);
      c.dispose();
    },
  );
  testWidgets('Step size reaches the native binding and survives restart', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('tactora-steps');
    addTearDown(() => dir.deleteSync(recursive: true));
    final c = Control(Store(dir));
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'device') return {};
      return {'ok': true, 'value': 60};
    });
    await c.start();
    c.s.volume = 18;
    c.s.brightness = 25;
    c.change();
    await c.run(c.profile.at(1, 0));
    expect(calls.last.arguments['step'], 18);
    expect(calls.last.arguments['axis'], 1);
    await c.run(c.profile.at(0, 1));
    expect(calls.last.arguments['step'], 25);
    expect(calls.last.arguments['axis'], -2);
    expect(Store(dir).load().brightness, 25);
    expect(Store(dir).load().volume, 18);
    c.dispose();
  });
  for (final locale in ['en', 'ar']) {
    testWidgets('All pages, $locale, desktop and compact', (tester) async {
      final dir = Directory.systemTemp.createTempSync('tactora-ui');
      addTearDown(() => dir.deleteSync(recursive: true));
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1180, 768);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = Control(Store(dir))..s.ar = locale == 'ar';
      final key = GlobalKey();
      if (Platform.isWindows) {
        for (final entry in {
          'Plex': 'assets/fonts/IBMPlexSansArabic-Regular.ttf',
          'MaterialIcons':
              'C:/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
        }.entries) {
          final f = File(entry.value);
          if (f.existsSync()) {
            final loader = FontLoader(
              entry.key,
            )..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
            await tester.runAsync(loader.load);
          }
        }
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            controlProvider.overrideWith((ref) => controller..start()),
          ],
          child: RepaintBoundary(key: key, child: const Tactora()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TouchSurface), findsOneWidget);
      final button = find.byKey(const ValueKey('appearance-button'));
      final reveal = find.byKey(const ValueKey('theme-reveal'));
      final dark = controller.s.dark;
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 175));
      expect(controller.s.dark, !dark);
      expect(reveal, findsOneWidget);
      await tester.pumpAndSettle();
      expect(reveal, findsNothing);
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(reveal, findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(reveal, findsNothing);
      expect(controller.s.dark, !dark);
      controller.s.motion = false;
      await tester.tap(button);
      await tester.pump();
      expect(reveal, findsNothing);
      expect(controller.s.dark, dark);
      controller.s.motion = true;
      await tester.pumpAndSettle();
      final semantics = tester.ensureSemantics();
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
      await controller.event(const MethodCall('visible', false));
      await tester.pumpAndSettle();
      expect(find.byType(TouchSurface), findsNothing);
      await controller.event(const MethodCall('visible', true));
      await tester.pumpAndSettle();
      expect(find.byType(TouchSurface), findsOneWidget);
      expect(find.text('TACTORA'), findsWidgets);
      if (Platform.environment['TACTORA_RENDER'] == '1') {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final img = await boundary.toImage();
          final data = await img.toByteData(format: ui.ImageByteFormat.png);
          File(
            '../dashboard-$locale.png',
          ).writeAsBytesSync(data!.buffer.asUint8List());
          img.dispose();
        });
      }
      await tester.tap(find.byIcon(symbols[1]).first);
      await tester.pumpAndSettle();
      expect(controller.page, 1);
      for (final size in [const Size(1180, 768), const Size(660, 530)]) {
        tester.view.physicalSize = size;
        controller.s.dark = size.width > 800;
        for (var i = 0; i < 7; i++) {
          controller.navigate(i);
          await tester.pumpAndSettle();
          expect(find.text(controller.t(pages[i])), findsWidgets);
          expect(tester.takeException(), isNull);
        }
      }
      controller.navigate(2);
      await tester.pumpAndSettle();
      controller.simulation = true;
      controller.refresh();
      await tester.pumpAndSettle();
      final before = calls.where((e) => e.method == 'run').length;
      await tester.drag(find.byType(TouchSurface), const Offset(0, -70));
      await tester.pumpAndSettle();
      expect(calls.where((e) => e.method == 'run').length, before);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }
}
