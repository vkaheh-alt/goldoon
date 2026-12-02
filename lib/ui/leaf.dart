import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../util/lux_math.dart';
import 'theme.dart';
import 'widgets.dart';

/*
 * اجزای امضای «گلخانه‌ی شب»: عکس برگ‌شکل، حلقه‌های رویش، نوار آب، صفحه‌ی نیم‌دایره‌ی نور، تپش دکمه.
 */

/// عکس گیاه با گوشه‌های برگی
class LeafPhoto extends StatelessWidget {
  final String? speciesId;
  final double? width, height;
  final double big, small;
  final bool flip;
  final String? file;
  const LeafPhoto(this.speciesId, {super.key, this.width, this.height, this.big = 64, this.small = 18, this.flip = false, this.file});

  @override
  Widget build(BuildContext context) =>
      PlantPhoto(speciesId, width: width, height: height, radius: leafRadius(big, small, flip: flip), file: file);
}

/// حلقه‌های رویش (تزئینی، پشت تیترها)
class GrowthRings extends StatelessWidget {
  final double size;
  const GrowthRings({super.key, this.size = 300});

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _RingsPainter(G.of(context).skeleton)));
}

class _RingsPainter extends CustomPainter {
  final Color color;
  _RingsPainter(this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = color;
    final c = Offset(s.width / 2, s.height / 2);
    for (var i = 0; i < 5; i++) {
      final rx = s.width * (0.13 + i * 0.1);
      final ry = rx * 0.87;
      canvas.drawOval(Rect.fromCenter(center: c.translate(-i * 2.0, i * 2.0), width: rx * 2, height: ry * 2), p);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter o) => o.color != color;
}

/// نوار پنج‌خانه‌ای «تا آب بعدی»؛ پر شدن خانه‌ها انیمیشن دارد
class WaterSegments extends StatelessWidget {
  final double fraction; // ۰ = تشنه، ۱ = تازه آب خورده
  final Color? color;
  const WaterSegments(this.fraction, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final filled = (fraction.clamp(0, 1) * 5).ceil().clamp(fraction <= 0 ? 0 : 1, 5);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < 5; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          AnimatedContainer(
            duration: Motion.d(context, Motion.medium + Duration(milliseconds: i * 60)),
            curve: Motion.out,
            width: 8,
            height: 18,
            decoration: BoxDecoration(
              color: i < filled ? (color ?? g.tint) : const Color(0xFF2B3A32),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ]),
    );
  }
}

/// صفحه‌ی نیم‌دایره‌ی نور: بازه‌ی مناسب گیاه روشن، نقطه = نور فعلی (مقیاس لگاریتمی)
class LightDial extends StatelessWidget {
  final double? lux;
  final LuxTarget? target;
  final double width;
  final double stroke;
  /// درجه‌بندی دور کمان و عقربه (برای نورسنج تمام‌صفحه)
  final bool detailed;
  const LightDial({super.key, required this.lux, this.target, this.width = 120, this.stroke = 10, this.detailed = false});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: lux == null ? 0 : LuxMath.barPosition(lux!)),
      duration: Motion.d(context, Motion.slow),
      curve: Motion.out,
      builder: (_, v, __) => CustomPaint(
        size: Size(width, width / 2 + stroke + (detailed ? 18 : 0)),
        painter: _DialPainter(
          value: lux == null ? null : v,
          from: target == null ? null : LuxMath.barPosition(target!.min.toDouble()),
          to: target == null ? null : LuxMath.barPosition(target!.max.toDouble()),
          track: g.line,
          accent: g.tint,
          knob: g.ink,
          ground: g.card,
          stroke: stroke,
          detailed: detailed,
          tick: g.line,
          tickMajor: g.muted,
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  final double? value, from, to;
  final Color track, accent, knob, ground;
  final double stroke;
  final bool detailed;
  final Color tick, tickMajor;
  _DialPainter({this.value, this.from, this.to, required this.track, required this.accent, required this.knob, required this.ground, required this.stroke, this.detailed = false, required this.tick, required this.tickMajor});

  @override
  void paint(Canvas canvas, Size s) {
    final pad = detailed ? 18.0 : 0.0;
    final r = s.width / 2 - stroke / 2 - pad;
    final c = Offset(s.width / 2, s.height - stroke / 2);
    if (detailed) {
      // ۴۱ خط درجه؛ هر دهه (۱۰، ۱۰۰، ۱هزار، …) پررنگ‌تر
      for (var i = 0; i <= 40; i++) {
        final major = i % 10 == 0;
        final a = math.pi + math.pi * i / 40;
        final r1 = r + stroke / 2 + 6, r2 = r1 + (major ? 10 : 5);
        canvas.drawLine(c + Offset(math.cos(a) * r1, math.sin(a) * r1), c + Offset(math.cos(a) * r2, math.sin(a) * r2),
            Paint()
              ..color = major ? tickMajor : tick
              ..strokeWidth = major ? 2 : 1.2);
      }
    }
    final rect = Rect.fromCircle(center: c, radius: r);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, base..color = track);
    if (from != null && to != null) {
      canvas.drawArc(rect, math.pi + math.pi * from!, math.pi * (to! - from!), false,
          base..color = accent.withOpacity(value == null ? 0.35 : 0.5));
    }
    if (value != null) {
      final a = math.pi + math.pi * value!;
      final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
      if (detailed) {
        canvas.drawLine(c, p, Paint()
          ..color = knob.withOpacity(0.5)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round);
        canvas.drawCircle(c, 5, Paint()..color = knob);
      }
      canvas.drawCircle(p, stroke * 0.85, Paint()..color = ground);
      canvas.drawCircle(p, stroke * 0.62, Paint()..color = (from != null && value! >= from! && value! <= to!) ? accent : knob);
    }
  }

  @override
  bool shouldRepaint(_DialPainter o) => o.value != value || o.from != from || o.to != to || o.detailed != detailed;
}

