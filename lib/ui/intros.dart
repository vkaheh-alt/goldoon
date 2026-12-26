import 'package:flutter/material.dart';

import 'feature_intro.dart';
import 'kit.dart';
import 'ph.dart';
import 'visuals.dart' show PlantFigure;

// پیش‌نمایش‌ها روی صحنه‌ی تیره‌ی آشنایی کشیده می‌شوند؛ شبیه خود اپ، نه نقاشی.

const _glass = Color(0x1AF7F4EE);
const _glassLine = Color(0x26F7F4EE);
const _zoneScale = [Color(0xFF6C9BE0), Color(0xFF8FD3E8), Color(0xFFB9E3A0), Color(0xFFF3C969), Color(0xFFE88A5C)];

Widget _glassBox({required Widget child, EdgeInsets padding = const EdgeInsets.all(16), double r = 22}) => Container(
      padding: padding,
      decoration: ShapeDecoration(color: _glass, shape: kShape(r, side: _glassLine)),
      child: child,
    );

// ───────────── نورسنج ─────────────

List<IntroPage> luxIntro() => const [
      IntroPage(_LuxReading(), 'نور جای گلدون رو بسنج',
          'سنسور نور گوشی، نوری رو که دقیقاً به اون نقطه می‌رسه به «لوکس» اندازه می‌گیره.',
          tag: 'نورسنج'),
      IntroPage(_LuxPlacement(), 'گوشی رو جای گلدون بذار',
          'صفحه رو به سمت پنجره و چند ثانیه بی‌حرکت، تا عدد ثابت بشه.',
          tag: 'نورسنج'),
      IntroPage(_LuxVerdict(), 'با نیاز گیاهت مقایسه کن',
          'اگه عدد توی بازه‌ی سبز بود جاش درسته. نور صبح و عصر فرق داره؛ چند بار بسنج.',
          tag: 'نورسنج'),
    ];

/// عدد بزرگ لوکس با هاله‌ی نور
class _LuxReading extends StatelessWidget {
  const _LuxReading();
  @override
  Widget build(BuildContext context) => Stack(alignment: Alignment.center, children: [
        Container(
          width: 260,
          height: 260,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [Color(0x66FFD978), Color(0x14FFD978), Color(0x00FFD978)], stops: [0, 0.55, 1]),
          ),
        ),
        Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Ph.sunFill, color: Color(0xFFFFD978), size: 30),
          const SizedBox(height: 10),
          Text('۲٬۴۰۰', style: KT.display.copyWith(color: K.cream, fontSize: 64, fontWeight: FontWeight.w300, height: 1.0)),
          const SizedBox(height: 4),
          Text('لوکس · نور روشن غیرمستقیم', style: KT.sm.copyWith(color: K.cream.withOpacity(0.7))),
        ]),
      ]);
}

/// پنجره‌ی روشن و گوشی که رو به آن روی سطح خوابیده
class _LuxPlacement extends StatelessWidget {
  const _LuxPlacement();
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 260,
        height: 250,
        child: Stack(alignment: Alignment.topCenter, children: [
          // پنجره
          Container(
            width: 150,
            height: 110,
            decoration: ShapeDecoration(
              shape: kShape(18, side: _glassLine, width: 1.5),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE7A6), Color(0xFFF3C969)],
              ),
            ),
            child: Row(children: [
              const Expanded(child: SizedBox()),
              Container(width: 2, color: K.night.withOpacity(0.35)),
              const Expanded(child: SizedBox()),
            ]),
          ),
          // پرتو نور
          Positioned(
            top: 110,
            child: ClipPath(
              clipper: _Beam(),
              child: Container(
                width: 220,
                height: 92,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x55FFE7A6), Color(0x08FFE7A6)],
                  ),
                ),
              ),
            ),
          ),
          // گوشی خوابیده
          Positioned(
            bottom: 18,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.002)
                ..rotateX(0.95),
              child: Container(
                width: 120,
                height: 200,
                padding: const EdgeInsets.all(6),
                decoration: ShapeDecoration(color: const Color(0xFF0A1A10), shape: kShape(24, side: _glassLine, width: 1.5)),
                child: Container(
                  decoration: ShapeDecoration(
                    shape: kShape(18),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF2B5A3E), Color(0xFF173A2A)],
                    ),
                  ),
                  alignment: Alignment.topCenter,
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: K.leafBright, shape: BoxShape.circle)),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            child: Text('سنسور رو به نور', style: KT.xm.copyWith(color: K.cream.withOpacity(0.6))),
          ),
        ]),
      );
}

class _Beam extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width * 0.18, 0)
    ..lineTo(s.width * 0.82, 0)
    ..lineTo(s.width, s.height)
    ..lineTo(0, s.height)
    ..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> old) => false;
}

