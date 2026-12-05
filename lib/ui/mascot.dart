import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// حال کاراکتر گلدون
enum Mood { calm, happy, sad }

/// کاراکتر اپ: گلدون سفید با دو برگ و صورت (طراحی خود گلدون).
/// پلک می‌زند، برگ‌هایش آرام تاب می‌خورند، با لمس می‌پرد؛ وقتی ناراحت است برگ‌هایش می‌افتد.
/// با «کاهش حرکت» فقط حالت ثابت نشان داده می‌شود.
class Mascot extends StatefulWidget {
  final double size;
  final Mood mood;
  final VoidCallback? onTap;
  final String? label;
  const Mascot({super.key, this.size = 200, this.mood = Mood.calm, this.onTap, this.label});

  @override
  State<Mascot> createState() => MascotState();
}

class MascotState extends State<Mascot> with TickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
  late final AnimationController _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _idle.stop();
    } else if (!_idle.isAnimating) {
      _idle.repeat();
    }
  }

  @override
  void didUpdateWidget(Mascot old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood && widget.mood == Mood.happy) hop();
  }

  /// پرش کوتاه (برای واکنش به لمس یا خبر خوب)
  void hop() {
    if (Motion.reduced(context)) return;
    _hop.forward(from: 0);
  }

  @override
  void dispose() {
    _idle.dispose();
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final droop = switch (widget.mood) { Mood.sad => 1.0, Mood.happy => -0.4, Mood.calm => 0.0 };
    final child = TweenAnimationBuilder<double>(
      tween: Tween(end: droop),
      duration: Motion.d(context, const Duration(milliseconds: 600)),
      curve: Motion.spring,
      builder: (_, d, __) => AnimatedBuilder(
        animation: Listenable.merge([_idle, _hop]),
        builder: (_, __) {
          final h = _hop.value;
          final y = h == 0 ? 0.0 : -math.sin(h * math.pi) * widget.size * 0.11;
          final squash = h == 0 ? 1.0 : 1 + math.sin(h * math.pi * 2) * 0.04;
          return Transform.translate(
            offset: Offset(0, y),
            child: Transform.scale(
              scaleX: squash,
              scaleY: 2 - squash,
              alignment: Alignment.bottomCenter,
              child: CustomPaint(
                size: Size(widget.size, widget.size * 1.1),
                painter: _MascotPainter(t: _idle.value, droop: d, mood: widget.mood),
              ),
            ),
          );
        },
      ),
    );
    if (widget.onTap == null) return ExcludeSemantics(child: child);
    return Semantics(
      button: true,
      label: widget.label ?? 'گلدون',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          hop();
          widget.onTap!();
        },
        child: child,
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  final double t, droop;
  final Mood mood;
  _MascotPainter({required this.t, required this.droop, required this.mood});

  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 200; // طراحی روی ۲۰۰×۲۲۰
    canvas.save();
    canvas.scale(k);

    // سایه
    canvas.drawOval(Rect.fromCenter(center: const Offset(100, 212), width: 124, height: 16), Paint()..color = const Color(0x1A000000));

    // ساقه و برگ‌ها، با تاب ملایم
    final sway = math.sin(t * math.pi * 2) * 0.07;
    canvas.save();
    canvas.translate(100, 76);
    canvas.rotate(sway);
    canvas.translate(-100, -76);
    canvas.drawLine(const Offset(100, 76), const Offset(100, 46),
        Paint()
          ..color = const Color(0xFF6E8A4B)
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round);
    _leaf(canvas, const Offset(100, 52), angle: -0.66 * droop, left: true);
    _leaf(canvas, const Offset(100, 44), angle: 0.6 * droop, left: false);
    canvas.restore();

    // گلدان
    final pot = Path()
      ..moveTo(50, 84)
      ..lineTo(150, 84)
      ..lineTo(141, 194)
      ..quadraticBezierTo(139, 208, 124, 208)
      ..lineTo(76, 208)
      ..quadraticBezierTo(61, 208, 59, 194)
      ..close();
    canvas.drawPath(pot, Paint()..color = const Color(0xFFF4F1EA));
    canvas.drawPath(
        Path()
          ..moveTo(50, 84)
          ..lineTo(150, 84)
          ..lineTo(148, 108)
          ..lineTo(52, 108)
          ..close(),
        Paint()..color = const Color(0x8CE9E4D8));
    canvas.drawRRect(RRect.fromLTRBR(42, 70, 158, 94, const Radius.circular(12)), Paint()..color = const Color(0xFFFBF9F4));

    // چشم‌ها با پلک زدن (هر ۴ ثانیه یک بار)
    final blink = (t > 0.93 && t < 0.99) ? 0.12 : 1.0;
    final ink = Paint()..color = const Color(0xFF1B1B1B);
    for (final x in const [82.0, 118.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, mood == Mood.sad ? 136 : 134), width: 11, height: 15 * blink), ink);
      if (blink == 1) canvas.drawCircle(Offset(x + 2, 131), 1.8, Paint()..color = Colors.white);
    }
    // گونه‌ها
    final cheek = Paint()..color = const Color(0xBFF2B8A8);
    canvas.drawCircle(const Offset(68, 152), 8, cheek);
    canvas.drawCircle(const Offset(132, 152), 8, cheek);
    // دهان
    final mouth = switch (mood) {
      Mood.happy => Path()
        ..moveTo(86, 148)
        ..quadraticBezierTo(100, 168, 114, 148),
      Mood.sad => Path()
        ..moveTo(89, 158)
        ..quadraticBezierTo(100, 148, 111, 158),
      Mood.calm => Path()
        ..moveTo(88, 150)
        ..quadraticBezierTo(100, 162, 112, 150),
    };
    canvas.drawPath(
        mouth,
        Paint()
          ..color = const Color(0xFF1B1B1B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round);
    canvas.restore();
  }

  void _leaf(Canvas c, Offset base, {required double angle, required bool left}) {
    c.save();
    c.translate(base.dx, base.dy);
    c.rotate(angle); // مثبت = ساعت‌گرد (محور y رو به پایین)
    final p = left
        ? (Path()
          ..moveTo(0, 0)
          ..cubicTo(-18, -18, -40, -16, -46, -2)
          ..cubicTo(-32, 8, -12, 8, 0, 0))
        : (Path()
          ..moveTo(0, 0)
          ..cubicTo(14, -22, 40, -24, 50, -12)
          ..cubicTo(38, 2, 16, 6, 0, 0));
    c.drawPath(p, Paint()..color = left ? const Color(0xFF8DB061) : G.leaf);
    c.restore();
  }

  @override
  bool shouldRepaint(_MascotPainter o) => o.t != t || o.droop != droop || o.mood != mood;
}