/// دکمه‌ی گرد اصلی با حلقه‌ی تپنده (وقتی کاری منتظر است)
class PulseButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool pulsing;
  final double size;
  final Color? color, iconColor;
  const PulseButton({super.key, required this.icon, required this.label, required this.onTap, this.pulsing = true, this.size = 60, this.color, this.iconColor});

  @override
  State<PulseButton> createState() => _PulseButtonState();
}

class _PulseButtonState extends State<PulseButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PulseButton old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.pulsing && !Motion.reduced(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final bg = widget.color ?? g.tint;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
        if (widget.pulsing)
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final t = Curves.easeOut.transform(_c.value);
              return IgnorePointer(
                child: Transform.scale(
                  scale: 1 + t * 0.7,
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(widget.size * 0.36),
                      border: Border.all(color: bg.withOpacity((1 - t) * 0.7), width: 2),
                    ),
                  ),
                ),
              );
            },
          ),
        Tactile(
          onTap: widget.onTap,
          label: widget.label,
          width: widget.size,
          height: widget.size - 5,
          radius: BorderRadius.circular(widget.size * 0.36),
          face: bg,
          edge: widget.color == null ? Seed.edge : Color.lerp(bg, Colors.black, 0.45)!,
          haptic: TapFeel.medium,
          child: AnimatedSwitcher(
            duration: Motion.d(context, Motion.medium),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
            child: Icon(widget.icon, key: ValueKey(widget.icon), size: widget.size * 0.42, color: widget.iconColor ?? g.onTint),
          ),
        ),
      ]),
    );
  }
}

/// کارت تیره‌ی کوچک آمار
class StatTile extends StatelessWidget {
  final String value, label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? iconColor;
  const StatTile({super.key, required this.value, required this.label, this.onTap, this.icon, this.iconColor});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Pressable(
      onTap: onTap,
      scale: 0.96,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: g.card, borderRadius: BorderRadius.circular(22)),
        child: Row(children: [
          if (icon != null) ...[Icon(icon, size: 20, color: iconColor ?? g.tint), const SizedBox(width: 8)],
          Expanded(child: Text(label, style: T.caption.copyWith(color: g.muted), maxLines: 2)),
          value.isEmpty
              ? ForwardChevron(color: g.muted)
              : Text(value, style: T.title2.copyWith(height: 1.2)),
        ]),
      ),
    );
  }
}

/// شمارنده‌ی درشت درخشان؛ با تغییر عدد، عدد جدید از پایین بالا می‌آید
class GlowCount extends StatelessWidget {
  final String text;
  final double size;
  const GlowCount(this.text, {super.key, this.size = 100});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return AnimatedSwitcher(
      duration: Motion.d(context, Motion.medium),
      transitionBuilder: (c, a) => SlideTransition(
        position: Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Motion.out)),
        child: FadeTransition(opacity: a, child: c),
      ),
      child: Text(
        text,
        key: ValueKey(text),
        style: T.display.copyWith(
          fontSize: size,
          height: 0.95,
          color: g.tint,
          shadows: [Shadow(color: g.tint.withOpacity(0.45), blurRadius: 36)],
        ),
      ),
    );
  }
}

/// ظاهر شدن پله‌ای اجزای فهرست (۴۰ میلی‌ثانیه فاصله)
class StaggerIn extends StatelessWidget {
  final int index;
  final Widget child;
  const StaggerIn({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + index * 40),
      curve: Interval((index * 40) / (380 + index * 40), 1, curve: Motion.out),
      builder: (_, t, c) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, (1 - t) * 16), child: c)),
      child: child,
    );
  }
}
