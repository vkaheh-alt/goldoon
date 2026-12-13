import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config.dart';
import '../data/app.dart';
import '../ui/art.dart';
import '../ui/kit.dart';
import '../ui/ph.dart';
import '../ui/theme.dart';
import '../util/fa.dart';
import 'shell.dart';

/// سقف رایگان / اشتراک — طرح «14 اشتراک · خطا · خالی».
/// پرداخت درون‌برنامه‌ای کافه‌بازار هنوز وصل نشده؛ تا آن موقع قیمتی نشان داده نمی‌شود.
class PaywallScreen extends StatefulWidget {
  final String reason;
  const PaywallScreen({super.key, required this.reason});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  int plan = 0; // ۰ سالانه، ۱ ماهانه
  int react = 0;

  void _activateForTest() {
    App.I.prefs.subscribed = true;
    App.I.touch();
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: Motion.d(context, const Duration(milliseconds: 520)),
      pageBuilder: (_, __, ___) => const PlusActivatedScreen(),
      transitionsBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 1.04, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child),
      ),
    ));
  }

  String _price(int? toman, String per) => toman == null ? 'به‌زودی' : '${fa(toman / 1000)} هزار تومان';

  @override
  Widget build(BuildContext context) {
    final r = widget.reason;
    final title = switch (r) {
      'scan' => 'شناسایی‌های امروزت تموم شد',
      'plants' => 'به سقف ${fa(freeMaxPlants)} گیاه رسیدی',
      'doctor' => 'سؤال‌های رایگان امروز تموم شد',
      _ => 'بَرگا پلاس',
    };
    final sub = switch (r) {
      'scan' => 'فردا دوباره ${fa(freeDailyScans)} تا داری، یا با اشتراک بَرگا بدون محدودیت ادامه بده.',
      'doctor' => 'فردا دوباره ${fa(freeDailyQuestions)} سؤال داری، یا با اشتراک بَرگا بیشتر بپرس.',
      'plants' => 'با اشتراک بَرگا هر تعداد گیاه که بخوای اضافه کن.',
      _ => 'برای وقتی که باغچه‌ت بزرگ‌تر شد.',
    };
    final feats = [
      'شناسایی نامحدود با دوربین',
      if (freeMaxPlants > 0) 'باغچه بدون سقف',
      'گیاه‌پزشک بدون سقف روزانه',
      'تشخیص بیماری با عکس',
    ];
    final priced = planYearPrice != null && planMonthPrice != null;
    final saving = priced ? (100 - planYearPrice! * 100 / (planMonthPrice! * 12)).round() : 0;
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: K.bg,
        body: Padding(
          padding: EdgeInsets.fromLTRB(20, top + 8, 20, (bottom > 0 ? bottom : 12) + 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Spacer(),
              CircleBtn(Ph.x, 'بستن', () => Navigator.of(context).pop()),
            ]),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => react++),
                child: Art('plus', react: react, label: 'کسی با گوشی و تاج اشتراک، کنار گیاه‌ها'),
              ),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Rise(delayMs: 140, child: const StatusPill('اشتراک', icon: Ph.crownSimpleFill)),
            ),
            const SizedBox(height: 6),
            Rise(delayMs: 180, child: Text(title, style: KT.title.copyWith(fontSize: r == 'settings' ? 30 : 24))),
            Rise(delayMs: 220, child: Text(sub, style: KT.s.copyWith(color: K.mutedFg))),
            const SizedBox(height: 12),
            for (var i = 0; i < feats.length; i++)
              _Tick(feats[i], delayMs: 280 + i * 90),
            const SizedBox(height: 14),
            Rise(
              delayMs: 420,
              child: _Plan(
                title: 'سالانه',
                sub: priced ? 'ماهی ${fa(planYearPrice! / 12000)} هزار تومان' : 'یک‌جا برای کل سال',
                price: _price(planYearPrice, 'در سال'),
                per: priced ? 'در سال' : null,
                badge: priced && saving > 0 ? '${fa(saving)}٪ ارزون‌تر' : 'به‌صرفه‌تر',
                on: plan == 0,
                onTap: () => setState(() => plan = 0),
              ),
            ),
            const SizedBox(height: 10),
            Rise(
              delayMs: 470,
              child: _Plan(
                title: 'ماهانه',
                sub: 'هر وقت خواستی لغو کن',
                price: _price(planMonthPrice, 'در ماه'),
                per: priced ? 'در ماه' : null,
                on: plan == 1,
                onTap: () => setState(() => plan = 1),
              ),
            ),
            const SizedBox(height: 16),
            Rise(
              delayMs: 520,
              child: PillButton(
                priced ? (plan == 0 ? 'خرید اشتراک سالانه' : 'خرید اشتراک ماهانه') : 'خرید اشتراک · به‌زودی از کافه‌بازار',
                null, // پرداخت کافه‌بازار هنوز وصل نشده
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('پرداخت از کافه‌بازار · لغو هر وقت خواستی', style: KT.x.copyWith(color: K.mutedFg, fontSize: 11)),
              // فقط برای تست تا وصل شدن پرداخت بازار
              TextButton(
                onPressed: _activateForTest,
                child: Text('فعال‌سازی آزمایشی', style: KT.xb.copyWith(color: K.primaryStrong, fontSize: 11)),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// ردیف امکان با تیکی که «پاپ» می‌شود
class _Tick extends StatelessWidget {
  final String text;
  final int delayMs;
  const _Tick(this.text, {required this.delayMs});

  @override
  Widget build(BuildContext context) => Rise(
        delayMs: delayMs,
        dy: 8,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            const Icon(Ph.checkCircleFill, size: 20, color: K.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: KT.sm.copyWith(height: 1.4))),
          ]),
        ),
      );
}

