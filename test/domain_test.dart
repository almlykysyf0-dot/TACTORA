import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactora/domain/model.dart';
import 'package:tactora/infrastructure/store.dart';

void main() {
  test('Independent speeds, legacy defaults and invalid values', () {
    final json = Preferences().json()
      ..remove('volumeSpeed')
      ..remove('brightnessSpeed');
    final s = Preferences.parse(jsonEncode(json));
    expect(s.volumeSpeed, 100);
    expect(s.brightnessSpeed, 100);
    s.volumeSpeed = 200;
    s.brightnessSpeed = 50;
    final loaded = Preferences.parse(jsonEncode(s.json()));
    expect(loaded.speedFor('vol+'), 200);
    expect(loaded.speedFor('vol-'), 200);
    expect(loaded.speedFor('light-'), 50);
    expect(loaded.speedFor('light+'), 50);
    expect(loaded.speedFor('fwd'), 100);
    expect(
      Preferences.parse(jsonEncode(json..['volumeSpeed'] = 0)).volumeSpeed,
      100,
    );
  });
  test('defaults and DND', () {
    final s = Preferences();
    expect(s.profiles.length, 7);
    expect(s.profiles[5].active, isEmpty);
    final p = s.profiles.first;
    expect(p.active.length, 8);
    expect(p.at(1, 0).action, 'vol+');
    expect(p.at(0, 1).action, 'light-');
    expect(p.at(2, 2).action, 'key-');
    expect(p.at(3, 3).action, 'fwd');
    p.reverse(1, 0, 1);
    expect(p.at(1, 0).action, 'vol-');
  });
  test('all zone and motion slots persist, taps exclusive', () {
    final p = Profile('QA');
    for (int z = 0; z < 8; z++) {
      for (int m = 0; m < 11; m++) {
        p.assign(z, m, Binding('mute'));
        expect(p.at(z, m).enabled, true);
      }
      expect(p.at(z, 4).enabled, false);
    }
    final q = Profile.parse(jsonDecode(jsonEncode(p.json())));
    expect(q.active.length, 80);
  });
  test('import refuses executable and shortcut actions, clamps settings', () {
    final p = Profile('Untrusted')..app = 'target.exe';
    p.assign(4, 0, Binding('app', arg: 'unsafe.exe'));
    p.assign(3, 2, Binding('shortcut', target: 'a.exe', arg: 'cT'));
    p.assign(3, 3, Binding('lock'));
    final q = Profile.parse(p.json()..['threshold'] = -900, external: true);
    expect(q.active, isEmpty);
    expect(q.app, isEmpty);
    expect(q.threshold, 25);
    expect(
      () => Profile.parse({
        'schema': 1,
        'bindings': {
          '88': {'action': 'vol+'},
        },
      }),
      throwsFormatException,
    );
  });
  test('restart restores settings, recovery uses previous valid copy', () {
    final dir = Directory.systemTemp.createTempSync('tactora-settings');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = Store(dir);
    final s = Preferences()
      ..selected = 3
      ..ar = false
      ..dark = false;
    store.save(s);
    s.selected = 5;
    store.save(s);
    expect(Store(dir).load().selected, 5);
    store.file.writeAsStringSync('{');
    expect(Store(dir).load().selected, 3);
  });
  test('oversize import rejected', () async {
    final dir = Directory.systemTemp.createTempSync('tactora-size');
    addTearDown(() => dir.deleteSync(recursive: true));
    final f = File('${dir.path}/huge.json')..writeAsStringSync(' ' * 270000);
    await expectLater(Store.importFile(f.path), throwsFormatException);
  });
}
