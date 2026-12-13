import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/app.dart';
import '../routes.dart';
import '../ui/art.dart';
import '../ui/kit.dart';
import '../ui/ph.dart';
import '../ui/theme.dart';
import '../util/fa.dart';
import 'scan.dart';
import 'shell.dart';

/// آشنایی — طرح «01c Onboarding · تصویرسازی» فیگما.
/// تصویرسازی‌ها بدون قاب، همه‌چیز بدون اسکرول در یک صفحه.
/// حس حرکت «دوستانه»: فنرهای نرم با یک پرش کوچک، تصویرهای زنده و واکنش به هر انتخاب.
/// همه‌ی حرکت‌ها قابل قطع‌اند و با «کاهش حرکت» سیستم خاموش می‌شوند.

const _soft = SpringDescription(mass: 1, stiffness: 210, damping: 21); // کمی جهش
const _dotOff = Color(0xFF88D295);

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int page = 0;
  int level = 1; // ۰ تازه‌کار، ۱ یه کم بلد، ۲ حرفه‌ای
  int window = 0; // ۰ جنوبی، ۱ شمالی، ۲ غربی، ۳ شرقی، -۱ نمی‌دونم
  int minutes = 8 * 60 + 30; // ساعت یادآوری (دقیقه از نیمه‌شب)
  int react = 0;
  bool finishing = false;

  void _go(int p) {
    _pc.animateToPage(p, duration: Motion.d(context, const Duration(milliseconds: 620)), curve: Curves.easeInOutCubicEmphasized);
  }

  void _next() {
    HapticFeedback.lightImpact();
    page < 4 ? _go(page + 1) : _finish();
  }

  void _back() {
    HapticFeedback.selectionClick();
    if (page > 0) _go(page - 1);
  }

  void _poke() => setState(() => react++);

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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: page == 0,
        onPopInvokedWithResult: (did, _) {
          if (!did && page > 0) _go(page - 1);
        },
        child: Scaffold(
          backgroundColor: K.bg,
          body: SafeArea(
            child: Column(children: [
              // نوار بالا: «رد شدن» (راست) و نقطه‌های پیشرفت مایع (چپ)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: SizedBox(
                  height: 32,
                  child: Row(children: [
                    AnimatedOpacity(
                      duration: Motion.medium,
                      opacity: page >= 1 && page <= 3 ? 1 : 0,
                      child: IgnorePointer(
                        ignoring: !(page >= 1 && page <= 3),
                        child: KTap(
                          label: 'رد شدن',
                          onTap: () => _go(4),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text('رد شدن', style: KT.sm.copyWith(color: K.mutedFg)),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    _Dots(page: page),
                  ]),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pc,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (p) => setState(() => page = p),
                  children: [
                    _Welcome(
                      active: page == 0,
                      react: react,
                      onPoke: _poke,
                      onStart: _next,
                      onLogin: () async {
                        final ok = await openLogin(context);
                        if (ok == true) _next();
                      },
                    ),
                    _Step(
                      active: page == 1,
                      art: 'ob_experience',
                      react: react,
                      title: 'چقدر با گیاه‌ها رفیقی؟',
                      sub: 'توضیح‌ها رو به اندازه‌ی تجربه‌ت تنظیم می‌کنم.',
                      onBack: _back,
                      cta: 'ادامه',
                      onCta: _next,
                      child: _Levels(
                        active: page == 1,
                        value: level,
                        onChanged: (v) {
                          setState(() => level = v);
                          _poke();
                        },
                      ),
                    ),
                    _Step(
                      active: page == 2,
                      art: 'ob_light',
                      react: react,
                      title: 'پنجره‌ی خونه‌ت رو به کجاست؟',
                      sub: 'نور مهم‌ترین چیزیه که گیاه از خونه‌ت می‌گیره.',
                      onBack: _back,
                      cta: 'ادامه',
                      onCta: _next,
                      child: _Windows(
                        active: page == 2,
                        value: window,
                        onChanged: (v) {
                          setState(() => window = v);
                          _poke();
                        },
                        onUnsure: () {
                          setState(() => window = -1);
                          _next();
                        },
                      ),
                    ),
                    _Step(
                      active: page == 3,
                      art: 'ob_reminders',
                      react: react,
                      title: 'کِی یادت بندازم؟',
                      sub: 'هر روز همین ساعت، کارهای گیاه‌هات رو خبرت می‌کنم.',
                      onBack: _back,
                      cta: 'یادم بنداز',
                      onCta: () => _remind(true),
                      link: 'بدون یادآور',
                      onLink: () => _remind(false),
                      child: _TimePicker(
                        active: page == 3,
                        minutes: minutes,
                        onChanged: (v) => setState(() => minutes = v),
                        onPreset: _poke,
                      ),
                    ),
                    _FirstPlant(
                      active: page == 4,
                      react: react,
                      busy: finishing,
                      onBack: _back,
                      onScan: () => _finish(scan: true),
                      onLibrary: () => _finish(library: true),
                      onLater: () => _finish(),
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ─── نقطه‌های پیشرفت «مایع»: نقطه‌ی فعال کش میاد و با فنر به بعدی می‌ره ───
class _Dots extends StatelessWidget {
  final int page;
  const _Dots({required this.page});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'مرحله‌ی ${fa(page + 1)} از ۵',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 5; i++)
            AnimatedContainer(
              duration: Motion.d(context, const Duration(milliseconds: 520)),
              curve: const FriendlySpring(),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == page ? 26 : 8,
              height: 8,
              decoration: ShapeDecoration(
                color: i == page ? K.primary : (i < page ? K.primary.withOpacity(0.55) : _dotOff),
                shape: const StadiumBorder(),
              ),
            ),
        ]),
      );
}

// ═════════════════════════ ۱ · خوش‌آمد ═════════════════════════
class _Welcome extends StatelessWidget {
  final bool active;
  final int react;
  final VoidCallback onStart, onLogin, onPoke;
  const _Welcome({required this.active, required this.react, required this.onStart, required this.onLogin, required this.onPoke});

  @override
  Widget build(BuildContext context) {
    const feats = [
      ('شناسایی با دوربین', Ph.camera, K.secondary, K.onSecondary),
      ('یادآور آب', Ph.drop, K.waterSubtle, K.water),
      ('نورسنج', Ph.sun, K.sunSubtle, K.sun),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onPoke();
            },
            child: Art('ob_welcome', play: active, react: react, label: 'باغبانی کنار قفسه‌ی گیاه‌ها دست تکون می‌ده'),
          ),
        ),
        const SizedBox(height: 22),
        Rise(play: active, delayMs: 200, child: Text('سلام! من بَرگام', style: KT.title.copyWith(fontSize: 30))),
        const SizedBox(height: 6),
        Rise(
          play: active,
          delayMs: 280,
          child: Text('دستیار گیاه‌هات: می‌شناسمشون، به‌موقع یادت می‌ندازم و کمک می‌کنم سبز بمونن.',
              style: KT.s.copyWith(color: K.mutedFg, height: 1.75)),
        ),
        const SizedBox(height: 18),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < feats.length; i++)
            _Pop(
              play: active,
              delayMs: 420 + i * 90,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: ShapeDecoration(color: feats[i].$3, shape: const StadiumBorder()),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(feats[i].$2, size: 16, color: feats[i].$4),
                  const SizedBox(width: 6),
                  Text(feats[i].$1, style: KT.xb.copyWith(color: feats[i].$4)),
                ]),
              ),
            ),
        ]),
        const SizedBox(height: 26),
        Rise(play: active, delayMs: 520, child: _Breathe(play: active, child: PillButton('شروع کنیم', onStart, icon: Ph.arrowLeft))),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: onLogin,
            child: Text('قبلاً حساب ساختم · ورود', style: KT.sm.copyWith(color: K.mutedFg)),
          ),
        ),
      ]),
    );
  }
}

