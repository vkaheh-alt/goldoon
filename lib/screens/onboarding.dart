import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/app.dart';
import '../routes.dart';
import '../ui/kit.dart';
import '../ui/ph.dart';
import '../ui/theme.dart';
import '../ui/visuals.dart';
import '../util/fa.dart';
import 'scan.dart';
import 'shell.dart';

/// آشنایی — طرح «01b Onboarding · جدید» فیگما:
/// «با هر جواب، گیاهت رشد می‌کنه» (جوانه ← برگ ← گل).
/// همه‌ی حرکت‌ها فیزیکی‌اند (فنر واقعی، نه منحنی ثابت) و با «کاهش حرکت» سیستم خاموش می‌شوند.

// ─── ابزار حرکت طبیعی ───
const _springSoft = SpringDescription(mass: 1, stiffness: 170, damping: 20); // ζ≈0.77 — کمی جهش، بدون لرزش
const _springFirm = SpringDescription(mass: 1, stiffness: 260, damping: 28);

extension on AnimationController {
  TickerFuture springTo(double target, {SpringDescription spring = _springSoft}) =>
      animateWith(SpringSimulation(spring, value, target, velocity));
}

/// منحنی فنر میرا برای ورودها (۰→۱ با یک جهش کوچک)
class _SpringCurve extends Curve {
  final double damp, freq;
  const _SpringCurve({this.damp = 6.5, this.freq = 7.5});
  @override
  double transformInternal(double t) => 1 - math.exp(-damp * t) * math.cos(freq * t);
}

