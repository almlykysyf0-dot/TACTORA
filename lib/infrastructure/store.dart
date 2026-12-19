import 'dart:convert';
import 'dart:io';
import '../domain/model.dart';

class Store {
  Store(this.directory);
  final Directory directory;
  factory Store.local() {
    final exe = File(Platform.resolvedExecutable).parent;
    final portable = File('${exe.path}/portable.flag').existsSync();
    return Store(
      portable
          ? Directory('${exe.path}/preferences')
          : Directory("${Platform.environment['LOCALAPPDATA']}/TACTORA"),
    );
  }
  File get file => File('${directory.path}/settings.json');
  bool damaged = false;
  Preferences load() {
    for (final f in [file, File('${file.path}.bak')]) {
      if (!f.existsSync()) continue;
      try {
        if (f.lengthSync() > 4194304) throw const FormatException();
        return Preferences.parse(f.readAsStringSync());
      } catch (_) {
        damaged = true;
      }
    }
    final s = Preferences();
    s.ar = Platform.localeName.toLowerCase().startsWith('ar');
    return s;
  }

  void save(Preferences s) {
    directory.createSync(recursive: true);
    final tmp = File('${file.path}.new');
    final data = jsonEncode(s.json());
    if (utf8.encode(data).length > 4194304) throw const FormatException();
    tmp.writeAsStringSync(data, flush: true);
    if (file.existsSync() && !damaged) file.copySync('${file.path}.bak');
    tmp.renameSync(file.path);
    damaged = false;
  }

  static Future<Profile> importFile(String path) async {
    final f = File(path);
    if (!path.toLowerCase().endsWith('.json') || await f.length() > 262144) {
      throw const FormatException();
    }
    return Profile.parse(jsonDecode(await f.readAsString()), external: true);
  }

  static Future<void> exportFile(Profile p, String path) async {
    if (!path.toLowerCase().endsWith('.json')) throw const FormatException();
    final safe = Profile.parse(p.json(), external: true);
    await File(path).writeAsString(
      const JsonEncoder.withIndent('  ').convert(safe.json()),
      flush: true,
    );
  }
}
