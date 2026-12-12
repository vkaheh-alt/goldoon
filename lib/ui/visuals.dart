import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/db.dart';
import '../data/plant.dart';
import '../data/watering.dart';
import '../util/fa.dart';
import '../util/lux_math.dart';
import 'theme.dart';
import 'widgets.dart';
import 'ph.dart';

/*
 * گرافیک‌های طراحی ۳: گیاه بدون زمینه، خط زمان آب، ریتم آبیاری، صفحه‌ی نیم‌دایره‌ی نور،
 * لغزنده‌ی رطوبت خاک و قطره‌های در حال ریزش.
 * همه‌ی عددها واقعی‌اند (تاریخ آب، فاصله‌ی یادگرفته، لوکس سنجیده)؛ چیزی ساختگی نشان داده نمی‌شود.
 */

const _fontFamily = 'Vazirmatn';

TextPainter _tp(String text, TextStyle style, {TextDirection dir = TextDirection.rtl}) =>
    TextPainter(text: TextSpan(text: text, style: style.copyWith(fontFamily: _fontFamily)), textDirection: dir)..layout();

// ───────────── گیاه ─────────────

/// تصویر گیاه به سبک طراحی ۳: اگر نسخه‌ی بدون زمینه داریم، خود گیاه با سایه‌ی نرم زیرش؛
/// وگرنه عکس (عکس خود کاربر یا دانشنامه) با گوشه‌ی گرد.
class PlantFigure extends StatelessWidget {
  final String? speciesId;
  final String? file;
  final double? width, height;
  final BorderRadius radius;
  final bool shadow;
  final Alignment alignment;
  const PlantFigure(this.speciesId,
      {super.key, this.file, this.width, this.height, this.radius = const BorderRadius.all(Radius.circular(26)), this.shadow = true, this.alignment = Alignment.bottomCenter});

  static bool isCutout(String? speciesId, String? file) =>
      !(file != null && File(file).existsSync()) && PlantRepository.hasCutout(speciesId);

  @override
  Widget build(BuildContext context) {
    if (!isCutout(speciesId, file)) {
      return PlantPhoto(speciesId, file: file, width: width, height: height, radius: radius);
    }
    // همه‌ی بچه‌ها Positioned‌اند تا Stack کل جای داده‌شده را بگیرد
    return SizedBox(
      width: width,
      height: height,
      child: Stack(clipBehavior: Clip.none, children: [
        if (shadow)
          // سایه‌ی بیضی زیر گلدان
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: FractionallySizedBox(
                widthFactor: 0.62,
                child: Container(
                  height: 14,
                  decoration: const ShapeDecoration(shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.elliptical(100, 14))), shadows: [BoxShadow(color: Color(0x33000000), blurRadius: 16, spreadRadius: -2)]),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: Image.asset(
            PlantRepository.cutoutAsset(speciesId!),
            fit: BoxFit.contain,
            alignment: alignment,
            cacheHeight: 900,
            errorBuilder: (_, __, ___) => PlantPhoto(speciesId, radius: radius),
          ),
        ),
      ]),
    );
  }
}

/// امضای بصری بَرگا: عکس بدون‌زمینه‌ی گیاه از بالای قاب کاشی‌اش بیرون می‌زند.
/// اگر نسخه‌ی بدون زمینه نداریم (یا عکس خود کاربر است)، همان عکس داخل قاب گرد می‌نشیند.
class PopOutPlant extends StatelessWidget {
  final String? speciesId;
  final String? file;
  final double size;
  final Color? tile;
  final double? radius;
  /// چقدر بلندتر از قاب (۱٫۳۲ یعنی ۳۲٪ بیرون می‌زند)
  final double rise;
  const PopOutPlant(this.speciesId, {super.key, this.file, this.size = 64, this.tile, this.radius, this.rise = 1.32});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final r = BorderRadius.circular(radius ?? size * 0.28);
    if (!PlantFigure.isCutout(speciesId, file)) {
      return PlantPhoto(speciesId, file: file, width: size, height: size, radius: r);
    }
    return SizedBox(
      width: size,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: DecoratedBox(decoration: ShapeDecoration(color: tile ?? g.mint, shape: RoundedSuperellipseBorder(borderRadius: r))),
        ),
        Positioned(
          left: -size * 0.12,
          right: -size * 0.12,
          bottom: size * 0.03,
          height: size * rise,
          child: Image.asset(
            PlantRepository.cutoutAsset(speciesId!),
            fit: BoxFit.contain,
            alignment: Alignment.bottomCenter,
            cacheHeight: (size * rise * 3).round(),
            errorBuilder: (_, __, ___) => PlantPhoto(speciesId, radius: r),
          ),
        ),
      ]),
    );
  }
}