// ═════════════════════════ قاب مشترک سؤال‌ها ═════════════════════════
class _Step extends StatelessWidget {
  final bool active;
  final String art, title, sub, cta;
  final int react;
  final VoidCallback onBack, onCta;
  final String? link;
  final VoidCallback? onLink;
  final Widget child;
  const _Step({
    required this.active,
    required this.art,
    required this.react,
    required this.title,
    required this.sub,
    required this.onBack,
    required this.cta,
    required this.onCta,
    required this.child,
    this.link,
    this.onLink,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: Art(art, play: active, react: react)),
          const SizedBox(height: 18),
          Rise(play: active, delayMs: 160, child: Text(title, style: KT.title.copyWith(fontSize: 26))),
          const SizedBox(height: 2),
          Rise(play: active, delayMs: 230, child: Text(sub, style: KT.s.copyWith(color: K.mutedFg))),
          const SizedBox(height: 16),
          child,
          const SizedBox(height: 20),
          Rise(
            play: active,
            delayMs: 420,
            child: Row(children: [
              CircleBtn(Ph.arrowRight, 'قبلی', onBack, size: 56),
              const SizedBox(width: 10),
              Expanded(child: PillButton(cta, onCta, icon: Ph.arrowLeft)),
            ]),
          ),
          if (link != null)
            Center(
              child: TextButton(onPressed: onLink, child: Text(link!, style: KT.sm.copyWith(color: K.mutedFg))),
            )
          else
            const SizedBox(height: 8),
        ]),
      );
}

