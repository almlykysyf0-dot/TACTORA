import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/model.dart';
import '../application/control.dart';
import '../infrastructure/store.dart';
import 'pad.dart';
part 'pages.dart';

const pages = [
  'Dashboard|الرئيسية',
  'Gestures|الإيماءات',
  'Live test|الاختبار المباشر',
  'Profiles|الملفات الشخصية',
  'Devices|الأجهزة',
  'Settings|الإعدادات',
  'About|حول البرنامج',
];
const symbols = [
  Icons.space_dashboard_outlined,
  Icons.gesture,
  Icons.sensors,
  Icons.layers_outlined,
  Icons.devices_outlined,
  Icons.tune,
  Icons.info_outline_rounded,
];

class Home extends ConsumerStatefulWidget {
  const Home({super.key});
  @override
  ConsumerState<Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<Home>
    with SingleTickerProviderStateMixin {
  final boundary = GlobalKey();
  late final wipe =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 420),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(clearFrame);
        }
      });
  ui.Image? frame;
  Offset origin = Offset.zero;
  void clearFrame() {
    frame?.dispose();
    frame = null;
  }

  void toggleTheme(BuildContext button, bool dark) {
    if (!ref.read(controlProvider).animate ||
        MediaQuery.disableAnimationsOf(context)) {
      applyTheme(button, dark);
      return;
    }
    // Let the pressed state finish painting before taking the old theme frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && button.mounted) applyTheme(button, dark);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void applyTheme(BuildContext button, bool dark) {
    final c = ref.read(controlProvider);
    if (c.s.dark == dark) return;
    wipe.stop();
    clearFrame();
    final surface = boundary.currentContext?.findRenderObject();
    final source = button.findRenderObject();
    if (c.animate &&
        !MediaQuery.disableAnimationsOf(context) &&
        surface is RenderRepaintBoundary &&
        source is RenderBox &&
        surface.hasSize &&
        source.hasSize) {
      origin = source.localToGlobal(
        source.size.center(Offset.zero),
        ancestor: surface,
      );
      try {
        frame = surface.toImageSync(
          pixelRatio: MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0),
        );
      } catch (error) {
        debugPrint("Theme snapshot unavailable $error");
        clearFrame();
      }
    }
    c.s.dark = dark;
    c.change();
    if (frame != null) wipe.forward(from: 0);
  }

  @override
  void dispose() {
    wipe.dispose();
    clearFrame();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(controlProvider);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          key: boundary,
          child: Desk(context, c, toggleTheme).shell(),
        ),
        if (frame != null)
          IgnorePointer(
            child: CustomPaint(
              key: const ValueKey('theme-reveal'),
              painter: _Reveal(frame!, origin, wipe),
            ),
          ),
      ],
    );
  }
}

class _Reveal extends CustomPainter {
  _Reveal(this.image, this.center, this.animation) : super(repaint: animation);
  final ui.Image image;
  final Offset center;
  final Animation<double> animation;
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final distance = Offset(
      center.dx > size.width / 2 ? center.dx : size.width - center.dx,
      center.dy > size.height / 2 ? center.dy : size.height - center.dy,
    ).distance;
    final radius =
        (distance + 2) * Curves.easeInOutCubic.transform(animation.value);
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(bounds)
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.save();
    canvas.clipPath(path);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      bounds,
      Paint()..filterQuality = FilterQuality.low,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Reveal old) => old.image != image || old.center != center;
}