const _green100 = Color(0xFFD6F7DA);
const _green200 = Color(0xFFB5E8BC);
const _sunGold = Color(0xFFF5C242);

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int page = 0;
  int level = 1;
  int window = 0; // ۰ جنوبی، ۱ شمالی، ۲ غربی، ۳ شرقی، -۱ نمی‌دونم
  int minutes = 8 * 60 + 30; // ساعت یادآوری (دقیقه از نیمه‌شب)
  bool finishing = false;

  void _go(int p) {
    _pc.animateToPage(p, duration: Motion.d(context, const Duration(milliseconds: 560)), curve: Curves.easeInOutCubic);
  }

  void _next() {
    HapticFeedback.lightImpact();
    page < 4 ? _go(page + 1) : _finish();
  }

  Future<void> _remind(bool on) async {
    final app = App.I;
    app.prefs.reminderHour = minutes ~/ 60;
    app.prefs.reminderMinute = minutes % 60;
    if (on) await Permission.notification.request();
    _next();
  }

  Future<void> _finish({bool scan = false, bool library = false}) async {
    if (finishing) return;
    setState(() => finishing = true);
    final app = App.I;
    app.prefs.sp.setInt('experience', level);
    app.prefs.sp.setInt('window_dir', window);
    app.prefs.onboarded = true;
    await app.scheduleReminders();
    if (!mounted) return;
    if (library) tabIndex.value = 2;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const Shell()));
    if (scan) Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScanScreen()));
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = page == 4;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: page == 0,
        onPopInvokedWithResult: (did, _) {
          if (!did && page > 0) _go(page - 1);
        },
        child: Scaffold(
          backgroundColor: K.bg,
          body: PageView(
            controller: _pc,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (p) => setState(() => page = p),
            children: [
              _Welcome(active: page == 0, onStart: _next, onLogin: () async {
                final ok = await openLogin(context);
                if (ok == true) _next();
              }),
              _QFrame(
                active: page == 1,
                stage: 0,
                no: 1,
                title: 'چقدر با گیاه‌ها\nرفیقی؟',
                sub: 'بر اساس جوابت، توضیح‌ها رو ساده‌تر یا دقیق‌تر می‌گم.',
                onBack: () => _go(0),
                cta: 'ادامه',
                onCta: _next,
                child: _Levels(active: page == 1, value: level, onChanged: (v) => setState(() => level = v)),
              ),
              _QFrame(
                active: page == 2,
                stage: 1,
                no: 2,
                title: 'پنجره‌ی خونه‌ت\nرو به کجاست؟',
                onBack: () => _go(1),
                cta: 'ادامه',
                onCta: _next,
                secondary: 'نمی‌دونم، بعداً با نورسنج اندازه می‌گیرم',
                onSecondary: () {
                  setState(() => window = -1);
                  _next();
                },
                child: _Compass(active: page == 2, value: window < 0 ? 0 : window, onChanged: (v) => setState(() => window = v)),
              ),
              _QFrame(
                active: page == 3,
                stage: 2,
                no: 3,
                title: 'کِی یادت بندازم؟',
                sub: 'خورشید رو جابه‌جا کن؛ هر روز همین ساعت خبرت می‌کنم.',
                onBack: () => _go(2),
                cta: 'یادم بنداز',
                onCta: () => _remind(true),
                secondary: 'بدون یادآور ادامه بده',
                onSecondary: () => _remind(false),
                child: _DayArc(active: page == 3, minutes: minutes, onChanged: (v) => setState(() => minutes = v)),
              ),
              _FirstPlant(
                active: page == 4,
                busy: finishing,
                onBack: () => _go(3),
                onScan: () => _finish(scan: true),
                onLibrary: () => _finish(library: true),
                onLater: () => _finish(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════ ۱ · خوش‌آمد ═════════════════════════

class _Welcome extends StatefulWidget {
  final bool active;
  final VoidCallback onStart, onLogin;
  const _Welcome({required this.active, required this.onStart, required this.onLogin});
  @override
  State<_Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<_Welcome> with TickerProviderStateMixin {
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  late final _ambient = AnimationController(vsync: this, duration: const Duration(seconds: 7));
  late final _poke = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _intro.value = 1;
      _ambient.stop();
    } else if (_intro.value == 0 && !_intro.isAnimating) {
      Future.delayed(const Duration(milliseconds: 120), () {
        if (mounted) _intro.forward();
      });
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _ambient.dispose();
    _poke.dispose();
    super.dispose();
  }

  double _iv(double a, double b, [Curve c = Curves.easeOutCubic]) => Interval(a, b, curve: c).transform(_intro.value);

  // برچسب‌ها: (متن، زیرمتن، رنگ زمینه، رنگ متن، آیکن، x، y، لنگر راست، خط از، خط تا)
  static const _callouts = [
    ('مونسترا', 'Monstera deliciosa', Colors.white, K.fg, null, 370.0, 92.0, true, Offset(300, 120), Offset(240, 165)),
    ('آب بعدی', 'پنج‌شنبه', K.waterSubtle, K.water, Ph.drop, 20.0, 244.0, false, Offset(78, 268), Offset(150, 250)),
    ('نور غیرمستقیم', 'کنار پنجره‌ی شرقی', K.sunSubtle, K.sun, Ph.sun, 372.0, 336.0, true, Offset(314, 352), Offset(245, 330)),
    ('حالش خوبه', null, K.onPrimary, _green200, Ph.check, 20.0, 418.0, false, Offset(80, 430), Offset(165, 445)),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final top = MediaQuery.of(context).padding.top;
    return AnimatedBuilder(
      animation: Listenable.merge([_intro, _ambient, _poke]),
      builder: (context, _) {
        final amb = _ambient.value * 2 * math.pi;
        final archT = _iv(0.0, 0.42, const _SpringCurve(damp: 7, freq: 6));
        final plantT = _iv(0.16, 0.62, const _SpringCurve());
        // تاب برگ‌ها: باد آرام + تکان لمسی که آرام می‌خوابد
        final pk = _poke.value;
        final sway = 0.010 * math.sin(amb) + 0.005 * math.sin(2 * amb + 1.3) + (pk > 0 ? 0.07 * math.exp(-4.5 * pk) * math.sin(pk * 26) : 0);
        final textT = _iv(0.55, 1.0);
        return Column(children: [
          SizedBox(height: top),
          Expanded(
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: 390,
                height: 540,
                child: Stack(clipBehavior: Clip.none, children: [
                  // قوس سبز
                  Positioned(
                    left: 65,
                    top: 150,
                    width: 260,
                    height: 380,
                    child: Transform.translate(
                      offset: Offset(0, (1 - archT) * 120),
                      child: Opacity(
                        opacity: _iv(0, 0.2),
                        child: Stack(children: [
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                color: K.primary,
                                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(130), bottom: Radius.circular(36))),
                              ),
                            ),
                          ),
                          Positioned.fill(child: CustomPaint(painter: _ArchLine(_iv(0.3, 0.75)))),
                        ]),
                      ),
                    ),
                  ),
                  // سایه‌ی کف
                  Positioned(
                    left: 100,
                    top: 496,
                    width: 190,
                    height: 26,
                    child: Opacity(
                      opacity: plantT.clamp(0.0, 1.0) * 0.35,
                      child: Container(decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF25522E), boxShadow: [BoxShadow(color: Color(0xFF25522E), blurRadius: 10)])),
                    ),
                  ),
                  // گیاه
                  Positioned(
                    left: 57,
                    top: 178,
                    width: 275,
                    height: 344,
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        if (!Motion.reduced(context)) _poke.forward(from: 0);
                      },
                      child: Transform(
                        alignment: Alignment.bottomCenter,
                        transform: Matrix4.identity()
                          ..translate(0.0, (1 - plantT) * 90)
                          ..scale(0.82 + 0.18 * plantT, 0.82 + 0.18 * plantT)
                          ..rotateZ(sway),
                        child: Opacity(opacity: _iv(0.16, 0.3), child: const PlantFigure('monstera-deliciosa', shadow: false)),
                      ),
                    ),
                  ),
                  // خطوط و برچسب‌ها
                  for (var i = 0; i < _callouts.length; i++) ..._callout(i, amb),
                ]),
              ),
            ),
          ),
          Opacity(
            opacity: textT,
            child: Transform.translate(
              offset: Offset(0, (1 - textT) * 24),
              child: Padding(
                padding: EdgeInsets.fromLTRB(24, 4, 24, 10 + (bottom > 0 ? bottom : 12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Text('بَرگا', style: KT.display.copyWith(fontSize: 60, height: 1.2, color: K.onPrimary)),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: const ShapeDecoration(color: _green100, shape: StadiumBorder()),
                      child: Text('دستیار گیاه', style: KT.xb.copyWith(color: K.primaryStrong)),
                    ),
                  ]),
                  Text('گیاهت رو می‌شناسه، یادش می‌مونه کِی تشنه‌ست،\nو کمکت می‌کنه سبز بمونه.', style: KT.p.copyWith(color: K.fgAlt, height: 1.75, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 18),
                  _BrandButton('شروع کنیم', widget.onStart, icon: Ph.arrowLeft),
                  KTap(
                    label: 'ورود',
                    onTap: widget.onLogin,
                    child: SizedBox(height: 44, child: Center(child: Text('قبلاً حساب ساختم · ورود', style: KT.sm.copyWith(color: K.mutedFg)))),
                  ),
                ]),
              ),
            ),
          ),
        ]);
      },
    );
  }

  List<Widget> _callout(int i, double amb) {
    final c = _callouts[i];
    final start = 0.5 + i * 0.09;
    final line = _iv(start, start + 0.14);
    final pop = _iv(start + 0.08, start + 0.3, const _SpringCurve(damp: 7, freq: 9));
    final bob = math.sin(amb + i * 1.7) * 2.2;
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: ShapeDecoration(
        color: c.$3,
        shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(16)),
        shadows: const [BoxShadow(color: Color(0x1F12241A), blurRadius: 20, offset: Offset(0, 8), spreadRadius: -6)],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(c.$1, style: KT.xb.copyWith(fontSize: 13, color: c.$4)),
          if (c.$2 != null) Text(c.$2!, style: KT.x.copyWith(fontSize: 11, color: c.$4.withOpacity(0.75))),
        ]),
        if (c.$5 != null) ...[const SizedBox(width: 8), Icon(c.$5, size: 18, color: c.$5 == Ph.check ? K.primary : c.$4)],
      ]),
    );
    return [
      Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _Leader(c.$9, c.$10, line)))),
      Positioned(
        left: c.$8 ? null : c.$6,
        right: c.$8 ? 390 - c.$6 : null,
        top: c.$7 + bob,
        child: Opacity(
          opacity: pop.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.8 + 0.2 * pop, alignment: c.$8 ? Alignment.centerRight : Alignment.centerLeft, child: chip),
        ),
      ),
    ];
  }
}