// ═════════════════════════ ۲ · تجربه: هایلایت مایع بین گزینه‌ها ═════════════════════════
class _Levels extends StatefulWidget {
  final bool active;
  final int value;
  final ValueChanged<int> onChanged;
  const _Levels({required this.active, required this.value, required this.onChanged});

  @override
  State<_Levels> createState() => _LevelsState();
}

class _LevelsState extends State<_Levels> with SingleTickerProviderStateMixin {
  static const _items = [
    ('تازه‌کارم', 'یکی دوتا گیاه دارم'),
    ('یه کم بلدم', 'اصول رو می‌دونم، یادآوری لازم دارم'),
    ('حرفه‌ای‌ام', 'جزئیات کامل و دقیق می‌خوام'),
  ];
  static const _h = 62.0, _gap = 10.0;
  late final AnimationController _pos = AnimationController.unbounded(vsync: this, value: widget.value.toDouble());

  @override
  void didUpdateWidget(_Levels old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      if (Motion.reduced(context)) {
        _pos.value = widget.value.toDouble();
      } else {
        _pos.animateWith(SpringSimulation(_soft, _pos.value, widget.value.toDouble(), _pos.velocity));
      }
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _h * 3 + _gap * 2,
      child: Stack(children: [
        // کارت‌ها
        for (var i = 0; i < 3; i++)
          Positioned(
            top: i * (_h + _gap),
            left: 0,
            right: 0,
            height: _h,
            child: Rise(
              play: widget.active,
              delayMs: 280 + i * 60,
              child: Container(decoration: ShapeDecoration(color: Colors.white, shape: kShape(20, side: K.border))),
            ),
          ),
        // هایلایت سُرخورنده
        AnimatedBuilder(
          animation: _pos,
          builder: (context, _) {
            final v = _pos.value;
            final stretch = (_pos.velocity.abs() / 40).clamp(0.0, 10.0);
            return Positioned(
              top: v * (_h + _gap) - stretch / 2,
              left: 0,
              right: 0,
              height: _h + stretch,
              child: IgnorePointer(
                child: Container(
                  decoration: ShapeDecoration(
                    color: const Color(0xFFEEF8EF),
                    shape: kShape(20, side: K.primary, width: 2),
                  ),
                ),
              ),
            );
          },
        ),
        for (var i = 0; i < 3; i++)
          Positioned(
            top: i * (_h + _gap),
            left: 0,
            right: 0,
            height: _h,
            child: Rise(
              play: widget.active,
              delayMs: 280 + i * 60,
              child: KTap(
                label: _items[i].$1,
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onChanged(i);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(children: [
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_items[i].$1, style: KT.sb.copyWith(fontSize: 15, height: 1.3)),
                        Text(_items[i].$2, style: KT.x.copyWith(color: K.mutedFg)),
                      ]),
                    ),
                    _Radio(on: widget.value == i),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _Radio extends StatelessWidget {
  final bool on;
  const _Radio({required this.on});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: Motion.d(context, const Duration(milliseconds: 420)),
        curve: const FriendlySpring(),
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? K.primary : Colors.transparent,
          border: Border.all(color: on ? K.primary : const Color(0xFFC9C4B8), width: 2),
        ),
        child: AnimatedScale(
          duration: Motion.d(context, const Duration(milliseconds: 420)),
          curve: const FriendlySpring(),
          scale: on ? 1 : 0,
          child: const Icon(Ph.check, size: 14, color: Colors.white),
        ),
      );
}

// ═════════════════════════ ۳ · جهت پنجره ═════════════════════════
class _Windows extends StatelessWidget {
  final bool active;
  final int value;
  final ValueChanged<int> onChanged;
  final VoidCallback onUnsure;
  const _Windows({required this.active, required this.value, required this.onChanged, required this.onUnsure});

  @override
  Widget build(BuildContext context) {
    // ترتیب نمایش (راست‌به‌چپ): شرقی، جنوبی / شمالی، غربی
    const grid = [
      [(3, 'شرقی', 'آفتاب ملایم صبح'), (0, 'جنوبی', 'پرنورترین')],
      [(1, 'شمالی', 'نور ملایم'), (2, 'غربی', 'آفتاب داغ عصر')],
    ];
    var k = 0;
    return Column(children: [
      for (final row in grid) ...[
        if (row != grid.first) const SizedBox(height: 10),
        Row(children: [
          for (final cell in row) ...[
            if (cell != row.first) const SizedBox(width: 10),
            Expanded(
              child: Rise(
                play: active,
                delayMs: 280 + 50 * k++,
                child: _Tile(
                  title: cell.$2,
                  sub: cell.$3,
                  on: value == cell.$1,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onChanged(cell.$1);
                  },
                ),
              ),
            ),
          ],
        ]),
      ],
      const SizedBox(height: 6),
      TextButton(
        onPressed: onUnsure,
        child: Text('مطمئن نیستی؟ بعداً با نورسنج دقیقش رو می‌گیریم', style: KT.xm.copyWith(color: K.water, fontSize: 13)),
      ),
    ]);
  }
}

class _Tile extends StatelessWidget {
  final String title, sub;
  final bool on;
  final VoidCallback onTap;
  const _Tile({required this.title, required this.sub, required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) => KTap(
        label: title,
        onTap: onTap,
        child: AnimatedScale(
          duration: Motion.d(context, const Duration(milliseconds: 480)),
          curve: const FriendlySpring(),
          scale: on ? 1.0 : 0.98,
          child: AnimatedContainer(
            duration: Motion.d(context, const Duration(milliseconds: 320)),
            curve: Curves.easeOutCubic,
            height: 66,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: ShapeDecoration(
              color: on ? K.primary : Colors.white,
              shape: kShape(20, side: on ? K.primary : K.border),
              shadows: on ? [BoxShadow(color: K.primary.withOpacity(0.25), blurRadius: 16, offset: const Offset(0, 6))] : null,
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: KT.sb.copyWith(fontSize: 15, height: 1.3, color: on ? K.onPrimary : K.fg)),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.x.copyWith(color: on ? K.onPrimary.withOpacity(0.75) : K.mutedFg)),
            ]),
          ),
        ),
      );
}