// ───────────── حلقه‌ی آب دور دکمه ─────────────

/// حلقه‌ی نازک دور دکمه‌ی آب: هرچه به موعد نزدیک‌تر، کمان کوتاه‌تر (۱ = تازه آب خورده)
class WaterRing extends StatelessWidget {
  final double fraction;
  final double size;
  final Widget child;
  final Color color;
  const WaterRing({super.key, required this.fraction, required this.child, this.size = 48, this.color = G.water});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: fraction.clamp(0, 1).toDouble()),
        duration: Motion.d(context, Motion.slow),
        curve: Motion.out,
        builder: (_, v, c) => CustomPaint(
          size: Size.square(size),
          painter: _RingPainter(v, color),
          child: SizedBox.square(dimension: size, child: Center(child: c)),
        ),
        child: child,
      );
}

class _RingPainter extends CustomPainter {
  final double v;
  final Color color;
  _RingPainter(this.v, this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(1.5, 1.5, s.width - 3, s.height - 3);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = const Color(0xFFE9E9E5));
    if (v > 0) canvas.drawArc(r, -math.pi / 2, -math.pi * 2 * v, false, p..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color;
}

// ───────────── خط زمان آب ─────────────

/// خط زمان «از آخرین آب تا آب بعدی». در فارسی زمان از راست به چپ می‌رود:
/// راست = روزی که آب خورد، چپ = نوبت بعدی، دکمه‌ی سفید = امروز.
class WaterTimeline extends StatelessWidget {
  final MyPlant m;
  const WaterTimeline(this.m, {super.key});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final now = nowMs();
    final start = m.lastWateredAt;
    final end = m.nextWaterAt;
    final span = math.max(1, end - start);
    final frac = ((now - start) / span).clamp(0.0, 1.0).toDouble();
    final overdueDays = ((startOfDay(now) - startOfDay(end)) / dayMs).round();
    final due = m.isDueToday;
    final days = (span / dayMs).round();
    final winter = isWinterMonth(DateTime.now().month);
    final left = ((startOfDay(end) - startOfDay(now)) / dayMs).round();

    final (big, bigColor) = overdueDays > 0
        ? ('${fa(overdueDays)} روز گذشته', g.warnFg)
        : due
            ? ('امروز', G.water)
            : (left == 1 ? 'فردا' : '${fa(left)} روز دیگه', g.ink);

