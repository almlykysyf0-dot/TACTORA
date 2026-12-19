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
          'Segoe UI': 'C:/Windows/Fonts/segoeui.ttf',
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