class _ArchLine extends CustomPainter {
  final double t;
  _ArchLine(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final r = RRect.fromRectAndCorners(const Rect.fromLTWH(14, 14, 232, 352), topLeft: const Radius.circular(116), topRight: const Radius.circular(116), bottomLeft: const Radius.circular(26), bottomRight: const Radius.circular(26));
    final path = Path()..addRRect(r);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xB388D295);
    for (final m in path.computeMetrics()) {
      final len = m.length * t;
      for (var d = 0.0; d < len; d += 9) {
        canvas.drawPath(m.extractPath(d, math.min(d + 3, len)), p);
      }
    }
  }

  @override
  bool shouldRepaint(_ArchLine o) => o.t != t;
}

class _Leader extends CustomPainter {
  final Offset a, b;
  final double t;
  _Leader(this.a, this.b, this.t);
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final p = Paint()
      ..color = K.onPrimary
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    final end = Offset.lerp(a, b, t)!;
    final total = (end - a).distance;
    final dir = (b - a) / (b - a).distance;
    for (var d = 0.0; d < total; d += 7) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + 3, total), p);
    }
    if (t > 0.9) canvas.drawCircle(b, 4 * ((t - 0.9) / 0.1), Paint()..color = K.onPrimary);
  }

  @override
  bool shouldRepaint(_Leader o) => o.t != t;
}

// ═════════════════════════ قاب سؤال‌ها ═════════════════════════

class _QFrame extends StatelessWidget {
  final bool active;
  final int stage, no;
  final String title;
  final String? sub;
  final Widget child;
  final String cta;
  final VoidCallback onCta, onBack;
  final String? secondary;
  final VoidCallback? onSecondary;
  const _QFrame({
    required this.active,
    required this.stage,
    required this.no,
    required this.title,
    this.sub,
    required this.child,
    required this.cta,
    required this.onCta,
    required this.onBack,
    this.secondary,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Row(children: [
            KTap(
              label: 'قبلی',
              onTap: onBack,
              child: Container(
                width: 44,
                height: 44,
                decoration: const ShapeDecoration(color: Colors.white, shape: CircleBorder(side: BorderSide(color: K.border))),
                child: Transform.flip(flipX: true, child: const Icon(Ph.caretLeft, size: 20, color: K.fg)),
              ),
            ),
            const Spacer(),
            _Growth(stage),
          ]),
        ),
        Expanded(
          child: _Stagger(
            active: active,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('سؤال ${fa(no)} از ۳', style: KT.xb.copyWith(fontSize: 13, color: K.primaryStrong)),
                  const SizedBox(height: 6),
                  Text(title, style: KT.title.copyWith(fontSize: 32, height: 1.4, fontWeight: FontWeight.w800)),
                  if (sub != null) ...[const SizedBox(height: 6), Text(sub!, style: KT.sm.copyWith(color: K.mutedFg))],
                ]),
              ),
              Expanded(child: child),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, (bottom > 0 ? bottom : 12)),
          child: Column(children: [
            _DarkButton(cta, onCta),
            SizedBox(
              height: 44,
              child: secondary == null
                  ? null
                  : KTap(label: secondary!, onTap: onSecondary, child: Center(child: Text(secondary!, style: KT.sm.copyWith(color: K.mutedFg, fontWeight: FontWeight.w500)))),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// نشانگر رشد: جوانه ← برگ ← گل
class _Growth extends StatelessWidget {
  final int stage;
  const _Growth(this.stage);
  static const _labels = ['جوانه', 'برگ', 'گل'];

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          AnimatedContainer(
            duration: Motion.d(context, const Duration(milliseconds: 420)),
            curve: Curves.easeOutBack,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: ShapeDecoration(color: i == stage ? K.primary : (i < stage ? _green100 : K.muted), shape: const StadiumBorder()),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(
                duration: Motion.d(context, const Duration(milliseconds: 420)),
                width: 6,
                height: 6,
                decoration: BoxDecoration(shape: BoxShape.circle, color: i == stage ? K.onPrimary : (i < stage ? K.primaryStrong : const Color(0xFFA8A296))),
              ),
              const SizedBox(width: 6),
              Text(_labels[i],
                  style: KT.x.copyWith(fontSize: 12, fontWeight: i == stage ? FontWeight.w700 : FontWeight.w500, color: i == stage ? K.onPrimary : (i < stage ? K.primaryStrong : K.mutedFg))),
            ]),
          ),
        ],
      ]);
}

/// ورود پله‌ای محتوا وقتی صفحه فعال می‌شود
class _Stagger extends StatefulWidget {
  final bool active;
  final List<Widget> children;
  const _Stagger({required this.active, required this.children});
  @override
  State<_Stagger> createState() => _StaggerState();
}

class _StaggerState extends State<_Stagger> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didUpdateWidget(_Stagger old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      if (Motion.reduced(context)) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Column(children: [
          for (var i = 0; i < widget.children.length; i++)
            _wrap(i, widget.children[i]),
        ]),
      );

  Widget _wrap(int i, Widget w) {
    final t = Interval(0.12 * i, 0.6 + 0.12 * i, curve: Curves.easeOutCubic).transform(_c.value.clamp(0.0, 1.0));
    final child = Opacity(opacity: t, child: Transform.translate(offset: Offset(0, (1 - t) * 18), child: w));
    return w is Expanded ? Expanded(child: Opacity(opacity: t, child: Transform.translate(offset: Offset(0, (1 - t) * 18), child: w.child))) : child;
  }
}