// ═════════════════════════ ۴ · ساعت: خط‌کش با شتاب و عدد «اسلاتی» ═════════════════════════
class _TimePicker extends StatefulWidget {
  final bool active;
  final int minutes;
  final ValueChanged<int> onChanged;
  final VoidCallback onPreset;
  const _TimePicker({required this.active, required this.minutes, required this.onChanged, required this.onPreset});

  @override
  State<_TimePicker> createState() => _TimePickerState();
}

class _TimePickerState extends State<_TimePicker> with SingleTickerProviderStateMixin {
  static const _min = 6 * 60, _max = 22 * 60, _step = 15;
  static const _px = 11.0; // فاصله‌ی هر ربع ساعت روی خط‌کش
  late final AnimationController _c = AnimationController.unbounded(vsync: this, value: widget.minutes.toDouble())..addListener(_tick);
  int _last = -1;

  static const _presets = [('صبح', 8 * 60 + 30), ('ظهر', 13 * 60), ('عصر', 17 * 60 + 30), ('شب', 21 * 60)];

  void _tick() {
    final snapped = ((_c.value / _step).round() * _step).clamp(_min, _max).toInt();
    if (snapped != _last) {
      if (_last != -1) HapticFeedback.selectionClick();
      _last = snapped;
      if (snapped != widget.minutes) widget.onChanged(snapped);
    }
  }

  void _drag(DragUpdateDetails d) {
    _c.stop();
    // راست‌به‌چپ: ساعت‌های دیرتر سمت چپ‌اند؛ کشیدن به راست یعنی جلوتر رفتن
    _c.value = (_c.value + d.delta.dx / _px * _step).clamp(_min.toDouble(), _max.toDouble());
  }

  void _end(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond.dx / _px * _step;
    final target = ((_c.value + v * 0.18) / _step).round() * _step;
    _settle(target.clamp(_min, _max).toDouble(), v);
  }

