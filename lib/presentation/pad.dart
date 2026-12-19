import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../domain/model.dart';
import '../application/control.dart';

const cyan = Color(0xff35e1dd),
    blue = Color(0xff547dff),
    ink = Color(0xff0c1019),
    snow = Color(0xfff4f7ff),
    muted = Color(0xff9baabe);
const edgeColors = [
  Color(0xffffc36a),
  cyan,
  Color(0xffa998ff),
  Color(0xff6f9fff),
];
const edgeIcons = [
  Icons.brightness_6_outlined,
  Icons.volume_up_rounded,
  Icons.keyboard_alt_outlined,
  Icons.fast_forward_rounded,
];
const generic = [
  'Display|سطوع الشاشة',
  'Volume|الصوت',
  'Key lights|المفاتيح',
  'Seek|الوسائط',
];
const defaultPair = [
  ['light+', 'light-'],
  ['vol+', 'vol-'],
  ['key-', 'key+'],
  ['back', 'fwd'],
];
String edgeTitle(Control c, int z) {
  final a = c.profile.at(z, z < 2 ? 0 : 2), b = c.profile.at(z, z < 2 ? 1 : 3);
  if (a.enabled &&
      b.enabled &&
      defaultPair[z].contains(a.action) &&
      defaultPair[z].contains(b.action)) {
    return c.t(generic[z]);
  }
  return c.t(
    names[a.enabled
        ? a.action
        : b.enabled
        ? b.action
        : 'off']!,
  );
}

class TouchSurface extends StatefulWidget {
  const TouchSurface(this.c, {super.key, this.test = false});
  final Control c;
  final bool test;
  @override
  State<TouchSurface> createState() => _TouchSurfaceState();
}