class _BrandButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  const _BrandButton(this.label, this.onTap, {this.icon});

  @override
  Widget build(BuildContext context) => KTap(
        label: label,
        onTap: onTap,
        scale: 0.97,
        child: Container(
          height: 58,
          decoration: ShapeDecoration(
            color: K.primary,
            shape: const StadiumBorder(),
            shadows: [BoxShadow(color: K.primary.withOpacity(0.35), blurRadius: 28, offset: const Offset(0, 10), spreadRadius: -6)],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(label, style: KT.pb.copyWith(fontSize: 17, color: K.onPrimary)),
            if (icon != null) ...[const SizedBox(width: 10), Icon(icon, size: 20, color: K.onPrimary)],
          ]),
        ),
      );
}

class _DarkButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _DarkButton(this.label, this.onTap);

  @override
  Widget build(BuildContext context) => KTap(
        label: label,
        onTap: onTap,
        scale: 0.97,
        child: Container(
          height: 58,
          decoration: const ShapeDecoration(color: K.onPrimary, shape: StadiumBorder()),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(label, style: KT.pb.copyWith(fontSize: 17, color: K.cream)),
            const SizedBox(width: 10),
            const Icon(Ph.arrowLeft, size: 20, color: K.primary),
          ]),
        ),
      );
}

// ═════════════════════════ ۲ · سطح تجربه ═════════════════════════

class _Levels extends StatefulWidget {
  final bool active;
  final int value;
  final ValueChanged<int> onChanged;
  const _Levels({required this.active, required this.value, required this.onChanged});
  @override
  State<_Levels> createState() => _LevelsState();
}

class _LevelsState extends State<_Levels> with TickerProviderStateMixin {
  static const _data = [
    ('تازه‌کارم', 'گیاه‌های مقاوم و راحت', 'crassula-ovata', _green100, 220.0, 'برات توضیح‌های ساده و گیاه‌های کم‌توقع می‌ذارم'),
    ('یه کم بلدم', 'چندتا گیاه نگه داشتم', 'epipremnum-aureum', _green200, 260.0, 'یادآوری‌ها و نکته‌های کلیدی رو کامل می‌گم'),
    ('حرفه‌ای‌ام', 'هر گیاهی، حتی حساس‌ها', 'calathea', Color(0xFF88D295), 300.0, 'جزئیات دقیق مراقبت و برنامه‌ی کامل رو می‌بینی'),
  ];
  late final List<AnimationController> _c = [
    for (var i = 0; i < 3; i++) AnimationController.unbounded(vsync: this, value: i == widget.value ? 1 : 0),
  ];