    return Semantics(
      container: true,
      label: 'آب بعدی $big. آخرین آب ${relativeDayFa(start)}. هر ${fa(m.interval)} روز.',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(28))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Ph.dropFill, size: 18, color: G.water),
              const SizedBox(width: 6),
              Text('آب بعدی', style: T.overline.copyWith(color: g.muted)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: ShapeDecoration(color: g.fill, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(12))),
                child: Text('هر ${fa(m.interval)} روز · ${winter ? 'زمستون' : 'تابستون'}',
                    style: T.caption.copyWith(color: g.muted, fontSize: 11)),
              ),
            ]),
            const SizedBox(height: 6),
            AnimatedSwitcher(
              duration: Motion.d(context, Motion.medium),
              child: Text(big, key: ValueKey(big), style: T.number.copyWith(fontSize: 34, color: bigColor, height: 1.25)),
            ),
            const SizedBox(height: 14),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: frac),
              duration: Motion.d(context, const Duration(milliseconds: 900)),
              curve: Motion.out,
              builder: (_, v, __) => CustomPaint(
                size: const Size(double.infinity, 58),
                painter: _TimelinePainter(
                  value: v,
                  days: days,
                  overdue: overdueDays > 0,
                  track: g.fill,
                  tick: const Color(0xFFD5D5D0),
                  warn: const Color(0xFFB07B2C),
                  ink: g.ink,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('آب خورد', style: T.caption.copyWith(color: G.faint, fontSize: 11)),
                  Text(relativeDayFa(start), style: T.footnote.copyWith(fontWeight: FontWeight.w700)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('نوبت بعد', style: T.caption.copyWith(color: G.faint, fontSize: 11)),
                Text(shortDateFa(end), style: T.footnote.copyWith(fontWeight: FontWeight.w700)),
              ]),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _TimelinePainter extends CustomPainter {
  final double value;
  final int days;
  final bool overdue;
  final Color track, tick, warn, ink;
  _TimelinePainter({required this.value, required this.days, required this.overdue, required this.track, required this.tick, required this.warn, required this.ink});

  @override
  void paint(Canvas canvas, Size s) {
    const h = 12.0, knobR = 11.0;
    final y = s.height - 16;
    // راست‌به‌چپ: x(t) از راست شروع می‌شود
    final x0 = s.width - knobR, x1 = knobR;
    double x(double t) => x0 + (x1 - x0) * t;

    // درجه‌ی روزها
    if (days > 1) {
      final step = days <= 21 ? 1 : (days <= 60 ? 7 : 14);
      for (var d = step; d < days; d += step) {
        final tx = x(d / days);
        canvas.drawCircle(Offset(tx, y + h / 2 + 9), 1.6, Paint()..color = tick);
      }
    }

    final r = RRect.fromLTRBR(x1 - knobR + 2, y - h / 2, x0 + knobR - 2, y + h / 2, const Radius.circular(h / 2));
    canvas.drawRRect(r, Paint()..color = track);

    // بخش پرشده: از روز آب تا امروز
    final fx = x(value);
    if (value > 0) {
      final fill = RRect.fromLTRBR(fx, y - h / 2, x0 + knobR - 2, y + h / 2, const Radius.circular(h / 2));
      final colors = overdue ? [warn, const Color(0xFFD9A75A)] : [G.water, G.waterLight];
      canvas.drawRRect(
          fill,
          Paint()
            ..shader = LinearGradient(colors: colors).createShader(Rect.fromLTRB(fx, y - h, x0 + knobR, y + h)));
    }

    // نقطه‌ی شروع (قطره‌ی کوچک) و نقطه‌ی پایان (حلقه)
    canvas.drawCircle(Offset(x0, y), 4, Paint()..color = Colors.white);
    final endPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = overdue ? warn : G.water;
    canvas.drawCircle(Offset(x1, y), 7, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(x1, y), 7, endPaint);
    _drop(canvas, Offset(x1, y), 4.2, overdue ? warn : G.water);

    // امروز
    canvas.drawCircle(Offset(fx, y + 2), knobR + 1, Paint()
      ..color = const Color(0x33000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawCircle(Offset(fx, y), knobR, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(fx, y), knobR - 4, Paint()..color = overdue ? warn : G.water);

    final label = _tp('امروز', TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ink));
    final lx = (fx - label.width / 2).clamp(0.0, s.width - label.width);
    label.paint(canvas, Offset(lx, y - knobR - label.height - 3));
  }

  void _drop(Canvas c, Offset o, double r, Color color) {
    final p = Path()
      ..moveTo(o.dx, o.dy - r * 1.35)
      ..quadraticBezierTo(o.dx + r, o.dy - r * 0.1, o.dx + r * 0.8, o.dy + r * 0.45)
      ..arcToPoint(Offset(o.dx - r * 0.8, o.dy + r * 0.45), radius: Radius.circular(r * 0.85))
      ..quadraticBezierTo(o.dx - r, o.dy - r * 0.1, o.dx, o.dy - r * 1.35)
      ..close();
    c.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TimelinePainter o) => o.value != value || o.days != days || o.overdue != overdue;
}

// ───────────── ریتم آبیاری ─────────────

/// فاصله‌ی واقعی بین آب‌دادن‌های اخیر (ستون‌ها) و فاصله‌ی فعلی (خط‌چین).
/// فقط وقتی حداقل سه آب‌دادن ثبت شده باشد نشان داده می‌شود.
class WaterRhythm extends StatelessWidget {
  final List<CareLog> logs;
  final int interval;
  const WaterRhythm({super.key, required this.logs, required this.interval});

  /// فاصله‌ها (روز) از قدیمی به جدید
  static List<double> gaps(List<CareLog> logs) {
    final w = logs.where((l) => l.type == 'WATER').map((l) => l.at).toList()..sort();
    final out = <double>[];
    for (var i = 1; i < w.length; i++) {
      final d = (w[i] - w[i - 1]) / dayMs;
      if (d >= 0.5) out.add(d);
    }
    return out.length > 8 ? out.sublist(out.length - 8) : out;
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final gs = gaps(logs);
    if (gs.length < 2) return const SizedBox.shrink();
    final avg = gs.reduce((a, b) => a + b) / gs.length;
    return Semantics(
      container: true,
      label: 'ریتم آبیاری: میانگین هر ${fa(avg.round())} روز در ${fa(gs.length)} نوبت اخیر',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(28))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text('ریتم آبیاری', style: T.overline.copyWith(color: g.muted)),
              const Spacer(),
              Text('میانگین ', style: T.caption.copyWith(color: g.muted)),
              Text('${fa(avg.round())} روز', style: T.footnote.copyWith(fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Motion.d(context, const Duration(milliseconds: 800)),
              curve: Motion.out,
              builder: (_, t, __) => CustomPaint(
                size: const Size(double.infinity, 84),
                painter: _RhythmPainter(gs, interval.toDouble(), t, g.muted),
              ),
            ),
            const SizedBox(height: 6),
            Text('ستون‌ها فاصله‌ی واقعی آب‌دادن‌هاته؛ خط‌چین، برنامه‌ی فعلی.',
                style: T.caption.copyWith(color: G.faint, fontSize: 11)),
          ]),
        ),
      ),
    );
  }
}