/// کارت نتیجه، همان شکلی که توی نورسنج دیده می‌شود
class _LuxVerdict extends StatelessWidget {
  const _LuxVerdict();
  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: ShapeDecoration(color: K.card, shape: kShape(24), shadows: const [BoxShadow(color: Color(0x55000000), blurRadius: 30, offset: Offset(0, 14))]),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(color: K.paper, width: 52, height: 52, child: const PlantFigure('epipremnum-aureum', shadow: false, radius: BorderRadius.zero)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('پتوس', style: KT.pb),
                  Text('۱٬۰۰۰ تا ۵٬۰۰۰ لوکس', style: KT.x.copyWith(color: K.mutedFg)),
                ]),
              ),
              const KTag('مناسبه', tone: Tone.leaf, icon: Ph.checkCircleFill),
            ]),
            const SizedBox(height: 18),
            SizedBox(
              height: 26,
              child: LayoutBuilder(builder: (_, c) {
                return Stack(alignment: Alignment.centerRight, clipBehavior: Clip.none, children: [
                  Row(children: [
                    Expanded(flex: 3, child: _seg(K.sunSubtle)),
                    const SizedBox(width: 3),
                    Expanded(flex: 4, child: _seg(K.leafBright)),
                    const SizedBox(width: 3),
                    Expanded(flex: 3, child: _seg(K.claySubtle)),
                  ]),
                  Positioned(
                    right: c.maxWidth * 0.48,
                    child: Container(
                      width: 6,
                      height: 26,
                      decoration: ShapeDecoration(color: K.fg, shape: const StadiumBorder()),
                    ),
                  ),
                ]);
              }),
            ),
            const SizedBox(height: 6),
            Row(children: [
              Text('کم', style: KT.x.copyWith(color: K.mutedFg)),
              const Spacer(),
              Text('مناسب', style: KT.xb.copyWith(color: K.primaryStrong)),
              const Spacer(),
              Text('زیاد', style: KT.x.copyWith(color: K.mutedFg)),
            ]),
          ]),
        ),
      );

  static Widget _seg(Color c) => Container(height: 10, decoration: ShapeDecoration(color: c, shape: const StadiumBorder()));
}

// ───────────── زون سرمایی ─────────────

List<IntroPage> zoneIntro() => const [
      IntroPage(_ZoneNumber(), 'زمستون شهرت، در یک عدد',
          'زون از میانگین سردترین شب‌های ۳۰ سال اخیر حساب می‌شه. عدد کمتر یعنی زمستون سردتر.',
          tag: 'زون سرمایی'),
      IntroPage(_ZoneVerdicts(), 'بفهم کدوم گیاه بیرون می‌مونه',
          'زون شهرت رو با تحمل سرمای هر گیاه مقایسه می‌کنیم؛ جوابش روی صفحه‌ی هر گیاه هست.',
          tag: 'زون سرمایی'),
    ];

class _ZoneNumber extends StatelessWidget {
  const _ZoneNumber();
  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: _glassBox(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          r: 26,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
              decoration: const ShapeDecoration(color: K.cream, shape: StadiumBorder()),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Ph.mapPinFill, size: 14, color: K.primaryStrong),
                const SizedBox(width: 4),
                Text('تهران', style: KT.xb.copyWith(color: K.fg, height: 1.2)),
              ]),
            ),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('۸b', style: KT.display.copyWith(color: K.cream, fontSize: 64, height: 1.0)),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('سردترین شب\nحدود ‎−۱۰°', style: KT.sm.copyWith(color: K.cream.withOpacity(0.8))),
              ),
            ]),
            const SizedBox(height: 16),
            Stack(alignment: Alignment.centerRight, clipBehavior: Clip.none, children: [
              Container(
                height: 8,
                decoration: const ShapeDecoration(
                  shape: StadiumBorder(),
                  gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: _zoneScale),
                ),
              ),
              Positioned(
                right: 108,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: K.cream, border: Border.all(color: K.night, width: 4)),
                ),
              ),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              Text('سردتر', style: KT.x.copyWith(color: K.cream.withOpacity(0.55))),
              const Spacer(),
              Text('گرم‌تر', style: KT.x.copyWith(color: K.cream.withOpacity(0.55))),
            ]),
          ]),
        ),
      );
}

class _ZoneVerdicts extends StatelessWidget {
  const _ZoneVerdicts();
  @override
  Widget build(BuildContext context) {
    const rows = [
      ('rosa-damascena', 'گل محمدی', 'کل سال بیرون', Tone.leaf, Ph.checkCircleFill),
      ('olea-europaea', 'زیتون', 'با محافظت', Tone.sun, Ph.warningCircle),
      ('monstera-deliciosa', 'مونسترا', 'زمستون داخل', Tone.clay, Ph.houseFill),
    ];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final (id, name, verdict, tone, icon) in rows)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: ShapeDecoration(color: K.card, shape: kShape(20), shadows: const [BoxShadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 8))]),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(color: K.paper, width: 46, height: 46, child: PlantFigure(id, shadow: false, radius: BorderRadius.zero)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(name, style: KT.sb)),
              KTag(verdict, tone: tone, icon: icon),
            ]),
          ),
      ]),
    );
  }
}
