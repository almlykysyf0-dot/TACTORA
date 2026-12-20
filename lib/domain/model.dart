import 'dart:convert';

const zones = [
  'Left|اليسار',
  'Right|اليمين',
  'Top|الأعلى',
  'Bottom|الأسفل',
  'Top left|أعلى اليسار',
  'Top right|أعلى اليمين',
  'Bottom left|أسفل اليسار',
  'Bottom right|أسفل اليمين',
  'Center|الوسط',
];
const motions = [
  'Swipe up|سحب لأعلى',
  'Swipe down|سحب لأسفل',
  'Swipe left|سحب لليسار',
  'Swipe right|سحب لليمين',
  'Tap|نقرة',
  'Double tap|نقرتان',
  'Long press|ضغط مطوّل',
  'Pinch in|ضم إصبعين',
  'Pinch out|إبعاد إصبعين',
  'Scroll up|تمرير لأعلى',
  'Scroll down|تمرير لأسفل',
];
const presets = [
  'Daily|يومي',
  'Gaming|ألعاب',
  'Study|دراسة',
  'Coding|برمجة',
  'Cinema|أفلام',
  'Do not disturb|عدم الإزعاج',
  'Custom|مخصص',
];
const names = {
  'off': 'Unassigned|بلا وظيفة',
  'vol+': 'Volume up|رفع الصوت',
  'vol-': 'Volume down|خفض الصوت',
  'mute': 'Toggle mute|تبديل الكتم',
  'light+': 'Brightness up|رفع السطوع',
  'light-': 'Brightness down|خفض السطوع',
  'key+': 'Keyboard brighter|زيادة إضاءة المفاتيح',
  'key-': 'Keyboard dimmer|خفض إضاءة المفاتيح',
  'play': 'Play or pause|تشغيل أو إيقاف',
  'fwd': 'Seek forward|تقديم',
  'back': 'Seek back|إرجاع',
  'next': 'Next track|المقطع التالي',
  'prev': 'Previous track|المقطع السابق',
  'faster': 'Faster playback|تسريع التشغيل',
  'slower': 'Slower playback|إبطاء التشغيل',
  'zoom+': 'Zoom in|تكبير',
  'zoom-': 'Zoom out|تصغير',
  'capture': 'Screen snip|لقطة شاشة',
  'app': 'Launch application|فتح تطبيق',
  'explorer': 'File Explorer|مستكشف الملفات',
  'calc': 'Calculator|الآلة الحاسبة',
  'settings': 'Windows Settings|إعدادات ويندوز',
  'task': 'Task Manager|مدير المهام',
  'desktop': 'Show desktop|إظهار سطح المكتب',
  'desk+': 'Next desktop|سطح المكتب التالي',
  'desk-': 'Previous desktop|سطح المكتب السابق',
  'window': 'Switch window|تبديل النافذة',
  'lock': 'Lock PC|قفل الجهاز',
  'shortcut': 'Custom shortcut|اختصار مخصص',
};
const systemActions = {
  'vol+',
  'vol-',
  'mute',
  'light+',
  'light-',
  'key+',
  'key-',
  'play',
  'fwd',
  'back',
  'next',
  'prev',
  'faster',
  'slower',
};
const targeted = {'zoom+', 'zoom-', 'shortcut'};
const axes = {
  'vol+': 1,
  'vol-': -1,
  'light+': 2,
  'light-': -2,
  'key+': 3,
  'key-': -3,
  'fwd': 4,
  'back': -4,
  'zoom+': 5,
  'zoom-': -5,
};
const continuous = {
  'vol+',
  'vol-',
  'light+',
  'light-',
  'key+',
  'key-',
  'fwd',
  'back',
  'zoom+',
  'zoom-',
};
typedef Data = Map<String, dynamic>;
int bounded(dynamic i, int min, int max, int fallback) =>
    i is int ? i.clamp(min, max) : fallback;
String clean(dynamic s, [int max = 64]) =>
    s is String && s.length <= max && !s.contains(RegExp(r'[\x00-\x1f]'))
    ? s.trim()
    : '';
String label(String pair, bool ar) =>
    ar ? pair.split('|').last : pair.split('|').first;

class Binding {
  Binding(
    this.action, {
    this.on = true,
    this.gain = 100,
    this.ms = 85,
    this.arg = '',
    this.target = '',
  });
  String action, arg, target;
  int gain, ms;
  bool on;
  bool get enabled =>
      on &&
      action != 'off' &&
      (!targeted.contains(action) || target.isNotEmpty) &&
      (action != 'app' || arg.isNotEmpty) &&
      (action != 'shortcut' || RegExp(r'^[cas]{1,3}[A-Z0-9]$').hasMatch(arg));
  Data json() => {
    'action': action,
    'on': on,
    'gain': gain,
    'ms': ms,
    'arg': arg,
    'target': target,
  };
  factory Binding.parse(Data d, bool external) {
    var a = clean(d['action']);
    if (!names.containsKey(a) || (external && !systemActions.contains(a))) {
      a = 'off';
    }
    return Binding(
      a,
      on: d['on'] == true,
      gain: bounded(d['gain'], 40, 220, 100),
      ms: bounded(d['ms'], 40, 500, 85),
      arg: external ? '' : clean(d['arg'], 1024),
      target: external ? '' : clean(d['target'], 1024),
    );
  }
}