class _RhythmPainter extends CustomPainter {
  final List<double> gaps;
  final double interval, t;
  final Color muted;
  _RhythmPainter(this.gaps, this.interval, this.t, this.muted);

  @override
  void paint(Canvas canvas, Size s) {
    final maxV = math.max(gaps.reduce(math.max), interval) * 1.15;
    const labelH = 16.0;
    final chartH = s.height - labelH;
    final n = gaps.length;
    final slot = s.width / n;
    final bw = math.min(22.0, slot * 0.5);
    // راست‌به‌چپ: قدیمی‌ترین در راست
    for (var i = 0; i < n; i++) {
      final cx = s.width - slot * (i + 0.5);
      final h = (gaps[i] / maxV) * chartH * t;
      final last = i == n - 1;
      final r = RRect.fromLTRBR(cx - bw / 2, chartH - h, cx + bw / 2, chartH, Radius.circular(bw / 2));
      canvas.drawRRect(r, Paint()..color = last ? G.water : const Color(0xFFCFE1EE));
      final tp = _tp(fa(gaps[i].round()), TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: last ? G.water : muted));
      tp.paint(canvas, Offset(cx - tp.width / 2, chartH + 2));
    }
    // خط‌چین فاصله‌ی فعلی
    final y = chartH - (interval / maxV) * chartH;
    final dash = Paint()
      ..color = G.leaf
      ..strokeWidth = 1.6;
    for (var x = 0.0; x < s.width; x += 8) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, s.width), y), dash);
    }
  }

  @override
  bool shouldRepaint(_RhythmPainter o) => o.t != t || o.interval != interval || o.gaps != gaps;
}

