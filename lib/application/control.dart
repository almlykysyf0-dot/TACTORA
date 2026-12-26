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
  Timer? timer, saveTimer, mediaTimer;
  bool mediaPending = false;
  String keyReason = '', mediaReason = '';
  bool get needsMedia =>
      visible && !closed && (page == 1 || page == 2 || page == 4);
  String get seekHint => t(switch (mediaReason) {
    'noPlayer' =>
      'Open a file in Windows Media Player first.|شغّل ملفًا في مشغّل وسائط Windows أولًا.',
    'noSession' =>
      'Start playing a video or song. Controls update automatically.|شغّل مقطع فيديو أو أغنية. ستتحدّث الأزرار تلقائيًا.',
    _ =>
      'This session does not offer seeking.|هذه الجلسة لا تتيح التقديم والإرجاع.',
  });
  String get keyHint => t(
    keyReason == 'lightBusy'
        ? 'Windows lighting is unavailable. On ASUS TUF FA507 use Fn + F2 / F3.|إضاءة ويندوز غير متاحة الآن. على ASUS TUF FA507 استخدم Fn + F2 أو Fn + F3.'
        : 'No controllable Windows lighting device found.|لم يعثر ويندوز على جهاز إضاءة يمكن التحكم به.',
  );
  void watchMedia() {
    mediaTimer?.cancel();
    if (!needsMedia) return;
    mediaTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (busy || mediaPending || !needsMedia) return;
      mediaPending = true;
      final id = scanId;
      final r = await invoke('run', {
        'action': 'media',
        'wmp': s.windowsPlayer,
      });
      mediaPending = false;
      if (id != scanId || !needsMedia || r?['reason'] == 'busy') return;
      final next = r?['ok'] == true ? r['value'] : null;
      final reason = r?['reason'] ?? '';
      if (next == values['media'] && reason == mediaReason) return;
      values['media'] = next;
      mediaReason = reason;
      refresh();
    });
  }

  void setWindowsPlayer(bool on) {
    s.windowsPlayer = on;
    values['media'] = null;
    change();
    scan();
  }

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
        watchMedia();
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
    watchMedia();
    if (needsMedia) scan();
  }

  Future<void> scan({bool rescan = false}) async {
    final id = ++scanId;
    busy = true;
    refresh();
    if (rescan) pad = Data.from(await invoke('device', {'rescan': true}) ?? {});
    for (final a in ['media', 'keys', 'audio', 'screen']) {
      if (closed || id != scanId) return;
      final r = await invoke('run', {
        'action': a,
        'ddc': s.ddc,
        'wmp': s.windowsPlayer,
      });
      if (closed || id != scanId) return;
      if (a == 'keys') keyReason = r?['reason'] ?? '';
      if (a == 'media') mediaReason = r?['reason'] ?? '';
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
      'motion': s.motion && !s.eco,
      'ar': s.ar,
      'dark': s.dark,
      'paused': s.paused,
      'hotkeys': s.hotkeys,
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
            'axis': axes[e.value.action] ?? 0,
            'speed': s.speedFor(e.value.action),
            'gain': 100,
            'ms': e.value.action == 'fwd' || e.value.action == 'back'
                ? 140
                : 65,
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
    if (!b.enabled) return;

    int step = a.startsWith('light')
        ? s.brightness
        : a.startsWith('key')
        ? 10
        : a == 'fwd' || a == 'back'
        ? profile.seek
        : s.volume;
    final r = await invoke('run', {
      'action': a,
      'axis': axes[a] ?? 0,
      'wmp': s.windowsPlayer,
      'step': step,
      'shell': !systemActions.contains(a),
      'arg': b.arg,
      'target': b.target,
      'ddc': s.ddc,
    });
    if (closed) return;
    lastAction = t(names[a]!);
    if (r?['ok'] == true) {
      int v = r['value'];
      if (a.startsWith('vol')) values['audio'] = v;
      if (a.startsWith('light')) values['screen'] = v;
      if (a.startsWith('key')) values['keys'] = v;
      result = r?['reason'] == 'mpcSent'
          ? t('Sent to MPC-HC|أُرسل إلى MPC-HC')
          : a == 'mute'
          ? t(v == 1 ? 'Muted|مكتوم' : 'Unmuted|مسموع')
          : v >= 0
          ? '$v%'
          : t('Executed|تم التنفيذ');
    } else {
      if (a.startsWith('key') && r?['reason'] != 'busy') {
        values['keys'] = null;
        keyReason = r?['reason'] ?? '';
      }
      result = t(switch (r?['reason']) {
        'noSeek' => 'This player blocks seeking|المشغّل يمنع تغيير الموضع',
        'noTimeline' => 'Wait for the timeline to load|انتظر تحميل الخط الزمني',
        'noPlayer' =>
          'Play a file in Windows Media Player|شغّل ملفًا في مشغّل وسائط Windows',
        'mpcUnavailable' =>
          'Check MPC-HC focus and jump sizes|تحقّق من نافذة MPC-HC وخطوات التقديم فيه',
        'lightBusy' =>
          'Keyboard lighting is not available|التحكم بإضاءة اللوحة غير متاح',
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
    mediaTimer?.cancel();
    timer?.cancel();
    saveTimer?.cancel();
    channel.setMethodCallHandler(null);
    super.dispose();
  }
}