class _Plan extends StatelessWidget {
  final String title, sub, price;
  final String? per, badge;
  final bool on;
  final VoidCallback onTap;
  const _Plan({required this.title, required this.sub, required this.price, this.per, this.badge, required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) => KTap(
        label: title,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: Motion.d(context, const Duration(milliseconds: 380)),
          curve: const FriendlySpring(),
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: ShapeDecoration(
            color: on ? const Color(0xFFEEF8EF) : Colors.white,
            shape: kShape(20, side: on ? K.primary : K.border, width: on ? 2 : 1),
          ),
          child: Row(children: [
            AnimatedContainer(
              duration: Motion.d(context, const Duration(milliseconds: 300)),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? K.primary : Colors.transparent,
                border: Border.all(color: on ? K.primary : const Color(0xFFC9C4B8), width: 2),
              ),
              child: on ? const Icon(Ph.check, size: 13, color: Colors.white) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(title, style: KT.sb.copyWith(fontSize: 15, height: 1.3)),
                  if (badge != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                      decoration: const ShapeDecoration(color: K.primary, shape: StadiumBorder()),
                      child: Text(badge!, style: KT.xb.copyWith(color: K.onPrimary, fontSize: 11)),
                    ),
                  ],
                ]),
                Text(sub, style: KT.x.copyWith(color: K.mutedFg)),
              ]),
            ),
            Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(price, style: KT.sb.copyWith(fontSize: 15, height: 1.3, color: per == null ? K.mutedFg : K.fg)),
              if (per != null) Text(per!, style: KT.x.copyWith(color: K.mutedFg)),
            ]),
          ]),
        ),
      );
}

/// «تبریک! حالا پلاسی» — بعد از فعال شدن اشتراک
class PlusActivatedScreen extends StatefulWidget {
  const PlusActivatedScreen({super.key});

  @override
  State<PlusActivatedScreen> createState() => _PlusActivatedScreenState();
}

class _PlusActivatedScreenState extends State<PlusActivatedScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      if (!Motion.reduced(context)) Future.delayed(const Duration(milliseconds: 380), () => mounted ? _burst.forward() : null);
    });
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  void _toGarden() {
    Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
    tabIndex.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    const unlocked = ['شناسایی نامحدود', 'گیاه‌پزشک', 'تشخیص بیماری'];
    return Scaffold(
      backgroundColor: K.bg,
      body: Padding(
        padding: EdgeInsets.fromLTRB(20, top + 8, 20, (bottom > 0 ? bottom : 12) + 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [const Spacer(), CircleBtn(Ph.x, 'بستن', () => Navigator.of(context).pop())]),
          Expanded(
            child: Stack(clipBehavior: Clip.none, children: [
              const Positioned.fill(child: Art('plus_done', label: 'کسی جام قهرمانی بالا گرفته')),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(animation: _burst, builder: (_, __) => CustomPaint(painter: _LeafBurst(_burst.value))),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          const Center(child: Rise(delayMs: 200, child: StatusPill('فعال شد', icon: Ph.checkCircleFill))),
          const SizedBox(height: 8),
          Rise(delayMs: 260, child: Text('تبریک! حالا پلاسی', textAlign: TextAlign.center, style: KT.title)),
          Rise(
            delayMs: 320,
            child: Text('همه‌ی امکانات بدون سقف برات باز شد. بریم سراغ باغچه‌ت.',
                textAlign: TextAlign.center, style: KT.s.copyWith(color: K.mutedFg)),
          ),
          const SizedBox(height: 16),
          Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < unlocked.length; i++)
              Rise(
                delayMs: 420 + i * 80,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: const ShapeDecoration(color: Colors.white, shape: StadiumBorder(side: BorderSide(color: K.border))),
                  child: Text(unlocked[i], style: KT.xb),
                ),
              ),
          ]),
          const SizedBox(height: 28),
          Rise(delayMs: 560, child: PillButton('بریم به باغچه', _toGarden)),
          const SizedBox(height: 10),
          Text('مدیریت اشتراک از تنظیمات', textAlign: TextAlign.center, style: KT.xm.copyWith(color: K.mutedFg)),
          const SizedBox(height: 6),
        ]),
      ),
    );
  }
}

/// برگ‌های کوچکی که مثل کاغذرنگی از جام بیرون می‌پرند و آرام می‌ریزند
class _LeafBurst extends CustomPainter {
  final double t;
  _LeafBurst(this.t);
  static final _rnd = math.Random(7);
  static final _leaves = List.generate(22, (i) {
    final a = -math.pi / 2 + (_rnd.nextDouble() - 0.5) * 2.2;
    final v = 220 + _rnd.nextDouble() * 220;
    return (a, v, _rnd.nextDouble() * 6.28, (_rnd.nextDouble() - 0.5) * 10, i % 3);
  });
  static const _colors = [K.primary, Color(0xFF88D295), Color(0xFFF5C242)];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final origin = Offset(size.width * 0.66, size.height * 0.22);
    final s = t * 2.0; // ثانیه
    for (final l in _leaves) {
      final p = origin + Offset(math.cos(l.$1) * l.$2 * s * 0.55, math.sin(l.$1) * l.$2 * s * 0.55 + 260 * s * s);
      final fade = (1 - t).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(l.$3 + l.$4 * s);
      canvas.drawOval(const Rect.fromLTWH(-6, -3, 12, 6), Paint()..color = _colors[l.$5].withOpacity(fade));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_LeafBurst old) => old.t != t;
}