// ───────────── صفحه‌ی نیم‌دایره‌ی نور ─────────────

/// نورسنج نیم‌دایره (مقیاس لگاریتمی ۱۰ تا ۵۰٬۰۰۰ لوکس) با بازه‌ی مناسب گیاه، کمان پرشونده و عقربه.
class LuxGauge extends StatelessWidget {
  final double? lux;
  final LuxTarget? target;
  final double width;
  const LuxGauge({super.key, required this.lux, this.target, this.width = 300});

  static const lo = 10.0, hi = 50000.0;
  static double pos(double x) =>
      ((math.log(x.clamp(lo, hi)) - math.log(lo)) / (math.log(hi) - math.log(lo))).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final t = target ?? const LuxTarget(500, 10000);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: lux == null ? 0.0 : pos(lux!)),
      duration: Motion.d(context, const Duration(milliseconds: 700)),
      curve: const Cubic(0.2, 0.9, 0.3, 1.05),
      builder: (_, v, __) => CustomPaint(
        size: Size(width, width * 0.56),
        painter: _GaugePainter(value: lux == null ? null : v, from: pos(t.min.toDouble()), to: pos(t.max.toDouble())),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double? value;
  final double from, to;
  _GaugePainter({required this.value, required this.from, required this.to});

  @override
  void paint(Canvas canvas, Size s) {
    const stroke = 22.0;
    final c = Offset(s.width / 2, s.height - 14);
    final r = s.width / 2 - stroke / 2 - 16;
    final rect = Rect.fromCircle(center: c, radius: r);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    // ریل
    canvas.drawArc(rect, math.pi, math.pi, false, p..color = LuxPalette.track);
    // بازه‌ی مناسب
    canvas.drawArc(rect, math.pi + math.pi * from, math.pi * (to - from), false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = LuxPalette.band);
    // درجه‌ها: دهه‌ها پررنگ
    for (var i = 0; i <= 36; i++) {
      final a = math.pi + math.pi * i / 36;
      final major = i % 9 == 0;
      final r1 = r + stroke / 2 + 5, r2 = r1 + (major ? 9 : 4);
      canvas.drawLine(c + Offset(math.cos(a) * r1, math.sin(a) * r1), c + Offset(math.cos(a) * r2, math.sin(a) * r2),
          Paint()
            ..color = major ? const Color(0xFFA9A9A4) : const Color(0xFFD5D5D0)
            ..strokeWidth = major ? 2 : 1.2
            ..strokeCap = StrokeCap.round);
    }
    final v = value;
    if (v == null) return;
    final inBand = v >= from && v <= to;
    // کمان مقدار
    if (v > 0.002) {
      canvas.drawArc(rect, math.pi, math.pi * v, false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..strokeCap = StrokeCap.round
            ..shader = SweepGradient(
              startAngle: math.pi,
              endAngle: math.pi * 2,
              colors: inBand ? const [Color(0xFFA9C083), G.leaf] : const [Color(0xFFE3C48F), Color(0xFFB07B2C)],
            ).createShader(rect));
    }
    // عقربه
    final a = math.pi + math.pi * v;
    final tip = c + Offset(math.cos(a) * (r - stroke / 2 - 8), math.sin(a) * (r - stroke / 2 - 8));
    canvas.drawLine(c, tip, Paint()
      ..color = const Color(0xFF1B1B1B)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round);
    canvas.drawCircle(c, 9, Paint()..color = const Color(0xFF1B1B1B));
    canvas.drawCircle(c, 3.5, Paint()..color = Colors.white);
    // نقطه‌ی روی کمان
    final dot = c + Offset(math.cos(a) * r, math.sin(a) * r);
    canvas.drawCircle(dot, stroke / 2 + 2, Paint()..color = Colors.white);
    canvas.drawCircle(dot, stroke / 2 - 4, Paint()..color = inBand ? G.leaf : const Color(0xFFB07B2C));
  }

  @override
  bool shouldRepaint(_GaugePainter o) => o.value != value || o.from != from || o.to != to;
}

