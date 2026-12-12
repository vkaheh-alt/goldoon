import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// نوع حرکت هر لایه‌ی تزئینی تصویرسازی
enum IllMotion { twinkle, bob, leaf }

class IllLayer {
  final String file;
  final IllMotion motion;
  final double cx, cy; // مرکز لایه در مختصات SVG
  final double phase; // ۰ تا ۱؛ تا لایه‌ها هم‌زمان تکان نخورند
  const IllLayer(this.file, this.motion, this.cx, this.cy, this.phase);
}

class IllSpec {
  final String key;
  final double w, h;
  final List<IllLayer> layers;
  const IllSpec(this.key, this.w, this.h, this.layers);
  String get base => 'assets/illustrations/${key}_base.svg';
}

/// جلوه‌های مخصوص تصویر «باغبان» کارت امروز (طبق موشن فیگما):
/// تاب خوردن نرم درخت در باد + قطره‌های آب از لوله‌ی آب‌پاش و موج روی خاک.
class GardenerFx {
  final Rect swayRect; // ناحیه‌ی تاج درخت (مختصات SVG)
  final Offset swayPivot; // نقطه‌ی چرخش (پای ساقه)
  final Offset spout; // نوک لوله‌ی آب‌پاش
  final Offset soil; // جای فرود قطره‌ها
  const GardenerFx({required this.swayRect, required this.swayPivot, required this.spout, required this.soil});
}

/// تصویرسازی وکتور با لایه‌های متحرک. چرخه‌ی کل ۸٫۴ ثانیه است و همه‌ی دوره‌ها
/// (۲٫۸ و ۴٫۲ ثانیه) بر آن بخش‌پذیرند تا حلقه بدون پرش تکرار شود.
class MotionIllustration extends StatefulWidget {
  final IllSpec spec;
  final bool flip;
  final GardenerFx? fx;
  const MotionIllustration(this.spec, {super.key, this.flip = false, this.fx});

  @override
  State<MotionIllustration> createState() => _MotionIllustrationState();
}

class _MotionIllustrationState extends State<MotionIllustration> with SingleTickerProviderStateMixin {
  static const _cycle = 8.4;
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 8400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // ۰→۱→۰ نرم
  static double _wave(double u) => 0.5 - 0.5 * math.cos(2 * math.pi * u);

  Widget _layer(IllLayer l, double s, double tau) {
    final pic = SvgPicture.asset('assets/illustrations/${l.file}', fit: BoxFit.fill);
    final origin = Offset(l.cx * s, l.cy * s);
    var m = Matrix4.identity();
    var opacity = 1.0;
    switch (l.motion) {
      case IllMotion.bob:
        final dy = -2.6 * _wave(tau / 4.2 + l.phase);
        m = Matrix4.translationValues(0, dy, 0);
      case IllMotion.twinkle:
        final u = (tau / 2.8 + l.phase) % 1.0;
        final bump = math.pow(math.sin(math.pi * u), 6).toDouble();
        final sc = 1 + 0.22 * bump;
        opacity = 0.72 + 0.28 * bump;
        m = Matrix4.identity()
          ..translate(origin.dx, origin.dy)
          ..rotateZ(0.12 * bump)
          ..scale(sc, sc)
          ..translate(-origin.dx, -origin.dy);
      case IllMotion.leaf:
        final u = tau / 2.8 + l.phase;
        final a = 0.13 * math.sin(2 * math.pi * u);
        final dx = 1.6 * math.sin(2 * math.pi * u + 1.2);
        final dy = -2.4 * _wave(u);
        m = Matrix4.identity()
          ..translate(origin.dx + dx, origin.dy + dy)
          ..rotateZ(a)
          ..translate(-origin.dx, -origin.dy);
    }
    return Positioned.fill(
      child: Opacity(opacity: opacity, child: Transform(transform: m, child: pic)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    return AspectRatio(
      aspectRatio: spec.w / spec.h,
      child: LayoutBuilder(builder: (context, box) {
        final s = box.maxWidth / spec.w;
        final base = SvgPicture.asset(spec.base, fit: BoxFit.fill);
        final fx = widget.fx;
        Widget content = AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final tau = _c.value * _cycle;
            final children = <Widget>[];
            if (fx == null) {
              children.add(Positioned.fill(child: RepaintBoundary(child: base)));
            } else {
              final r = Rect.fromLTRB(fx.swayRect.left * s, fx.swayRect.top * s, fx.swayRect.right * s, fx.swayRect.bottom * s);
              final p = Offset(fx.swayPivot.dx * s, fx.swayPivot.dy * s);
              final a = 0.016 * math.sin(2 * math.pi * tau / 4.2) + 0.006 * math.sin(2 * math.pi * tau / 1.4);
              children
                ..add(Positioned.fill(child: ClipPath(clipper: _Outside(r), child: RepaintBoundary(child: base))))
                ..add(Positioned.fill(
                  child: Transform(
                    transform: Matrix4.identity()
                      ..translate(p.dx, p.dy)
                      ..rotateZ(a)
                      ..translate(-p.dx, -p.dy),
                    child: ClipRect(clipper: _Inside(r), child: RepaintBoundary(child: base)),
                  ),
                ));
            }
            for (final l in spec.layers) {
              children.add(_layer(l, s, tau));
            }
            if (fx != null) {
              children.add(Positioned.fill(child: CustomPaint(painter: _WaterPainter(fx, s, (tau % 2.8) / 2.8))));
            }
            return Stack(children: children);
          },
        );
        if (widget.flip) content = Transform.flip(flipX: true, child: content);
        return ExcludeSemantics(child: content);
      }),
    );
  }
}