class _TouchSurfaceState extends State<TouchSurface>
    with SingleTickerProviderStateMixin {
  late final ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );
  Offset tilt = Offset.zero, origin = Offset.zero;
  int hover = -1;
  @override
  void dispose() {
    ripple.dispose();
    super.dispose();
  }

  int zone(Offset p, Size size) {
    final x = p.dx / size.width, y = p.dy / size.height;
    final w = widget.c.profile.widths;
    final v = x < w[0] / 100
        ? 0
        : x > 1 - w[1] / 100
        ? 1
        : -1;
    final h = y < w[2] / 100
        ? 2
        : y > 1 - w[3] / 100
        ? 3
        : -1;
    if (v >= 0 && h >= 0 && widget.test) return 4 + (h - 2) * 2 + v;
    if (widget.test) {
      return v >= 0
          ? v
          : h >= 0
          ? h
          : 8;
    }
    final gaps = [x, 1 - x, y, 1 - y];
    final d = gaps.reduce(math.min);
    return d < .32 ? gaps.indexOf(d) : -1;
  }

  void update(Offset p, Size size, {bool click = false}) {
    final z = zone(p, size);
    final c = widget.c;
    if (click && !widget.test && z >= 0) {
      c.navigate(1, edge: z);
      return;
    }
    if (click && widget.test && c.simulation) {
      origin = p;
      c.frame = {'z': z, 'm': -1, 'n': 1};
      c.trail.clear();
      c.lastAction = '';
      c.result = '';
      if (c.animate) ripple.forward(from: 0);
      c.refresh();
    }
    setState(() {
      hover = z;
      tilt = Offset(p.dx / size.width - .5, p.dy / size.height - .5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final disabled = !c.animate || MediaQuery.disableAnimationsOf(context);
    final active = widget.test && c.trail.isNotEmpty
        ? (c.frame['z'] ?? -1) as int
        : hover;
    return LayoutBuilder(
      builder: (context, b) {
        final width = math.min(b.maxWidth, b.maxHeight * 1.57) * .89;
        final size = Size(width, width / 1.57);
        final amount = disabled ? Offset.zero : tilt;
        return Center(
          child: TweenAnimationBuilder<Offset>(
            tween: Tween(end: amount),
            duration: Duration(milliseconds: disabled ? 0 : 135),
            builder: (context, v, child) => Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .00085)
                ..rotateX(disabled ? 0 : -.17 - v.dy * .17)
                ..rotateY(v.dx * .16),
              child: child,
            ),
            child: MouseRegion(
              cursor: !widget.test && hover >= 0
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              onHover: (e) => update(e.localPosition, size),
              onExit: (_) => setState(() {
                hover = -1;
                tilt = Offset.zero;
              }),
              child: GestureDetector(
                onTapUp: (e) => update(e.localPosition, size, click: true),
                onPanStart: widget.test && c.simulation
                    ? (e) => update(e.localPosition, size, click: true)
                    : null,
                onPanUpdate: widget.test && c.simulation
                    ? (e) {
                        final pos = e.localPosition, delta = pos - origin;
                        final z = c.frame['z'] as int? ?? 8;
                        if (c.trail.length >= 20) c.trail.removeAt(0);
                        c.trail.add(
                          Offset(
                            (pos.dx / size.width).clamp(0, 1),
                            (pos.dy / size.height).clamp(0, 1),
                          ),
                        );
                        if (delta.distance > 12) {
                          final m = delta.dx.abs() > delta.dy.abs()
                              ? (delta.dx < 0 ? 2 : 3)
                              : (delta.dy < 0 ? 0 : 1);
                          c.frame['m'] = m;
                          final binding = z < 8 ? c.profile.at(z, m) : null;
                          c.lastAction = c.t(
                            names[binding?.enabled == true
                                ? binding!.action
                                : 'off']!,
                          );
                          c.result = c.t('Preview only|معاينة فقط');
                        }
                        c.refresh();
                      }
                    : null,
                child: Semantics(
                  label: c.t('Touchpad edge map|خريطة حواف لوحة اللمس'),
                  image: true,
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: ripple,
                      builder: (_, child) => CustomPaint(
                        size: size,
                        painter: PadPainter(
                          active,
                          widget.test ? List.of(c.trail) : [],
                          origin,
                          ripple.value,
                        ),
                        child: child,
                      ),

                      child: SizedBox.fromSize(
                        size: size,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Opacity(
                              opacity: .23,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    'assets/tactora.png',
                                    width: width * .105,
                                  ),
                                  SizedBox(height: width * .016),
                                  Text(
                                    'TACTORA',
                                    style: TextStyle(
                                      fontSize: width * .028,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: width * .008,
                                      color: snow,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            for (int z = 0; z < 4; z++)
                              Align(
                                alignment: [
                                  const Alignment(-.91, 0),
                                  const Alignment(.91, 0),
                                  const Alignment(0, -.86),
                                  const Alignment(0, .86),
                                ][z],
                                child: IgnorePointer(
                                  child: AnimatedOpacity(
                                    duration: Duration(
                                      milliseconds: disabled ? 0 : 140,
                                    ),
                                    opacity: active < 0 || active == z
                                        ? 1
                                        : .45,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          edgeIcons[z],
                                          size: width * .055,
                                          color: edgeColors[z],
                                        ),
                                        if (width > 290)
                                          SizedBox(
                                            width: width * .23,
                                            child: Text(
                                              edgeTitle(c, z),
                                              textAlign: TextAlign.center,
                                              overflow: TextOverflow.ellipsis,
                                              maxLines: 1,
                                              style: TextStyle(
                                                fontSize: width * .029,
                                                color: snow,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class PadPainter extends CustomPainter {
  PadPainter(this.active, this.trail, this.origin, this.ripple);
  final int active;
  final List<Offset> trail;
  final Offset origin;
  final double ripple;
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, r = Radius.circular(w * .055);
    final rect = Offset.zero & s;
    final body = RRect.fromRectAndRadius(rect, r);
    final p = Paint()..isAntiAlias = true;
    void surface(
      RRect rr,
      List<Color> colors, [
      Alignment begin = Alignment.topLeft,
      Alignment end = Alignment.bottomRight,
    ]) {
      p.shader = LinearGradient(
        colors: colors,
        begin: begin,
        end: end,
      ).createShader(rr.outerRect);
      c.drawRRect(rr, p);
      p.shader = null;
    }

    c.drawShadow(
      Path()..addRRect(body.shift(Offset(0, h * .075))),
      Colors.black,
      28,
      true,
    );
    surface(
      body.shift(Offset(0, h * .036)),
      const [
        Color(0xff161e2e),
        Color(0xff617690),
        Color(0xff1b263d),
        Color(0xff40516b),
        Color(0xff10151e),
      ],
      Alignment.centerLeft,
      Alignment.centerRight,
    );
    surface(body, const [
      Color(0xffb0c1d3),
      Color(0xff344358),
      Color(0xff19273b),
      Color(0xff607690),
    ]);
    surface(body.deflate(1.5), const [Color(0xff0d1523), Color(0xff151e2d)]);
    final inner = body.deflate(w * .014);
    surface(inner, const [
      Color(0xff36465c),
      Color(0xff1b273a),
      Color(0xff111a2b),
      Color(0xff202c41),
    ]);
    c.save();
    c.clipRRect(inner);
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(w * .69, 0)
      ..lineTo(w * .3, h)
      ..lineTo(0, h)
      ..close();
    p.shader = const LinearGradient(
      colors: [Color(0x0dffffff), Color(0x02ffffff)],
    ).createShader(rect);
    c.drawPath(path, p);
    p.shader = null;
    c.restore();
    for (int i = 0; i < 4; i++) {
      final vertical = i < 2,
          b = (i == 0 || i == 2) ? w * .012 : (vertical ? w : h) - w * .012;
      final a = vertical ? Offset(b, h * .19) : Offset(w * .22, b);
      final z = vertical ? Offset(b, h * .81) : Offset(w * .78, b);
      final color = edgeColors[i];
      final selected = i == active;
      p
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * (selected ? .037 : .022)
        ..color = color.withValues(alpha: selected ? .78 : .42)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .027);
      c.drawLine(a, z, p);
      p
        ..maskFilter = null
        ..strokeWidth = selected ? 4 : 2.6
        ..color = color;
      c.drawLine(a, z, p);
      for (final side in [-1, 1]) {
        final center = Offset.lerp(a, z, side < 0 ? .09 : .91)!;
        final normal = vertical
            ? Offset(w * .054 * (i == 0 ? 1 : -1), 0)
            : Offset(0, w * .049 * (i == 2 ? 1 : -1));
        final t = center + normal;
        final dx = vertical ? Offset(w * .011, 0) : Offset(0, w * .011);
        final dy = vertical
            ? Offset(0, side * w * .012)
            : Offset(side * w * .012, 0);
        p.strokeWidth = 1.7;
        c.drawLine(t - dx, t + dy, p);
        c.drawLine(t + dx, t + dy, p);
      }
    }
    if (ripple > 0 && ripple < 1) {
      c.drawCircle(
        origin,
        ripple * w * .12,
        Paint()
          ..color = cyan.withValues(alpha: 1 - ripple)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    Offset point(Offset o) => Offset(o.dx * w, o.dy * h);
    for (int i = 1; i < trail.length; i++) {
      c.drawLine(
        point(trail[i - 1]),
        point(trail[i]),
        Paint()
          ..strokeWidth = 3
          ..color = cyan.withValues(alpha: i / trail.length),
      );
    }
    if (trail.isNotEmpty) {
      final at = point(trail.last);
      c.drawCircle(at, 14, Paint()..color = cyan.withValues(alpha: .28));
      c.drawCircle(at, 6, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(PadPainter old) =>
      old.active != active ||
      old.ripple != ripple ||
      trail.isNotEmpty ||
      old.trail.isNotEmpty;
}