// ───────────── قطره‌ها ─────────────

/// چند قطره که از بالا می‌ریزند (بعد از آب دادن)؛ با «کاهش حرکت» چیزی نشان داده نمی‌شود.
class DropsRain extends StatefulWidget {
  final bool active;
  final double width, height;
  const DropsRain({super.key, required this.active, this.width = 120, this.height = 140});

  @override
  State<DropsRain> createState() => _DropsRainState();
}

class _DropsRainState extends State<DropsRain> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(DropsRain old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.active && !Motion.reduced(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active || Motion.reduced(context)) return SizedBox(width: widget.width, height: widget.height);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(size: Size(widget.width, widget.height), painter: _DropsPainter(_c.value)),
      ),
    );
  }
}

class _DropsPainter extends CustomPainter {
  final double t;
  _DropsPainter(this.t);
  static const _xs = [0.2, 0.42, 0.62, 0.82, 0.32, 0.72];
  static const _delay = [0.0, 0.3, 0.6, 0.15, 0.8, 0.45];

  @override
  void paint(Canvas canvas, Size s) {
    for (var i = 0; i < _xs.length; i++) {
      final k = (t + _delay[i]) % 1.0;
      final y = -12 + k * (s.height + 12);
      final o = k < 0.2 ? k / 0.2 : (1 - k) / 0.8;
      final r = RRect.fromLTRBAndCorners(s.width * _xs[i] - 3.5, y, s.width * _xs[i] + 3.5, y + 11,
          topLeft: const Radius.circular(4), topRight: const Radius.circular(4), bottomLeft: const Radius.circular(7), bottomRight: const Radius.circular(7));
      canvas.drawRRect(r, Paint()..color = G.waterLight.withOpacity(0.9 * o.clamp(0.0, 1.0)));
    }
  }

  @override
  bool shouldRepaint(_DropsPainter o) => o.t != t;
}

// ───────────── لغزنده‌ی رطوبت خاک ─────────────

/// لغزنده‌ی سه‌قسمتی «خیسه | کمی نمه | خشکه». هم با لمس هر بخش، هم با کشیدن دستگیره کار می‌کند.
/// در راست‌به‌چپ «خیسه» سمت راست است (مثل طراحی). با هر تغییر بخش لرزش ریز می‌دهد.
class SoilSlider extends StatefulWidget {
  final Soil? value;
  final ValueChanged<Soil> onChanged;
  final List<String> labels; // به ترتیب: خیس، نم، خشک
  const SoilSlider({super.key, required this.value, required this.onChanged, this.labels = const ['خیسه', 'کمی نمه', 'خشکه']});

  static const order = [Soil.wet, Soil.damp, Soil.dry];

  static Color colorOf(Soil? s) => switch (s) {
        Soil.wet => G.water,
        Soil.damp => const Color(0xFF40916C),
        Soil.dry => const Color(0xFFB07B2C),
        null => G.faint,
      };

  static Color fillOf(Soil? s) => switch (s) {
        Soil.wet => const Color(0x595FA8D8),
        Soil.damp => const Color(0x472D6A4F),
        Soil.dry => const Color(0x4DD6AA5A),
        null => Colors.transparent,
      };

  @override
  State<SoilSlider> createState() => _SoilSliderState();
}

class _SoilSliderState extends State<SoilSlider> {
  double? _drag; // ۰ (راست، خیس) تا ۱ (چپ، خشک) هنگام کشیدن

  static double _posOf(Soil s) => switch (s) { Soil.wet => 1 / 6, Soil.damp => 0.5, Soil.dry => 5 / 6 };

  Soil _zone(double t) => t < 1 / 3 ? Soil.wet : (t < 2 / 3 ? Soil.damp : Soil.dry);

  void _emit(Soil s) {
    if (s != widget.value) {
      HapticFeedback.selectionClick();
      widget.onChanged(s);
    }
  }