class _Outside extends CustomClipper<Path> {
  final Rect r;
  _Outside(this.r);
  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRect(r);
  @override
  bool shouldReclip(_Outside old) => old.r != r;
}

class _Inside extends CustomClipper<Rect> {
  final Rect r;
  _Inside(this.r);
  @override
  Rect getClip(Size size) => r;
  @override
  bool shouldReclip(_Inside old) => old.r != r;
}

/// قطره‌ها با زمان‌بندی همان موشن فیگما (چرخه‌ی ۲٫۸ ثانیه)
class _WaterPainter extends CustomPainter {
  final GardenerFx fx;
  final double s, u;
  _WaterPainter(this.fx, this.s, this.u);

  static const _starts = [0.118, 0.159, 0.196, 0.245, 0.291];
  static const _sizes = [2.6, 3.0, 2.3, 3.0, 2.4];
  static const _water = Color(0xFF4AB8E3);

  @override
  void paint(Canvas canvas, Size size) {
    final d = fx.soil - fx.spout;
    for (var i = 0; i < _starts.length; i++) {
      final k = (u - _starts[i]) % 1.0;
      if (k > 0.2) continue;
      final p = (k / 0.18).clamp(0.0, 1.0);
      // کمان سقوط: افقی یکنواخت، عمودی با شتاب
      final x = fx.spout.dx + d.dx * p;
      final y = fx.spout.dy + d.dy * (0.25 * p + 0.75 * p * p);
      final fade = k > 0.18 ? 1 - (k - 0.18) / 0.02 : 1.0;
      final r = _sizes[i] * s * 1.6;
      canvas.drawOval(Rect.fromCenter(center: Offset(x * s, y * s), width: r, height: r * 1.25), Paint()..color = _water.withOpacity(0.95 * fade));
    }
    for (final st in const [0.30, 0.434]) {
      final k = u - st;
      if (k < 0 || k > 0.085) continue;
      final p = Curves.easeOut.transform(k / 0.085);
      final w = (0.28 + 0.94 * p) * 26 * s;
      final h = (0.28 + 0.5 * p) * 10 * s;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(fx.soil.dx * s, fx.soil.dy * s), width: w, height: h),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2 * s
          ..color = _water.withOpacity(0.76 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_WaterPainter old) => old.u != u || old.s != s;
}
