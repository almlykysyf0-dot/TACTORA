// Separate QA entry point. Only run from a disposable, marked build folder.
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:tactora/application/control.dart';
import 'package:tactora/infrastructure/store.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox.shrink());
  final dir = File(Platform.resolvedExecutable).parent;
  if (!File('${dir.path}/qa.flag').existsSync()) {
    exit(77);
  }
  final log = File('${dir.path}/qa.log');
  void record(String s) =>
      log.writeAsStringSync('$s\n', mode: FileMode.append, flush: true);
  final c = Control(Store(Directory('${dir.path}/qa-settings')))
    ..visible = false;
  try {
    await c.start();
    record('HID ${c.pad}  system ${c.values}');
    if (!c.capable) throw StateError('No HID descriptor');
    for (final key in ['audio', 'screen']) {
      final z = key == 'audio' ? 1 : 0;
      final initial = c.values[key] as int?;
      if (initial == null) continue;
      final direction = initial <= 95 ? 0 : 1;
      Future<void> dispatch(int m) async {
        await c.event(
          MethodCall('frame', {'z': z, 'm': m, 'fire': true, 'gen': c.gen}),
        );
        await Future<void>.delayed(const Duration(milliseconds: 480));
      }

      await dispatch(direction);
      final changed = await c.invoke('run', {'action': key});
      if (changed['value'] != initial &&
          (changed['value'] - initial).abs() <= 3) {
        await dispatch(1 - direction);
      }
      final after = await c.invoke('run', {'action': key});
      record('$key $initial -> ${changed['value']} -> ${after['value']}');
      if (initial == changed['value'] || initial != after['value']) {
        throw StateError('Readback');
      }
    }
    c.select(1);
    final restored = Store(c.store.directory).load();
    if (restored.selected != 1) throw StateError('Preference restore');
    record('PASS');
  } catch (err, trace) {
    record('ERROR $err $trace');
  } finally {
    await c.invoke('exit');
  }
}