  @override
  Widget build(BuildContext context) {
    const h = 64.0, knob = 50.0;
    final reduced = Motion.reduced(context);
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      // t از راست اندازه گرفته می‌شود
      double tFromDx(double dx) => (1 - dx / w).clamp(0.0, 1.0);
      final v = widget.value;
      final t = _drag ?? (v == null ? 0.5 : _posOf(v));
      final knobRight = (t * w - knob / 2).clamp(7.0, w - knob - 7);
      final shown = _drag != null ? _zone(_drag!) : v;
      final dur = reduced || _drag != null ? Duration.zero : const Duration(milliseconds: 450);
      const curve = Cubic(0.2, 0.9, 0.3, 1.25);

      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _emit(_zone(tFromDx(d.localPosition.dx))),
          onHorizontalDragStart: (d) => setState(() => _drag = tFromDx(d.localPosition.dx)),
          onHorizontalDragUpdate: (d) {
            final nt = tFromDx(d.localPosition.dx);
            final before = _zone(_drag ?? nt);
            setState(() => _drag = nt);
            if (_zone(nt) != before) HapticFeedback.selectionClick();
          },
          onHorizontalDragEnd: (_) {
            final z = _zone(_drag ?? 0.5);
            setState(() => _drag = null);
            if (z != widget.value) widget.onChanged(z);
          },
          child: Container(
            height: h,
            decoration: ShapeDecoration(color: const Color(0xFFEFEBE2), shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(h / 2))),
            clipBehavior: Clip.antiAlias,
            child: Stack(children: [
              // پرشدگی از راست تا دستگیره
              AnimatedPositioned(
                duration: dur,
                curve: curve,
                top: 0,
                bottom: 0,
                right: 0,
                width: shown == null ? 0 : knobRight + knob + 7,
                child: AnimatedContainer(
                  duration: reduced ? Duration.zero : Motion.medium,
                  decoration: ShapeDecoration(color: SoilSlider.fillOf(shown), shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(h / 2))),
                ),
              ),
              // سه بخش با نقطه‌ی راهنما
              Row(children: [
                for (var k = 0; k < 3; k++)
                  Expanded(child: Center(child: Container(width: 5, height: 5, decoration: const BoxDecoration(color: Color(0xFFC9C9C4), shape: BoxShape.circle)))),
              ]),
              AnimatedPositioned(
                duration: dur,
                curve: curve,
                top: (h - knob) / 2,
                right: knobRight,
                child: AnimatedOpacity(
                  duration: Motion.d(context, Motion.medium),
                  opacity: v == null && _drag == null ? 0.55 : 1,
                  child: Container(
                    width: knob,
                    height: knob,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Color(0x2E000000), blurRadius: 14, offset: Offset(0, 6))],
                    ),
                    child: Icon(
                      shown == Soil.dry ? Ph.grains : Ph.dropFill,
                      size: 20,
                      color: SoilSlider.colorOf(shown),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 6),
        // برچسب‌ها؛ هر کدام دکمه‌ی دسترس‌پذیر جدا (برای صفحه‌خوان)
        Row(children: [
          for (var i = 0; i < 3; i++)
            Expanded(
              child: Semantics(
                button: true,
                inMutuallyExclusiveGroup: true,
                checked: v == SoilSlider.order[i],
                label: widget.labels[i],
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _emit(SoilSlider.order[i]),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Center(
                      child: ExcludeSemantics(
                        child: AnimatedDefaultTextStyle(
                          duration: Motion.d(context, Motion.fast),
                          style: T.footnote.copyWith(
                            fontFamily: _fontFamily,
                            fontWeight: shown == SoilSlider.order[i] ? FontWeight.w800 : FontWeight.w600,
                            color: shown == SoilSlider.order[i] ? SoilSlider.colorOf(shown) : G.faint,
                          ),
                          child: Text(widget.labels[i], textAlign: TextAlign.center),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ]);
    });
  }
}