  @override
  void didUpdateWidget(_Levels old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      for (var i = 0; i < 3; i++) {
        final target = i == widget.value ? 1.0 : 0.0;
        if (Motion.reduced(context)) {
          _c[i].value = target;
        } else {
          _c[i].springTo(target);
        }
      }
    }
  }

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(
        child: LayoutBuilder(builder: (context, box) {
          final k = ((box.maxHeight - 90) / 300).clamp(0.55, 1.0);
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _card(i, k)),
              ],
            ]),
          );
        }),
      ),
      const SizedBox(height: 14),
      AnimatedSwitcher(
        duration: Motion.d(context, const Duration(milliseconds: 320)),
        transitionBuilder: (w, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a), child: w)),
        child: Row(
          key: ValueKey(widget.value),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Ph.leaf, size: 16, color: K.primaryStrong),
            const SizedBox(width: 6),
            Text(_data[widget.value].$6, style: KT.sm.copyWith(color: K.primaryStrong, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      const SizedBox(height: 10),
    ]);
  }

  Widget _card(int i, double k) {
    final d = _data[i];
    return AnimatedBuilder(
      animation: _c[i],
      builder: (context, _) {
        final v = _c[i].value;
        final on = i == widget.value;
        return GestureDetector(
          onTap: () {
            if (widget.value != i) {
              HapticFeedback.selectionClick();
              widget.onChanged(i);
            }
          },
          child: Semantics(
            button: true,
            selected: on,
            label: '${d.$1}. ${d.$2}',
            child: Transform.translate(
              offset: Offset(0, -12 * v),
              child: SizedBox(
                height: d.$5 * k,
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: Color.lerp(d.$4, K.primary, v.clamp(0.0, 1.0)),
                        shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(26), side: BorderSide(color: K.onPrimary.withOpacity(v.clamp(0.0, 1.0)), width: 2.5)),
                        shadows: [BoxShadow(color: const Color(0xFF18391E).withOpacity(0.28 * v.clamp(0.0, 1.0)), blurRadius: 30, offset: const Offset(0, 16), spreadRadius: -8)],
                      ),
                    ),
                  ),
                  // گیاه از قاب بیرون می‌زند
                  Positioned(
                    left: -6,
                    right: -6,
                    top: -66 - 10 * v,
                    height: 150,
                    child: Transform.scale(scale: 1 + 0.1 * v, alignment: Alignment.bottomCenter, child: PlantFigure(d.$3, shadow: false)),
                  ),
                  Positioned(
                    left: 6,
                    right: 6,
                    bottom: 16,
                    child: Column(children: [
                      Text(d.$1, textAlign: TextAlign.center, style: KT.pb.copyWith(fontSize: 16, color: K.onPrimary)),
                      const SizedBox(height: 2),
                      Text(d.$2, textAlign: TextAlign.center, style: KT.x.copyWith(fontSize: 11, color: on ? K.primaryDeep : K.mutedFg, height: 1.4)),
                    ]),
                  ),
                  Positioned(
                    right: 10,
                    bottom: 76,
                    child: Opacity(
                      opacity: v.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: v.clamp(0.0, 1.3),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(color: K.onPrimary, shape: BoxShape.circle),
                          child: const Icon(Ph.check, size: 16, color: K.primary),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ═════════════════════════ ۳ · جهت پنجره ═════════════════════════

class _Compass extends StatefulWidget {
  final bool active;
  final int value;
  final ValueChanged<int> onChanged;
  const _Compass({required this.active, required this.value, required this.onChanged});
  @override
  State<_Compass> createState() => _CompassState();
}

class _CompassState extends State<_Compass> with TickerProviderStateMixin {
  // زاویه‌ی هر جهت روی صفحه (شمال بالا): ۰ جنوب، ۱ شمال، ۲ غرب، ۳ شرق
  static const _angles = [math.pi / 2, -math.pi / 2, math.pi, 0.0];
  static const _labels = ['جنوب', 'شمال', 'غرب', 'شرق'];
  static const _light = [1.0, 0.32, 0.62, 0.7];
  static const _info = [
    ('جنوبی · پرنورترین جهت', 'آفتاب مستقیم در بیشتر ساعت‌های روز'),
    ('شمالی · نور ملایم و یکنواخت', 'بدون آفتاب مستقیم؛ مناسب گیاه‌های کم‌نورپسند'),
    ('غربی · آفتاب داغ عصر', 'گیاه‌های حساس رو کمی دورتر از شیشه بذار'),
    ('شرقی · آفتاب ملایم صبح', 'نور خوب و کم‌خطر برای بیشتر گیاه‌ها'),
  ];
  late final _a = AnimationController.unbounded(vsync: this, value: _angles[widget.value]);
  late final _glow = AnimationController.unbounded(vsync: this, value: _light[widget.value]);
  late final _amb = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
  bool _drag = false;

  @override
  void didUpdateWidget(_Compass old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !_drag) _settle(widget.value);
  }

  void _settle(int v) {
    var target = _angles[v];
    // کوتاه‌ترین مسیر چرخش
    while (target - _a.value > math.pi) {
      target -= 2 * math.pi;
    }
    while (_a.value - target > math.pi) {
      target += 2 * math.pi;
    }
    if (Motion.reduced(context)) {
      _a.value = target;
      _glow.value = _light[v];
    } else {
      _a.springTo(target, spring: _springSoft);
      _glow.springTo(_light[v], spring: _springFirm);
    }
  }

  int _nearest(double ang) {
    var best = 0;
    var bd = 99.0;
    for (var i = 0; i < 4; i++) {
      var d = (ang - _angles[i]) % (2 * math.pi);
      if (d > math.pi) d = 2 * math.pi - d;
      if (d.abs() < bd) {
        bd = d.abs();
        best = i;
      }
    }
    return best;
  }

  void _pan(Offset local, double size) {
    final c = Offset(size / 2, size / 2);
    final ang = math.atan2(local.dy - c.dy, local.dx - c.dx);
    _a.value = ang;
    final n = _nearest(ang);
    _glow.value = _light[n];
    if (n != widget.value) {
      HapticFeedback.selectionClick();
      widget.onChanged(n);
    }
  }

  @override
  void dispose() {
    _a.dispose();
    _glow.dispose();
    _amb.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(
        child: LayoutBuilder(builder: (context, box) {
          final size = math.min(box.maxWidth - 40, box.maxHeight - 8).clamp(200.0, 330.0);
          return Center(
            child: SizedBox(
              width: size,
              height: size,
              child: GestureDetector(
                onPanStart: (d) {
                  _drag = true;
                  _a.stop();
                  _pan(d.localPosition, size);
                },
                onPanUpdate: (d) => _pan(d.localPosition, size),
                onPanEnd: (_) {
                  _drag = false;
                  _settle(widget.value);
                },
                child: AnimatedBuilder(
                  animation: Listenable.merge([_a, _glow, _amb]),
                  builder: (context, _) {
                    final ang = _a.value;
                    final r = size / 2;
                    final c = Offset(r, r);
                    final winR = r * 0.86;
                    final sunR = r * 1.06;
                    final sunPos = c + Offset(math.cos(ang), math.sin(ang)) * sunR;
                    final breathe = 1 + 0.04 * math.sin(_amb.value * 2 * math.pi);
                    // گیاه کمی به سمت نور خم می‌شود (نورگرایی)
                    final lean = 0.07 * math.cos(ang) * _glow.value;
                    return Stack(clipBehavior: Clip.none, children: [
                      Positioned.fill(child: CustomPaint(painter: _RoomPainter(ang, _glow.value, winR))),
                      Positioned(
                        left: c.dx - r * 0.34,
                        top: c.dy - r * 0.5,
                        width: r * 0.68,
                        height: r * 0.86,
                        child: Transform.rotate(angle: lean, alignment: Alignment.bottomCenter, child: const PlantFigure('monstera-deliciosa', shadow: false)),
                      ),
                      // خورشید پشت پنجره
                      Positioned(
                        left: sunPos.dx - 22 * breathe,
                        top: sunPos.dy - 22 * breathe,
                        width: 44 * breathe,
                        height: 44 * breathe,
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color.lerp(const Color(0xFFE9E3D6), _sunGold, _glow.value.clamp(0.0, 1.0)),
                              boxShadow: [BoxShadow(color: _sunGold.withOpacity(0.55 * _glow.value.clamp(0.0, 1.0)), blurRadius: 24, spreadRadius: 3)],
                            ),
                          ),
                        ),
                      ),
                      for (var i = 0; i < 4; i++) _pill(i, c, r),
                    ]);
                  },
                ),
              ),
            ),
          );
        }),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
        child: AnimatedSwitcher(
          duration: Motion.d(context, const Duration(milliseconds: 280)),
          transitionBuilder: (w, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(a), child: w)),
          child: Container(
            key: ValueKey(widget.value),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: ShapeDecoration(color: K.sunSubtle, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
            child: Row(children: [
              const Icon(Ph.sun, size: 26, color: K.sun),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_info[widget.value].$1, style: KT.pb.copyWith(fontSize: 15)),
                  Text(_info[widget.value].$2, style: KT.x.copyWith(color: K.sun)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    ]);
  }

  Widget _pill(int i, Offset c, double r) {
    final on = i == widget.value;
    final p = c + Offset(math.cos(_angles[i]), math.sin(_angles[i])) * (r * 1.0);
    return Positioned(
      left: p.dx - 34,
      top: p.dy - 18,
      width: 68,
      height: 36,
      child: GestureDetector(
        onTap: () {
          if (!on) {
            HapticFeedback.selectionClick();
            widget.onChanged(i);
          }
        },
        child: Semantics(
          button: true,
          selected: on,
          label: _labels[i],
          child: AnimatedContainer(
            duration: Motion.d(context, const Duration(milliseconds: 240)),
            curve: Curves.easeOutCubic,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: on ? K.primary : Colors.white,
              shape: StadiumBorder(side: BorderSide(color: on ? K.primary : K.border)),
              shadows: on ? [BoxShadow(color: K.primary.withOpacity(0.35), blurRadius: 14, offset: const Offset(0, 6), spreadRadius: -4)] : null,
            ),
            child: Text(_labels[i], style: KT.sb.copyWith(fontSize: 14, color: on ? K.onPrimary : K.fgAlt)),
          ),
        ),
      ),
    );
  }
}

class _RoomPainter extends CustomPainter {
  final double ang, light, winR;
  _RoomPainter(this.ang, this.light, this.winR);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    // کف اتاق
    canvas.drawCircle(c, r * 0.88, Paint()..color = Colors.white);
    canvas.drawCircle(
        c,
        r * 0.88,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = K.border);
    // درجه‌های دور
    final tick = Paint()
      ..color = const Color(0xFFD3CCBD)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 72; i++) {
      final a = i * math.pi / 36;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * (r * 0.93), c + d * (r * (i % 6 == 0 ? 0.99 : 0.96)), tick);
    }
    // نور پنجره به سمت مرکز
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(ang - math.pi / 2);
    final beam = Path()
      ..moveTo(-r * 0.5, winR)
      ..lineTo(r * 0.5, winR)
      ..lineTo(r * 0.22, -r * 0.05)
      ..lineTo(-r * 0.22, -r * 0.05)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [_sunGold.withOpacity(0.75 * light), _sunGold.withOpacity(0)],
        ).createShader(Rect.fromLTRB(-r, -r * 0.05, r, winR)),
    );
    // پنجره
    final win = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, winR), width: r * 0.9, height: 14), const Radius.circular(7));
    canvas.drawRRect(win, Paint()..color = K.onPrimary);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, winR), width: r * 0.8, height: 4), const Radius.circular(2)), Paint()..color = const Color(0xFF7FB9E6));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RoomPainter o) => o.ang != ang || o.light != light;
}

