import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../domain/model.dart';
import '../infrastructure/store.dart';

final controlProvider = ChangeNotifierProvider<Control>(
  (ref) => Control(Store.local())..start(),
);

class Control extends ChangeNotifier {
  Control(this.store, {this.channel = const MethodChannel('tactora/edge')}) {
    s = store.load();
  }
  final Store store;
  final MethodChannel channel;
  late Preferences s;
  int page = 0, zone = 1, gesture = 0, automaticIndex = -1, gen = 0, scanId = 0;
  bool visible = true, simulation = false, busy = false, closed = false;
  Data pad = {}, frame = {}, values = {};
  String message = '', lastAction = '', result = '';
  Timer? timer, saveTimer;
  final trail = <Offset>[];
  Profile get profile =>
      s.profiles[automaticIndex < 0 ? s.selected : automaticIndex];
  String t(String pair) => label(pair, s.ar);
  bool get animate => s.motion && !s.eco && visible;
  bool get capable => pad['hid'] == true;
  String get model => !capable
      ? t('No usable touchpad|لا توجد لوحة متاحة')
      : (pad['name'] ?? '').isNotEmpty
      ? pad['name']
      : 'HID Touchpad';
  String get status => s.paused
      ? t('Paused|متوقف مؤقتًا')
      : !capable
      ? t('Unavailable|غير متاح')
      : pad['seen'] == true
      ? t('Receiving input|يستقبل اللمس')
      : t('Awaiting touch|بانتظار اللمس');
  String get compatibility => !capable
      ? t('Unsupported|غير مدعوم')
      : pad['bg'] == true &&
            available('key+') &&
            available('light+') &&
            available('vol+') &&
            available('fwd')
      ? t('Full device capabilities|إمكانات الجهاز كاملة')
      : t('Partial support|دعم جزئي');
  bool available(String a) {
    if (a.startsWith('key')) return values['keys'] != null;
    if (a.startsWith('light')) return values['screen'] != null;
    if (a.startsWith('vol') || a == 'mute') return values['audio'] != null;
    if (a == 'off') return false;
    if (!systemActions.contains(a)) return true;
    final bit =
        {
          'fwd': 1,
          'back': 1,
          'slower': 2,
          'faster': 2,
          'play': 4,
          'next': 8,
          'prev': 16,
        }[a] ??
        0;
    return ((values['media'] ?? 0) as int) & bit != 0;
  }

  Future<dynamic> invoke(String method, [Data args = const {}]) async {
    try {
      return await channel.invokeMethod(method, args);
    } on PlatformException {
      message = t('Windows request failed|تعذّر إتمام طلب ويندوز');
      return null;
    }
  }

  void refresh() {
    if (!closed && visible) notifyListeners();
  }

  Future<void> start() async {
    channel.setMethodCallHandler(event);
    if (store.damaged) {
      message = t(
        'Unreadable settings. Using recovery values.|تعذّرت قراءة الإعدادات. استُخدمت قيم الاسترداد.',
      );
    }
    pad = Data.from(await invoke('device') ?? {});
    await configure();
    schedule();
    await scan();
  }

  Future<void> event(MethodCall call) async {
    final a = call.arguments;
    switch (call.method) {
      case 'device':
        pad = Data.from(a);
      case 'visible':
        if (visible == a) return;
        visible = a == true;
        if (!visible && !closed) {
          notifyListeners();
        }
        live();
        if (visible) {
          await scan();
        }
      case 'toggle':
        pause();
      case 'hotkey':
        if (!s.paused) {
          await run(Binding(['vol-', 'vol+', 'light-', 'light+'][a]));
        }
      case 'frame':
        if (a['gen'] != gen || simulation && page == 2 && visible) return;
        if (page == 2 && visible) {
          if (a['n'] > 0) {
            if (trail.length >= 20) trail.removeAt(0);
            final p = Offset(a['x'], a['y']);
            if (trail.isNotEmpty && (trail.last - p).distance > .18) {
              trail.clear();
            }
            trail.add(p);
            if (a['m'] >= 0 ||
                frame.isEmpty ||
                a['z'] != 8 ||
                trail.length == 1) {
              frame = Data.from(a);
            }
          } else {
            trail.clear();
            if (a['m'] >= 0) frame = Data.from(a);
          }
        }
        if (a['fire'] == true && !s.paused && a['z'] < 8 && a['m'] >= 0) {
          final b = profile.at(a['z'], a['m']);
          if (b.enabled) unawaited(run(b));
        }
        if (page != 2) return;
    }
    refresh();
  }

  void live() {
    invoke('live', {'on': page == 2 && visible && !simulation});
  }

  void navigate(int n, {int? edge}) {
    page = n;
    frame = {};
    trail.clear();
    lastAction = '';
    result = '';
    simulation = false;
    if (edge != null) {
      zone = edge;
      gesture = zone < 2
          ? 0
          : zone < 4
          ? 3
          : 5;
    }
    live();
    refresh();
    if (n == 4 || n == 2) scan();
  }