class Desk {
  Desk(this.context, this.c, this.toggleTheme);
  final void Function(BuildContext, bool) toggleTheme;
  final BuildContext context;
  final Control c;
  Preferences get s => c.s;
  Profile get p => c.profile;
  String t(String pair) => c.t(pair);
  ColorScheme get scheme => Theme.of(context).colorScheme;
  Color get fg => scheme.onSurface;
  Color get gray => scheme.onSurfaceVariant;
  Color get accent => scheme.primary;
  Color get border => fg.withValues(alpha: s.dark ? .088 : .11);
  Color get surface => s.dark ? const Color(0xff131d2c) : Colors.white;
  Color get tint => s.dark ? const Color(0xff1d2b40) : const Color(0xffeef4fa);
  Color get good => s.dark ? const Color(0xff62e3b0) : const Color(0xff007654);
  Color get warn => s.dark ? const Color(0xfff6c079) : const Color(0xff995800);
  Widget gap([double h = 16]) => SizedBox(height: h, width: h);
  Widget txt(
    String value, {
    double size = 14,
    Color? color,
    bool strong = false,
    int? lines,
  }) => Text(
    value,
    maxLines: lines,
    overflow: lines == null ? null : TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: size,
      color: color ?? fg,
      fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
      height: 1.38,
    ),
  );
  Widget title(String v) => txt(t(v), size: 17, strong: true);
  Widget box(Widget child, {double inset = 20, Color? color}) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(inset),
    decoration: BoxDecoration(
      color: color ?? surface,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: border),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: s.dark ? .11 : .03),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
  Widget col(List<Widget> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: items,
  );
  Widget row(Widget left, Widget right) => Row(
    children: [
      Expanded(child: left),
      gap(10),
      right,
    ],
  );
  Widget icon(IconData icon, Color color, {double size = 42}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, size: size * .55, color: color),
  );
  Widget pill(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .095),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withValues(alpha: .2)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 7, color: color),
        gap(7),
        txt(text, color: color, size: 12, strong: true),
      ],
    ),
  );
  Widget divider() => Divider(height: 24, color: border);
  Widget button(
    String name,
    IconData symbol,
    VoidCallback? press, {
    bool filled = false,
  }) => filled
      ? FilledButton.icon(
          onPressed: press,
          icon: Icon(symbol, size: 19),
          label: Text(t(name)),
        )
      : OutlinedButton.icon(
          onPressed: press,
          icon: Icon(symbol, size: 18),
          label: Text(t(name)),
        );
  Widget toggle(
    String name,
    bool value,
    ValueChanged<bool>? change, {
    String? hint,
  }) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    title: txt(t(name), strong: true),
    subtitle: hint == null ? null : txt(t(hint), color: gray, size: 13),
    value: value,
    onChanged: change,
  );
  Widget choices(
    int selected,
    List<String> options,
    ValueChanged<int> change,
  ) => Wrap(
    spacing: 8,
    runSpacing: 5,
    children: [
      for (int i = 0; i < options.length; i++)
        ChoiceChip(
          label: Text(t(options[i])),
          selected: i == selected,
          onSelected: (_) => change(i),
          showCheckmark: false,
          side: BorderSide(color: i == selected ? accent : border),
          selectedColor: accent.withValues(alpha: .15),
          labelStyle: TextStyle(color: i == selected ? accent : fg),
        ),
    ],
  );
  Widget slider(
    String name,
    int value,
    int min,
    int max,
    ValueChanged<int> update, {
    String unit = '%',
    int step = 1,
  }) => Padding(
    padding: const EdgeInsets.only(top: 11),
    child: col([
      row(txt(t(name)), txt('$value $unit', color: accent, strong: true)),
      Slider(
        value: value.toDouble(),
        min: min.toDouble(),
        max: max.toDouble(),
        divisions: (max - min) ~/ step,
        label: '$value $unit',
        onChanged: (x) {
          update(x.round());
          c.change(slide: true);
        },
      ),
    ]),
  );
  Widget shell() {
    final width = MediaQuery.sizeOf(context).width;
    final slim = width < 960;
    final compact = width < 760;
    final current = c.page;
    final active = c.capable && !s.paused;
    return Scaffold(
      body: Row(
        children: [
          Container(
            width: slim ? 78 : 214,
            color: s.dark ? const Color(0xff101723) : Colors.white,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(10, 24, 10, 31),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset('assets/tactora.png', width: 43),
                        if (!slim) ...[
                          gap(10),
                          col([
                            Text(
                              'TACTORA',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                letterSpacing: 2.1,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: fg,
                              ),
                            ),
                            Text(
                              'EDGE CONTROL',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                letterSpacing: 2,
                                fontSize: 9.6,
                                fontWeight: FontWeight.w600,
                                color: gray,
                              ),
                            ),
                          ]),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [
                        for (int i = 0; i < 7; i++)
                          Padding(
                            padding: EdgeInsets.only(
                              top: i == 5 ? 21 : 0,
                              bottom: 5,
                            ),
                            child: Tooltip(
                              message: t(pages[i]),
                              excludeFromSemantics: true,
                              child: Semantics(
                                selected: i == current,
                                button: true,
                                label: slim ? t(pages[i]) : null,
                                child: Material(
                                  color: i == current
                                      ? accent.withValues(alpha: .11)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(13),
                                  child: InkWell(
                                    onTap: () => c.navigate(i),
                                    borderRadius: BorderRadius.circular(13),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 14,
                                      ),
                                      child: Row(
                                        mainAxisAlignment: slim
                                            ? MainAxisAlignment.center
                                            : MainAxisAlignment.start,
                                        children: [
                                          Icon(
                                            symbols[i],
                                            color: i == current ? accent : gray,
                                            size: 22,
                                          ),
                                          if (!slim) ...[
                                            gap(13),
                                            Expanded(
                                              child: txt(
                                                t(pages[i]),
                                                strong: i == current,
                                                color: i == current
                                                    ? accent
                                                    : gray,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                    child: slim
                        ? IconButton(
                            onPressed: c.pause,
                            tooltip: t('Pause or resume|إيقاف أو استئناف'),
                            icon: Icon(
                              s.paused ? Icons.play_arrow : Icons.pause,
                            ),
                          )
                        : box(
                            col([
                              row(
                                txt(t('Gestures|الإيماءات'), strong: true),
                                Semantics(
                                  label: t('Enable gestures|تفعيل الإيماءات'),
                                  child: Switch(
                                    value: !s.paused,
                                    onChanged: (_) => c.pause(),
                                  ),
                                ),
                              ),
                              txt(
                                c.status,
                                size: 12,
                                color: active ? accent : gray,
                              ),
                            ]),
                            inset: 12,
                            color: tint,
                          ),
                  ),
                ],
              ),
            ),
          ),
          VerticalDivider(width: 1, color: border),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 28),
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                      top: compact ? 17 : 25,
                      bottom: 20,
                    ),
                    child: row(
                      col([
                        txt(
                          t(pages[current]),
                          size: compact ? 23 : 28,
                          strong: true,
                        ),
                        if (!compact)
                          txt(
                            current == 0
                                ? t(
                                    'Every Edge. More Control.|كل حافة تمنحك تحكمًا أكبر.',
                                  )
                                : t(
                                    [
                                      '',
                                      'Set a starting zone and motion.|حدد منطقة البداية ونوع الحركة.',
                                      'Inspect touch input and verify controls.|تحقق من بيانات اللمس وعناصر التحكم.',
                                      'Switch layouts or bind one to an app.|بدّل الإعدادات أو اربطها بتطبيق.',
                                      'Check the current hardware and its capabilities.|تحقق من الجهاز وإمكاناته الحالية.',
                                      'Personalize TACTORA on this PC.|خصّص تاكتورا على هذا الجهاز.',
                                      'TACTORA  /  Edge Control',
                                    ][current],
                                  ),
                            size: 13,
                            color: gray,
                          ),
                      ]),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!compact) ...[
                            OutlinedButton.icon(
                              onPressed: () => c.navigate(3),
                              icon: const Icon(Icons.layers_outlined, size: 19),
                              label: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 125,
                                ),
                                child: txt(p.title(s.ar), lines: 1),
                              ),
                            ),
                            gap(10),
                          ],
                          IconButton.filledTonal(
                            tooltip: t('Language|اللغة'),
                            onPressed: () {
                              s.ar = !s.ar;
                              c.change();
                            },
                            icon: Text(
                              s.ar ? 'EN' : 'ع',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          gap(4),
                          Builder(
                            builder: (button) => IconButton(
                              key: const ValueKey('appearance-button'),
                              tooltip: t('Appearance|المظهر'),
                              onPressed: () => toggleTheme(button, !s.dark),
                              icon: Icon(
                                s.dark
                                    ? Icons.light_mode_outlined
                                    : Icons.dark_mode_outlined,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (c.message.isNotEmpty)
                    row(
                      txt(c.message, color: warn),
                      IconButton(
                        onPressed: () {
                          c.message = '';
                          c.refresh();
                        },
                        tooltip: t('Dismiss|إخفاء'),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: Duration(milliseconds: c.animate ? 175 : 0),
                      child: ListView(
                        key: ValueKey(current),
                        padding: const EdgeInsets.only(
                          bottom: 24,
                          right: 2,
                          left: 2,
                        ),
                        children: [
                          switch (current) {
                            0 => dashboard(),
                            1 => gestures(),
                            2 => live(),
                            3 => profiles(),
                            4 => devices(),
                            5 => settings(),
                            _ => about(),
                          },
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget dashboard() => LayoutBuilder(
    builder: (_, b) {
      final wide =
          b.maxWidth >= 805 && MediaQuery.textScalerOf(context).scale(14) < 18;
      final h = wide ? mathHeight(b.maxWidth) : 405.0;
      final hero = Container(
        height: h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: border),
          gradient: RadialGradient(
            radius: .86,
            colors: s.dark
                ? const [
                    Color(0xff233952),
                    Color(0xff141f31),
                    Color(0xff101a2a),
                  ]
                : const [Color(0xffd1e7f5), Color(0xfff9fcff)],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(19, 18, 19, 12),
        child: Column(
          children: [
            row(
              txt(t('Touchpad|لوحة اللمس'), strong: true, size: 17),
              pill(c.status, s.paused || !c.capable ? warn : good),
            ),
            Expanded(child: TouchSurface(c)),
            row(
              txt(
                t('Select an edge to edit|اختر حافة لتعديلها'),
                color: gray,
                size: 12,
              ),
              TextButton.icon(
                onPressed: () => c.navigate(2),
                icon: const Icon(Icons.sensors, size: 19),
                label: Text(t('Live test|اختبار مباشر')),
              ),
            ),
          ],
        ),
      );
      final side = box(
        col([
          row(
            title('Edge controls|وظائف الحواف'),
            IconButton(
              onPressed: () => c.navigate(1),
              tooltip: t('Edit|تعديل'),
              icon: const Icon(Icons.tune, size: 20),
            ),
          ),
          for (int z = 0; z < 4; z++)
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => c.navigate(1, edge: z),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: wide ? (h - 291) / 8 : 10,
                    horizontal: 2,
                  ),
                  child: Row(
                    children: [
                      icon(
                        edgeIcons[z],
                        s.dark
                            ? edgeColors[z]
                            : [
                                const Color(0xffa66400),
                                accent,
                                const Color(0xff7351b0),
                                const Color(0xff3559bc),
                              ][z],
                        size: 40,
                      ),
                      gap(12),
                      Expanded(
                        child: col([
                          txt(t(zones[z]), size: 12, color: gray),
                          txt(edgeTitle(c, z), strong: true, lines: 1),
                        ]),
                      ),
                      Icon(Icons.chevron_right, size: 20, color: gray),
                    ],
                  ),
                ),
              ),
            ),
          divider(),
          row(
            txt(
              t('Assigned gestures|الإيماءات المعيّنة'),
              color: gray,
              size: 13,
            ),
            txt(
              '${!c.capable || s.paused || c.pad['seen'] != true ? 0 : p.active.where((e) => c.available(e.value.action)).length} / ${p.active.length}',
              color: accent,
              strong: true,
              size: 17,
            ),
          ),
        ]),
        inset: 17,
      );
      return col([
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: hero),
              gap(),
              SizedBox(width: 276, child: side),
            ],
          )
        else ...[
          hero,
          gap(),
          side,
        ],
        gap(),
        box(
          col([
            row(
              Row(
                children: [
                  icon(Icons.touch_app_outlined, accent),
                  gap(14),
                  Expanded(
                    child: col([
                      txt(c.model, strong: true, size: 16),
                      txt(c.compatibility, color: gray, size: 13),
                    ]),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => c.navigate(4),
                child: Text(t('Details|التفاصيل')),
              ),
            ),
            divider(),
            Wrap(
              spacing: 22,
              runSpacing: 14,
              children: [
                metric(
                  Icons.volume_up_outlined,
                  t('Volume|الصوت'),
                  percent('audio'),
                ),
                metric(
                  Icons.wb_sunny_outlined,
                  t('Brightness|السطوع'),
                  percent('screen'),
                ),
                metric(
                  Icons.keyboard_alt_outlined,
                  t('Keys|المفاتيح'),
                  percent('keys'),
                ),
                metric(
                  Icons.power_settings_new,
                  t('Startup|بدء التشغيل'),
                  t(c.pad['startup'] == true ? 'On|مفعّل' : 'Off|معطّل'),
                ),
              ],
            ),
          ]),
        ),
        if (!c.capable || c.pad['seen'] != true) ...[
          gap(12),
          txt(
            t(
              c.capable
                  ? 'Touch an edge to check input. Cursor movement stays enabled.|المس حافة للتحقق من الاستقبال. تبقى حركة المؤشر مفعّلة.'
                  : 'Open Settings for keyboard alternatives.|افتح الإعدادات لتفعيل اختصارات بديلة.',
            ),
            color: gray,
            size: 13,
          ),
        ],
      ]);
    },
  );
  double mathHeight(double w) => (w * .47).clamp(415, 493).toDouble();
  String percent(String k) => c.values[k] == null
      ? t(c.busy ? 'Checking|فحص' : 'Unavailable|غير متاح')
      : c.values[k] == -1
      ? t('Ready|جاهز')
      : '${c.values[k]}%';
  Widget metric(IconData i, String label, String value) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(i, size: 18, color: gray),
      gap(7),
      txt(label, color: gray, size: 13),
      gap(5),
      txt(value, strong: true, size: 13),
    ],
  );
}