// ═════════════════════════ ۴ · ساعت یادآوری ═════════════════════════

class _DayArc extends StatefulWidget {
  final bool active;
  final int minutes;
  final ValueChanged<int> onChanged;
  const _DayArc({required this.active, required this.minutes, required this.onChanged});
  @override
  State<_DayArc> createState() => _DayArcState();
}

class _DayArcState extends State<_DayArc> with TickerProviderStateMixin {
  static const _start = 6 * 60, _end = 22 * 60;
  static const _presets = [('صبح', 8 * 60 + 30), ('ظهر', 12 * 60 + 30), ('عصر', 17 * 60 + 30), ('شب', 20 * 60 + 30)];
  late final _f = AnimationController.unbounded(vsync: this, value: _frac(widget.minutes));
  late final _note = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  static double _frac(int m) => (m - _start) / (_end - _start);

  @override
  void didUpdateWidget(_DayArc old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      if (Motion.reduced(context)) {
        _note.value = 1;
      } else {
        _note.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _f.dispose();
    _note.dispose();
    super.dispose();
  }

  void _setFrac(double f, {bool snap = true}) {
    f = f.clamp(0.0, 1.0);
    _f.value = f;
    var m = (_start + f * (_end - _start)).round();
    if (snap) m = (m / 15).round() * 15;
    if (m != widget.minutes) {
      if (m ~/ 60 != widget.minutes ~/ 60) HapticFeedback.selectionClick();
      widget.onChanged(m);
    }
  }

  void _toPreset(int m) {
    HapticFeedback.selectionClick();
    widget.onChanged(m);
    if (Motion.reduced(context)) {
      _f.value = _frac(m);
    } else {
      _f.springTo(_frac(m));
    }
  }

  static String _period(int m) {
    final h = m ~/ 60;
    if (h < 11) return 'صبح';
    if (h < 14) return 'ظهر';
    if (h < 19) return 'عصر';
    return 'شب';
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.minutes;
    final timeText = '${fa(m ~/ 60)}:${toFa((m % 60).toString().padLeft(2, '0'))}';
    return Column(children: [
      Expanded(
        child: LayoutBuilder(builder: (context, box) {
          final w = math.min(box.maxWidth - 40, 330.0);
          final h = w / 2 + 34;
          return Center(
            child: SizedBox(
              width: w,
              height: h + 60,
              child: GestureDetector(
                onPanStart: (d) => _f.stop(),
                onPanUpdate: (d) {
                  final c = Offset(w / 2, h - 10);
                  final v = d.localPosition - c;
                  var a = math.atan2(-v.dy, v.dx); // ۰ راست (طلوع) تا π چپ (شب)
                  if (a < 0) a = v.dx > 0 ? 0 : math.pi;
                  _setFrac(a / math.pi);
                },
                onPanEnd: (_) => _f.springTo(_frac(widget.minutes), spring: _springFirm),
                child: AnimatedBuilder(
                  animation: _f,
                  builder: (context, _) {
                    final f = _f.value.clamp(0.0, 1.0);
                    final rr = w / 2 - 15;
                    final c = Offset(w / 2, h - 10);
                    final a = math.pi * f;
                    final k = c + Offset(math.cos(a) * rr, -math.sin(a) * rr);
                    final night = ((f - 0.72) / 0.28).clamp(0.0, 1.0);
                    final knob = Color.lerp(_sunGold, const Color(0xFF2B3A5A), night)!;
                    return Stack(clipBehavior: Clip.none, children: [
                      Positioned.fill(child: CustomPaint(painter: _ArcPainter(f, c, rr, night))),
                      Positioned(
                        left: 0,
                        right: 0,
                        top: c.dy - rr * 0.62,
                        child: Column(children: [
                          Text(timeText, textDirection: TextDirection.ltr, style: KT.display.copyWith(fontSize: 56, height: 1.1, color: K.onPrimary)),
                          AnimatedSwitcher(
                            duration: Motion.d(context, const Duration(milliseconds: 200)),
                            child: Text('${_period(m)} · هر روز', key: ValueKey(_period(m)), style: KT.sm.copyWith(color: K.primaryStrong, fontWeight: FontWeight.w500)),
                          ),
                        ]),
                      ),
                      Positioned(right: 0, top: c.dy + 12, child: Text('طلوع', style: KT.x.copyWith(color: K.sun))),
                      Positioned(left: 4, top: c.dy + 12, child: Text('شب', style: KT.x.copyWith(color: K.primaryDeep))),
                      Positioned(
                        left: k.dx - 24,
                        top: k.dy - 24,
                        width: 48,
                        height: 48,
                        child: Semantics(
                          slider: true,
                          label: 'ساعت یادآوری',
                          value: timeText,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: knob,
                              border: Border.all(color: Colors.white, width: 5),
                              boxShadow: [BoxShadow(color: knob.withOpacity(0.55), blurRadius: 20, offset: const Offset(0, 6))],
                            ),
                          ),
                        ),
                      ),
                    ]);
                  },
                ),
              ),
            ),
          );
        }),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final p in _presets) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: KTap(
                label: p.$1,
                onTap: () => _toPreset(p.$2),
                child: AnimatedContainer(
                  duration: Motion.d(context, const Duration(milliseconds: 220)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: ShapeDecoration(
                    color: _period(m) == p.$1 ? K.onPrimary : Colors.white,
                    shape: StadiumBorder(side: BorderSide(color: _period(m) == p.$1 ? K.onPrimary : K.border)),
                  ),
                  child: Text(p.$1, style: KT.sb.copyWith(fontSize: 14, color: _period(m) == p.$1 ? K.cream : K.fgAlt)),
                ),
              ),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 16),
      // پیش‌نمایش اعلان
      AnimatedBuilder(
        animation: _note,
        builder: (context, child) {
          final t = Interval(0.3, 1, curve: const _SpringCurve(damp: 7, freq: 8)).transform(_note.value);
          return Opacity(opacity: t.clamp(0.0, 1.0), child: Transform.translate(offset: Offset(0, (1 - t) * -30), child: child));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            decoration: ShapeDecoration(
              color: Colors.white.withOpacity(0.92),
              shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24)),
              shadows: const [BoxShadow(color: Color(0x1F12241A), blurRadius: 30, offset: Offset(0, 12), spreadRadius: -8)],
            ),
            child: Row(children: [
              Container(width: 20, height: 20, decoration: ShapeDecoration(color: K.primary, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(6)))),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('بَرگا', style: KT.xb.copyWith(color: K.fg)),
                    const SizedBox(width: 6),
                    Text(timeText, textDirection: TextDirection.ltr, style: KT.x.copyWith(fontSize: 11, color: K.mutedFg)),
                  ]),
                  Text('امروز نوبت آب مونستراست', style: KT.sb.copyWith(fontSize: 14)),
                  Text('اول خاکش رو لمس کن؛ اگه خشک بود آبش بده', style: KT.x.copyWith(color: K.fgAlt)),
                ]),
              ),
              const SizedBox(width: 8),
              const SizedBox(width: 44, height: 54, child: PlantFigure('monstera-deliciosa', shadow: false)),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 12),
    ]);
  }
}