class Profile {
  Profile(this.name, {this.preset = -1});
  String name, app = '';
  int preset;
  final bindings = <int, Binding>{};
  final widths = [10, 10, 10, 10];
  int cooldown = 230, threshold = 55, seek = 5, priority = 0;
  Binding at(int z, int m) =>
      bindings.putIfAbsent(z * 11 + m, () => Binding('off'));
  Iterable<MapEntry<int, Binding>> get active =>
      bindings.entries.where((e) => e.value.enabled);
  String title(bool ar) =>
      name.isEmpty && preset >= 0 ? label(presets[preset], ar) : name;
  void assign(int z, int m, Binding value) {
    bindings[z * 11 + m] = value;
    if (value.enabled && (m == 4 || m == 5)) at(z, m == 4 ? 5 : 4).on = false;
  }

  void reverse(int z, int m, int n) {
    final one = at(z, m), two = at(z, n);
    bindings[z * 11 + m] = two;
    bindings[z * 11 + n] = one;
  }

  factory Profile.defaults(int index) {
    final p = Profile('', preset: index);
    if (index == 5) return p;
    void add(int z, int m, String a) => p.assign(z, m, Binding(a));
    add(0, 0, 'light+');
    add(0, 1, 'light-');
    add(1, 0, 'vol+');
    add(1, 1, 'vol-');
    if (index != 1) {
      add(2, 2, 'key-');
      add(2, 3, 'key+');
      add(3, 2, 'back');
      add(3, 3, 'fwd');
    }
    if (index == 1) {
      p.threshold = 90;
      p.widths.fillRange(0, 4, 6);
    }
    if (index == 2) {
      p.seek = 10;
      add(3, 5, 'play');
    }
    if (index == 3) {
      add(3, 2, 'desk-');
      add(3, 3, 'desk+');
    }
    if (index == 4) {
      add(1, 5, 'mute');
      add(3, 5, 'play');
      p.seek = 15;
    }
    return p;
  }
  Data json() => {
    'schema': 1,
    'name': name,
    'preset': preset,
    'app': app,
    'widths': widths,
    'cooldown': cooldown,
    'threshold': threshold,
    'seek': seek,
    'priority': priority,
    'bindings': {
      for (final e in bindings.entries)
        if (e.value.action != 'off') e.key.toString(): e.value.json(),
    },
  };
  factory Profile.parse(Data data, {bool external = false}) {
    if (data['schema'] != 1 || data['bindings'] is! Data) {
      throw const FormatException('profile');
    }
    final p = Profile(
      clean(data['name']),
      preset: bounded(data['preset'], -1, 6, -1),
    );
    if (p.name.isEmpty && p.preset < 0) p.name = 'Imported';
    if (!external) p.app = clean(data['app'], 1024);
    final w = data['widths'];
    if (w is List && w.length == 4) {
      for (int i = 0; i < 4; i++) {
        p.widths[i] = bounded(w[i], 3, 25, 10);
      }
    }
    p.cooldown = bounded(data['cooldown'], 0, 1000, 230);
    p.threshold = bounded(data['threshold'], 25, 130, 55);
    p.seek = bounded(data['seek'], 1, 60, 5);
    p.priority = bounded(data['priority'], 0, 1, 0);
    for (final e in (data['bindings'] as Data).entries) {
      final k = int.tryParse(e.key);
      if (k == null || k < 0 || k >= 88 || e.value is! Data) {
        throw const FormatException('binding');
      }
      p.assign(k ~/ 11, k % 11, Binding.parse(e.value, external));
    }
    return p;
  }
}

const speeds = [50, 75, 100, 150, 200];

class Preferences {
  int volumeSpeed = 100, brightnessSpeed = 100;
  int speedFor(String action) => switch (action) {
    'vol+' || 'vol-' => volumeSpeed,
    'light+' || 'light-' => brightnessSpeed,
    _ => 100,
  };
  Preferences();
  List<Profile> profiles = List.generate(7, Profile.defaults);
  int selected = 0, volume = 4, brightness = 5;
  bool ar = true,
      dark = true,
      paused = false,
      motion = true,
      eco = false,
      automatic = false,
      hotkeys = false,
      windowsPlayer = false,
      ddc = false;
  Data json() => {
    'schema': 1,
    'profiles': [for (final p in profiles) p.json()],
    'selected': selected,
    'ar': ar,
    'dark': dark,
    'paused': paused,
    'motion': motion,
    'eco': eco,
    'automatic': automatic,
    'hotkeys': hotkeys,
    'windowsPlayer': windowsPlayer,
    'ddc': ddc,
    'volumeSpeed': volumeSpeed,
    'brightnessSpeed': brightnessSpeed,
    'volume': volume,
    'brightness': brightness,
  };
  factory Preferences.parse(String text) {
    final d = jsonDecode(text) as Data;
    if (d['schema'] != 1 ||
        d['profiles'] is! List ||
        (d['profiles'] as List).isEmpty ||
        (d['profiles'] as List).length > 100) {
      throw const FormatException();
    }
    final s = Preferences();
    s.profiles = [for (final p in d['profiles']) Profile.parse(p)];
    s.selected = bounded(d['selected'], 0, s.profiles.length - 1, 0);
    s.ar = d['ar'] != false;
    s.dark = d['dark'] != false;
    s.paused = d['paused'] == true;
    s.motion = d['motion'] != false;
    s.eco = d['eco'] == true;
    s.automatic = d['automatic'] == true;
    s.hotkeys = d['hotkeys'] == true;
    s.windowsPlayer = d['windowsPlayer'] == true;
    s.ddc = d['ddc'] == true;
    int speed(dynamic n) => n is int && speeds.contains(n) ? n : 100;
    s.volumeSpeed = speed(d['volumeSpeed']);
    s.brightnessSpeed = speed(d['brightnessSpeed']);
    s.volume = bounded(d['volume'], 1, 25, 4);
    s.brightness = bounded(d['brightness'], 1, 25, 5);
    return s;
  }
}