  void _settle(double target, [double v = 0]) {
    if (Motion.reduced(context)) {
      _c.value = target;
      return;
    }
    _c.animateWith(SpringSimulation(const SpringDescription(mass: 1, stiffness: 120, damping: 20), _c.value, target, v));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _period(int m) => m < 12 * 60 ? 'صبح' : (m < 16 * 60 ? 'ظهر' : (m < 19 * 60 ? 'عصر' : 'شب'));

  @override
  Widget build(BuildContext context) {
    final m = widget.minutes;
    final h12 = (m ~/ 60) % 12 == 0 ? 12 : (m ~/ 60) % 12;
    final label = '${fa(h12)}:${toFa((m % 60).toString().padLeft(2, '0'))}';
    return Column(children: [
      Rise(
        play: widget.active,
        delayMs: 260,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: _Slot(text: label, style: KT.display.copyWith(fontSize: 50, height: 1.1, color: K.fg)),
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AnimatedSwitcher(
              duration: Motion.medium,
              child: Text(_period(m), key: ValueKey(_period(m)), style: KT.pb.copyWith(color: K.primaryStrong)),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 6),
      Rise(
        play: widget.active,
        delayMs: 320,
        child: Semantics(
          label: 'ساعت یادآوری',
          value: label,
          increasedValue: 'یک ربع دیرتر',
          decreasedValue: 'یک ربع زودتر',
          onIncrease: () => _settle(math.min(_max, m + _step).toDouble()),
          onDecrease: () => _settle(math.max(_min, m - _step).toDouble()),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: _drag,
            onHorizontalDragEnd: _end,
            child: SizedBox(
              height: 52,
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => CustomPaint(size: Size.infinite, painter: _Ruler(_c.value, _px, _step)),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Rise(
        play: widget.active,
        delayMs: 380,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final p in _presets) ...[
            if (p != _presets.first) const SizedBox(width: 8),
            _Chip(
              p.$1,
              on: _period(m) == p.$1,
              onTap: () {
                HapticFeedback.selectionClick();
                _settle(p.$2.toDouble());
                widget.onPreset();
              },
            ),
          ],
        ]),
      ),
    ]);
  }
}

/// عدد ساعت با حرکت «اسلات»: هر رقم جداگانه از بالا/پایین عوض می‌شود
class _Slot extends StatelessWidget {
  final String text;
  final TextStyle style;
  const _Slot({required this.text, required this.style});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < text.length; i++)
          ClipRect(
            child: AnimatedSwitcher(
              duration: Motion.d(context, const Duration(milliseconds: 260)),
              transitionBuilder: (child, a) {
                final incoming = child.key == ValueKey('$i${text[i]}');
                return SlideTransition(
                  position: Tween(begin: Offset(0, incoming ? 0.6 : -0.6), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
                  child: FadeTransition(opacity: a, child: child),
                );
              },
              child: Text(text[i], key: ValueKey('$i${text[i]}'), style: style),
            ),
          ),
      ]);
}

class _Ruler extends CustomPainter {
  final double value, px;
  final int step;
  _Ruler(this.value, this.px, this.step);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final bg = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18));
    canvas.drawRRect(bg, Paint()..color = Colors.white);
    canvas.drawRRect(bg, Paint()
      ..style = PaintingStyle.stroke
      ..color = K.border);
    canvas.save();
    canvas.clipRRect(bg);
    final first = (value / step).floor() - (cx / px).ceil() - 1;
    final last = (value / step).ceil() + (cx / px).ceil() + 1;
    for (var q = first; q <= last; q++) {
      final m = q * step;
      if (m < 6 * 60 || m > 22 * 60) continue;
      // دیرتر = چپ‌تر
      final x = cx - (m - value) / step * px;
      final hour = m % 60 == 0;
      final dist = ((x - cx).abs() / cx).clamp(0.0, 1.0);
      final h = hour ? 22.0 : 12.0;
      canvas.drawLine(
        Offset(x, cy - h / 2),
        Offset(x, cy + h / 2),
        Paint()
          ..color = K.mutedFg.withOpacity((hour ? 0.75 : 0.4) * (1 - dist * 0.85))
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
    // نشانگر وسط
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: 6, height: 36), const Radius.circular(3)),
      Paint()..color = K.primary,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Ruler old) => old.value != value;
}