class _ArcPainter extends CustomPainter {
  final double f, night;
  final Offset c;
  final double r;
  _ArcPainter(this.f, this.c, this.r, this.night);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: c, radius: r);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..color = K.border;
    canvas.drawArc(rect, math.pi, math.pi, false, track);
    // نقطه‌های ساعت
    for (var i = 1; i < 16; i++) {
      final a = math.pi * i / 16;
      canvas.drawCircle(c + Offset(math.cos(a) * (r - 22), -math.sin(a) * (r - 22)), i % 4 == 0 ? 2.4 : 1.4, Paint()..color = const Color(0xFFA8A296));
    }
    if (f <= 0) return;
    final prog = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: math.pi,
        endAngle: 2 * math.pi,
        colors: [Color.lerp(K.primary, const Color(0xFF2B3A5A), night)!, K.primary, _sunGold],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);
    // از طلوع (راست) تا ساعت انتخابی
    canvas.drawArc(rect, 2 * math.pi, -math.pi * f, false, prog);
  }

  @override
  bool shouldRepaint(_ArcPainter o) => o.f != f || o.night != night;
}

// ═════════════════════════ ۵ · اولین گیاه ═════════════════════════

class _FirstPlant extends StatefulWidget {
  final bool active, busy;
  final VoidCallback onBack, onScan, onLibrary, onLater;
  const _FirstPlant({required this.active, required this.busy, required this.onBack, required this.onScan, required this.onLibrary, required this.onLater});
  @override
  State<_FirstPlant> createState() => _FirstPlantState();
}

