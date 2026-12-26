import 'package:flutter/material.dart';

import 'feature_intro.dart';
import 'kit.dart';
import 'ph.dart';

/// آشنایی با نورسنج
List<IntroPage> luxIntro() => [
      IntroPage(
        IntroStage(
          color: K.night,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 120,
              height: 120,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0xFFFFE08A), Color(0x00FFE08A)]),
              ),
              child: const Icon(Ph.sunFill, size: 56, color: Color(0xFFFFC94D)),
            ),
            const SizedBox(height: 8),
            Text('۲,۴۰۰', style: KT.display.copyWith(color: K.cream, fontSize: 44)),
            Text('لوکس', style: KT.sm.copyWith(color: K.cream.withOpacity(0.7))),
          ]),
        ),
        'نور جای گلدون رو بسنج',
        'گوشیت کنار دوربین جلو یه سنسور نور داره. بَرگا با اون نوری که به جای گلدون می‌رسه رو به «لوکس» می‌سنجه؛ اگه گوشیت سنسور نداشته باشه، از دوربین کمک می‌گیریم.',
      ),
      IntroPage(
        IntroStage(
          color: K.waterSubtle,
          child: Stack(alignment: Alignment.center, children: [
            // پنجره
            Positioned(
              top: 6,
              child: Container(
                width: 150,
                height: 92,
                decoration: ShapeDecoration(color: const Color(0xFFFFF6D8), shape: kShape(14, side: K.water, width: 3)),
                child: Row(children: [
                  Expanded(child: Container(decoration: const BoxDecoration(border: Border(left: BorderSide(color: K.water, width: 3))))),
                  const Expanded(child: Center(child: Icon(Ph.sun, color: K.sun, size: 30))),
                ]),
              ),
            ),
            // گوشی خوابیده با صفحه رو به پنجره
            Positioned(
              bottom: 26,
              child: Column(children: [
                const Icon(Ph.arrowUp, color: K.water, size: 28),
                const SizedBox(height: 4),
                Container(
                  width: 120,
                  height: 26,
                  decoration: ShapeDecoration(color: K.fg, shape: kShape(10)),
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 12),
                  child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: K.leafBright, shape: BoxShape.circle)),
                ),
                const SizedBox(height: 4),
                Container(width: 150, height: 10, decoration: ShapeDecoration(color: K.paper, shape: kShape(5))),
              ]),
            ),
          ]),
        ),
        'گوشی رو بذار جای گلدون',
        'گوشی رو دقیقاً همون‌جایی بذار که گلدون هست، صفحه رو به سمت پنجره. چند ثانیه تکونش نده تا عدد ثابت بشه.',
      ),
      IntroPage(
        IntroStage(
          color: K.leafSubtle,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('مناسبِ پوتوس', style: KT.pb),
            const SizedBox(height: 14),
            const IntroRangeBar(at: 0.5, parts: [
              ('کم', K.sunSubtle),
              ('مناسب', K.leafBright),
              ('زیاد', K.claySubtle),
            ]),
          ]),
        ),
        'سبز یعنی همین‌جا خوبه',
        'یه گیاه رو انتخاب کن تا بازه‌ی نور مناسبش رو ببینی. اگه عدد توی بخش سبز بیفته، جای گلدون درسته؛ کم یا زیاد بود، جاش رو عوض کن.',
      ),
      IntroPage(
        IntroStage(
          color: K.sunSubtle,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const KGlyph(Ph.clock, tone: Tone.sun, size: 64),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: const [
              KTag('صبح', tone: Tone.sun, icon: Ph.sunHorizon),
              KTag('ظهر', tone: Tone.sun, icon: Ph.sunFill),
              KTag('عصر', tone: Tone.sun, icon: Ph.sunDim),
            ]),
          ]),
        ),
        'چند بار در روز بسنج و ثبت کن',
        'نور از صبح تا عصر عوض می‌شه. «ثابت کن» رو بزن و عدد رو برای گیاهت ثبت کن. اگه عددها عجیب بود، از تنظیمات نورسنج رو کالیبره کن.',
      ),
    ];

/// آشنایی با زون سرمایی
List<IntroPage> zoneIntro() => [
      IntroPage(
        IntroStage(
          color: K.waterSubtle,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: const [
              Icon(Ph.snowflake, color: K.water, size: 28),
              Spacer(),
              Icon(Ph.sunFill, color: K.sun, size: 28),
            ]),
            const SizedBox(height: 10),
            Container(
              height: 22,
              decoration: const ShapeDecoration(
                shape: StadiumBorder(),
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [Color(0xFF5B8FD9), Color(0xFF8FD3E8), Color(0xFFB9E3A0), Color(0xFFF3C969), Color(0xFFE88A5C)],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              for (final z in ['۴', '۶', '۸', '۱۰', '۱۲']) Expanded(child: Text(z, textAlign: TextAlign.center, style: KT.sb)),
            ]),
            const SizedBox(height: 14),
            Text('عدد کمتر = زمستان سردتر', style: KT.x.copyWith(color: K.mutedFg)),
          ]),
        ),
        'زون یعنی سرمای زمستان شهرت',
        'زون سرمایی از میانگین سردترین شب‌های سال حساب می‌شه. هر گیاه هم یه زون داره: پایین‌ترین زونی که زمستونش رو بیرون تحمل می‌کنه.',
      ),
      IntroPage(
        IntroStage(
          color: K.cream,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final (c, z, on) in [('تبریز', '۷a', false), ('تهران', '۸b', true), ('شیراز', '۹a', false)])
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: ShapeDecoration(color: on ? K.primary : K.card, shape: kShape(16, side: on ? null : K.border)),
                child: Row(children: [
                  Icon(Ph.mapPinFill, size: 18, color: on ? K.leafBright : K.mutedFg),
                  const SizedBox(width: 8),
                  Expanded(child: Text(c, style: KT.sb.copyWith(color: on ? K.onPrimary : K.fg))),
                  Text('زون $z', style: KT.xb.copyWith(color: on ? K.leafBright : K.mutedFg)),
                ]),
              ),
          ]),
        ),
        'شهرت رو انتخاب کن',
        'بَرگا زون شهرت رو از داده‌ی اقلیمی ۳۰ سال اخیر حساب می‌کنه. اگه بیرون شهر یا جای مرتفع زندگی می‌کنی، می‌تونی زون رو دستی هم بزنی.',
      ),
      IntroPage(
        IntroStage(
          color: K.leafSubtle,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: const [
            KTag('زمستان بیرون می‌مونه', tone: Tone.leaf, icon: Ph.checkCircleFill),
            SizedBox(height: 10),
            KTag('مرزی؛ با محافظت', tone: Tone.sun, icon: Ph.warningCircle),
            SizedBox(height: 10),
            KTag('زمستان داخل خونه', tone: Tone.clay, icon: Ph.houseFill),
          ]),
        ),
        'جواب رو روی هر گیاه ببین',
        'توی صفحه‌ی هر گیاه می‌بینی کل سال توی حیاط یا بالکن می‌مونه یا زمستون باید بیاد داخل. توی دانشنامه هم «حیاط شهر من» گیاه‌های مناسب رو جدا می‌کنه.',
      ),
    ];