class _Chip extends StatelessWidget {
  final String text;
  final bool on;
  final VoidCallback onTap;
  const _Chip(this.text, {required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) => KTap(
        label: text,
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.d(context, const Duration(milliseconds: 260)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: ShapeDecoration(
            color: on ? K.nightDeep : Colors.white,
            shape: StadiumBorder(side: BorderSide(color: on ? K.nightDeep : K.border)),
          ),
          child: Text(text, style: KT.sb.copyWith(color: on ? Colors.white : K.fg)),
        ),
      );
}

// ═════════════════════════ ۵ · اولین گیاه ═════════════════════════
class _FirstPlant extends StatelessWidget {
  final bool active, busy;
  final int react;
  final VoidCallback onBack, onScan, onLibrary, onLater;
  const _FirstPlant({
    required this.active,
    required this.busy,
    required this.react,
    required this.onBack,
    required this.onScan,
    required this.onLibrary,
    required this.onLater,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: Art('ob_first', play: active, react: react, label: 'کسی با گوشی از گیاه مونسترا عکس می‌گیره')),
          const SizedBox(height: 18),
          Rise(play: active, delayMs: 160, child: Text('اولین گیاهت رو نشونم بده', style: KT.title.copyWith(fontSize: 26))),
          const SizedBox(height: 2),
          Rise(
            play: active,
            delayMs: 230,
            child: Text('دوربین رو بگیر سمتش؛ چند ثانیه‌ای اسمش و برنامه‌ی مراقبتش آماده‌ست.',
                style: KT.s.copyWith(color: K.mutedFg, height: 1.75)),
          ),
          const SizedBox(height: 26),
          Rise(
            play: active,
            delayMs: 320,
            child: Row(children: [
              CircleBtn(Ph.arrowRight, 'قبلی', onBack, size: 56),
              const SizedBox(width: 10),
              Expanded(child: _Breathe(play: active, child: PillButton('اسکن از طریق دوربین', busy ? null : onScan, icon: Ph.camera))),
            ]),
          ),
          const SizedBox(height: 10),
          Rise(play: active, delayMs: 380, child: PillButton('از دانشنامه انتخاب کن', busy ? null : onLibrary, outline: true, height: 52)),
          Center(
            child: TextButton(
              onPressed: busy ? null : onLater,
              child: Text('فعلاً بدون گیاه وارد شو', style: KT.sm.copyWith(color: K.mutedFg)),
            ),
          ),
        ]),
      );
}

// ─── کمک‌ها ───

/// پاپ شدن با پرش (برای برچسب‌ها)
class _Pop extends StatefulWidget {
  final Widget child;
  final bool play;
  final int delayMs;
  const _Pop({required this.child, required this.play, required this.delayMs});

  @override
  State<_Pop> createState() => _PopState();
}

class _PopState extends State<_Pop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _c.value = 1;
    } else if (widget.play && _c.value == 0 && !_c.isAnimating) {
      _start();
    }
  }

  void _start() {
    _c.value = 0;
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _c.forward(from: 0);
    });
  }

  @override
  void didUpdateWidget(_Pop old) {
    super.didUpdateWidget(old);
    if (widget.play && !old.play && !Motion.reduced(context)) _start();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) => Opacity(
          opacity: (_c.value * 2.5).clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.6 + 0.4 * const FriendlySpring().transform(_c.value), child: child),
        ),
      );
}

/// «نفس کشیدن» ملایم دکمه‌ی اصلی: یک هاله‌ی نرم که هر چند ثانیه بزرگ و محو می‌شود
class _Breathe extends StatefulWidget {
  final Widget child;
  final bool play;
  const _Breathe({required this.child, required this.play});

  @override
  State<_Breathe> createState() => _BreatheState();
}

class _BreatheState extends State<_Breathe> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Breathe old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.play && !Motion.reduced(context)) {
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
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          final t = Curves.easeOut.transform((_c.value * 1.6).clamp(0.0, 1.0));
          return Stack(clipBehavior: Clip.none, children: [
            if (_c.value > 0 && t < 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: Transform.scale(
                    scaleX: 1 + t * 0.06,
                    scaleY: 1 + t * 0.28,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(color: K.primary.withOpacity(0.22 * (1 - t)), shape: const StadiumBorder()),
                    ),
                  ),
                ),
              ),
            child!,
          ]);
        },
      );
}