class _FirstPlantState extends State<_FirstPlant> with TickerProviderStateMixin {
  late final _scan = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didUpdateWidget(_FirstPlant old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      if (Motion.reduced(context)) {
        _intro.value = 1;
      } else {
        _intro.forward(from: 0);
        _scan.repeat(reverse: true);
      }
    } else if (!widget.active && old.active) {
      _scan.stop();
    }
  }

  @override
  void dispose() {
    _scan.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    return ColoredBox(
      color: K.nightDeep,
      child: Column(children: [
        SizedBox(height: top + 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            KTap(
              label: 'قبلی',
              onTap: widget.onBack,
              child: Container(
                width: 44,
                height: 44,
                decoration: ShapeDecoration(color: Colors.white.withOpacity(0.08), shape: CircleBorder(side: BorderSide(color: Colors.white.withOpacity(0.14)))),
                child: Transform.flip(flipX: true, child: const Icon(Ph.caretLeft, size: 20, color: K.cream)),
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: const ShapeDecoration(color: K.primaryDeep, shape: StadiumBorder()),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Ph.check, size: 14, color: K.primary),
                const SizedBox(width: 6),
                Text('باغچه‌ت آماده‌ست', style: KT.x.copyWith(fontSize: 12, color: _green200, fontWeight: FontWeight.w500)),
              ]),
            ),
          ]),
        ),
        Expanded(
          child: AnimatedBuilder(
            animation: Listenable.merge([_scan, _intro]),
            builder: (context, _) {
              final ins = Interval(0, 0.55, curve: const _SpringCurve(damp: 7, freq: 6)).transform(_intro.value);
              final tag = Interval(0.45, 1, curve: const _SpringCurve(damp: 6, freq: 10)).transform(_intro.value);
              final s = Curves.easeInOut.transform(_scan.value);
              return Center(
                child: FittedBox(
                  child: SizedBox(
                    width: 390,
                    height: 380,
                    child: Stack(clipBehavior: Clip.none, children: [
                      Positioned(
                        left: 5,
                        top: 0,
                        width: 380,
                        height: 380,
                        child: Container(decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: K.primary.withOpacity(0.3), blurRadius: 90, spreadRadius: 10)])),
                      ),
                      Positioned(
                        left: 50,
                        top: 24,
                        width: 290,
                        height: 330,
                        child: Transform.scale(
                          scale: 0.9 + 0.1 * ins,
                          child: Opacity(
                            opacity: ins.clamp(0.0, 1.0),
                            child: Stack(clipBehavior: Clip.none, children: [
                              Positioned.fill(
                                child: DecoratedBox(decoration: ShapeDecoration(color: K.primaryDeep.withOpacity(0.55), shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(40)))),
                              ),
                              Positioned.fill(child: CustomPaint(painter: _Corners(_scan.value))),
                              const Positioned(left: 29, top: 8, width: 232, height: 290, child: PlantFigure('monstera-deliciosa', shadow: false)),
                              Positioned(
                                left: 20,
                                right: 20,
                                top: 30 + 250 * s,
                                height: 60,
                                child: IgnorePointer(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: _scan.status == AnimationStatus.reverse ? Alignment.bottomCenter : Alignment.topCenter,
                                        end: _scan.status == AnimationStatus.reverse ? Alignment.topCenter : Alignment.bottomCenter,
                                        colors: [const Color(0x0088D295), const Color(0x8C88D295)],
                                      ),
                                      border: Border(
                                        bottom: _scan.status == AnimationStatus.reverse ? BorderSide.none : const BorderSide(color: _green200, width: 3),
                                        top: _scan.status == AnimationStatus.reverse ? const BorderSide(color: _green200, width: 3) : BorderSide.none,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      ),
                      // برچسب نتیجه که «می‌چسبد»
                      Positioned(
                        left: 28,
                        top: 288,
                        child: Opacity(
                          opacity: tag.clamp(0.0, 1.0),
                          child: Transform.rotate(
                            angle: -0.052 * tag,
                            child: Transform.scale(
                              scale: 1.25 - 0.25 * tag,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: ShapeDecoration(
                                  color: K.cream,
                                  shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(16)),
                                  shadows: const [BoxShadow(color: Color(0x40000000), blurRadius: 24, offset: Offset(0, 10), spreadRadius: -6)],
                                ),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                    Text('مونسترا', style: KT.pb.copyWith(fontSize: 15)),
                                    Text('Monstera deliciosa', textDirection: TextDirection.ltr, style: KT.x.copyWith(fontSize: 11, color: K.mutedFg)),
                                  ]),
                                  const SizedBox(width: 8),
                                  const Icon(Ph.scan, size: 18, color: K.primaryStrong),
                                ]),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24, 4, 24, 6 + (bottom > 0 ? bottom : 10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('اولین گیاهت رو\nبه بَرگا نشون بده', style: KT.title.copyWith(fontSize: 30, height: 1.4, color: K.cream, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('دوربین رو بگیر سمتش؛ چند ثانیه‌ای اسمش و برنامه‌ی مراقبتش آماده‌ست.', style: KT.sm.copyWith(color: K.cream.withOpacity(0.72), height: 1.6)),
            const SizedBox(height: 16),
            _BrandButton('باز کردن دوربین', widget.busy ? null : widget.onScan, icon: Ph.camera),
            const SizedBox(height: 10),
            KTap(
              label: 'از دانشنامه انتخاب کن',
              onTap: widget.busy ? null : widget.onLibrary,
              scale: 0.97,
              child: Container(
                height: 54,
                alignment: Alignment.center,
                decoration: ShapeDecoration(shape: StadiumBorder(side: BorderSide(color: K.cream.withOpacity(0.25), width: 1.5))),
                child: Text('از دانشنامه انتخاب کن', style: KT.pb.copyWith(fontSize: 16, color: K.cream)),
              ),
            ),
            KTap(
              label: 'فعلاً بدون گیاه وارد شو',
              onTap: widget.busy ? null : widget.onLater,
              child: SizedBox(height: 44, child: Center(child: Text('فعلاً بدون گیاه وارد شو', style: KT.sm.copyWith(color: K.cream.withOpacity(0.6))))),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Corners extends CustomPainter {
  final double t;
  _Corners(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = K.primary;
    final inset = 2.5 + 2 * math.sin(t * math.pi); // نفس کشیدن آرام قاب
    final w = size.width, h = size.height;
    const l = 58.0, r = 38.0;
    final i = inset;
    canvas.drawPath(Path()..moveTo(i, l)..lineTo(i, r)..arcToPoint(Offset(r, i), radius: const Radius.circular(r - 2.5))..lineTo(l, i), p);
    canvas.drawPath(Path()..moveTo(w - l, i)..lineTo(w - r, i)..arcToPoint(Offset(w - i, r), radius: const Radius.circular(r - 2.5))..lineTo(w - i, l), p);
    canvas.drawPath(Path()..moveTo(w - i, h - l)..lineTo(w - i, h - r)..arcToPoint(Offset(w - r, h - i), radius: const Radius.circular(r - 2.5))..lineTo(w - l, h - i), p);
    canvas.drawPath(Path()..moveTo(l, h - i)..lineTo(r, h - i)..arcToPoint(Offset(i, h - r), radius: const Radius.circular(r - 2.5))..lineTo(i, h - l), p);
  }

  @override
  bool shouldRepaint(_Corners o) => o.t != t;
}