  Future<void> scan({bool rescan = false}) async {
    final id = ++scanId;
    busy = true;
    refresh();
    if (rescan) pad = Data.from(await invoke('device', {'rescan': true}) ?? {});
    for (final a in ['audio', 'screen', 'keys', 'media']) {
      final r = await invoke('run', {'action': a, 'ddc': s.ddc});
      if (closed || id != scanId) return;
      values[a] = r?['ok'] == true ? r['value'] : null;
    }
    busy = false;
    refresh();
  }

  void schedule() {
    timer?.cancel();
    if (!s.automatic) {
      automaticIndex = -1;
      return;
    }
    timer = Timer.periodic(const Duration(milliseconds: 950), (_) async {
      final String path = await invoke('foreground') ?? '';
      if (closed || !s.automatic || path.isEmpty) return;
      final index = s.profiles.indexWhere(
        (p) => p.app.toLowerCase() == path.toLowerCase(),
      );
      if (index != automaticIndex) {
        automaticIndex = index;
        configure();
        refresh();
      }
    });
  }

  void pause() {
    s.paused = !s.paused;
    change();
  }

  void select(int i) {
    automaticIndex = -1;
    s.selected = i;
    change();
  }

  void reset() {
    final ar = s.ar;
    s = Preferences()..ar = ar;
    automaticIndex = -1;
    schedule();
    change();
    scan();
  }

  Future<void> configure() async {
    final p = profile;
    final n = ++gen;
    final ok = await invoke('configure', {
      'gen': n,
      'eco': s.eco,
      'ar': s.ar,
      'dark': s.dark,
      'paused': s.paused,
      'hotkeys': s.hotkeys,
      'osd': s.osd,
      'motion': s.motion && !s.eco,
      'position': s.position,
      'size': s.size,
      'duration': s.duration,
      'opacity': s.opacity,
      'threshold': p.threshold,
      'cooldown': p.cooldown,
      'priority': p.priority,
      for (int i = 0; i < 4; i++) 'w$i': p.widths[i],
      'bindings': [
        for (final e in p.active)
          {
            'z': e.key ~/ 11,
            'm': e.key % 11,
            'repeat': continuous.contains(e.value.action),
            'gain': e.value.gain,
            'ms': e.value.ms,
          },
      ],
    });
    if (n == gen && s.hotkeys && ok != true) {
      s.hotkeys = false;
      message = t('Shortcut already in use|الاختصار مستخدم من برنامج آخر');
      save();
      refresh();
    }
  }

  void change({bool slide = false}) {
    configure();
    saveTimer?.cancel();
    if (slide) {
      saveTimer = Timer(const Duration(milliseconds: 180), save);
    } else {
      save();
    }
    refresh();
  }

  void save() {
    try {
      store.save(s);
    } catch (_) {
      message = t('Could not save settings|تعذّر حفظ الإعدادات');
      refresh();
    }
  }

  Future<void> startup(bool on) async {
    if (await invoke('startup', {'on': on}) == true) {
      pad['startup'] = on;
    } else {
      message = t('Could not change startup|تعذّر تغيير التشغيل التلقائي');
    }
    refresh();
  }

  Future<String> pick(String kind) async =>
      await invoke('pick', {'kind': kind}) ?? '';
  Future<void> run(Binding b) async {
    final a = b.action;
    if (!b.enabled || a.startsWith('key') && values['keys'] == null) return;
    int step = a.startsWith('light')
        ? s.brightness
        : a.startsWith('key')
        ? 10
        : a == 'fwd' || a == 'back'
        ? profile.seek
        : s.volume;
    final r = await invoke('run', {
      'action': a,
      'step': step,
      'shell': !systemActions.contains(a),
      'arg': b.arg,
      'target': b.target,
      'ddc': s.ddc,
    });
    lastAction = t(names[a]!);
    if (r?['ok'] == true) {
      int v = r['value'];
      if (a.startsWith('vol')) values['audio'] = v;
      if (a.startsWith('light')) values['screen'] = v;
      if (a.startsWith('key')) values['keys'] = v;
      result = a == 'mute'
          ? t(v == 1 ? 'Muted|مكتوم' : 'Unmuted|مسموع')
          : v >= 0
          ? '$v%'
          : t('Executed|تم التنفيذ');
    } else {
      result = t(switch (r?['reason']) {
        'noSession' => 'No active session|لا توجد جلسة نشطة',
        'target' => 'Check the target app|تحقق من التطبيق المستهدف',
        'busy' => 'Busy|مشغول',
        _ => 'Unavailable or declined|غير متاح أو مرفوض',
      });
    }
    refresh();
  }

  @override
  void dispose() {
    closed = true;
    timer?.cancel();
    saveTimer?.cancel();
    channel.setMethodCallHandler(null);
    super.dispose();
  }
}
