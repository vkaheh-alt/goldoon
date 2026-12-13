import 'package:flutter/material.dart';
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

/// آشنایی — طراحی فیگما (صفحه‌ی ۰۱): خوش‌آمد، تجربه، جهت پنجره، یادآوری، اولین گیاه
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

const _times = [(8, 30, '۰۸:۳۰ صبح'), (12, 0, '۱۲:۰۰ ظهر'), (18, 0, '۱۸:۰۰ عصر')];

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int page = 0;
  int level = 1;
  int window = 0;
  int time = 0;
  bool finishing = false;

  void _go(int p) => _pc.animateToPage(p, duration: Motion.d(context, const Duration(milliseconds: 380)), curve: Motion.out);
  void _next() => page < 4 ? _go(page + 1) : _finish();

  Future<void> _remind(bool on) async {
    final app = App.I;
    app.prefs.reminderHour = _times[time].$1;
    app.prefs.reminderMinute = _times[time].$2;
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
      value: page == 0 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: page == 0 ? K.primary : K.bg,
        body: PageView(
          controller: _pc,
          physics: const NeverScrollableScrollPhysics(),
          onPageChanged: (p) => setState(() => page = p),
          children: [_welcome(), _experience(), _window(), _reminders(), _first()],
        ),
      ),
    );
  }

  // ─── قالب مشترک مرحله‌ها ───
  Widget _step(int n, {required String title, String? sub, required List<Widget> body, required List<Widget> footer, bool skip = true}) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
          child: Row(children: [
            KIconButton(Ph.caretLeft, 'قبلی', () => _go(page - 1), mirror: true),
            const Spacer(),
            KSteps(n, 4),
            const Spacer(),
            SizedBox(
              width: 44,
              child: skip ? GestureDetector(onTap: _finish, child: Text('رد کن', textAlign: TextAlign.end, style: KT.sm.copyWith(color: K.mutedFg))) : null,
            ),
          ]),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 20), children: [
            KTitle(title, subtitle: sub),
            const SizedBox(height: 20),
            ...body,
          ]),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + (bottom > 0 ? bottom : 12)),
          child: Column(children: [for (var i = 0; i < footer.length; i++) ...[if (i > 0) const SizedBox(height: 8), footer[i]]]),
        ),
      ]),
    );
  }

  // ۱ خوش‌آمد
  Widget _welcome() {
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    return Column(children: [
      SizedBox(height: top + 30),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: Container(
                decoration: ShapeDecoration(color: K.paper, shape: kShape(40)),
                clipBehavior: Clip.antiAlias,
                child: Stack(children: [
                  Positioned(left: 30, top: 40, child: Container(width: 100, height: 100, decoration: BoxDecoration(color: const Color(0xFFE8B04A).withOpacity(0.8), shape: BoxShape.circle))),
                  Positioned(left: 0, right: 0, bottom: 0, height: 70, child: Container(color: K.muted)),
                  const Positioned(left: 10, right: 10, top: 40, bottom: 0, child: PlantFigure('monstera-deliciosa', shadow: false)),
                ]),
              ),
            ),
            PositionedDirectional(
              end: -16,
              bottom: 28,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: ShapeDecoration(color: K.card, shape: const StadiumBorder(), shadows: K.shadow),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('نمونه‌ی ۰۰۱', style: KT.xb.copyWith(color: K.leaf)),
                  const SizedBox(width: 8),
                  Text('Monstera deliciosa', textDirection: TextDirection.ltr, style: KT.xm.copyWith(color: K.mutedFg, fontStyle: FontStyle.italic)),
                ]),
              ),
            ),
          ]),
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(28, 28, 28, 12 + (bottom > 0 ? bottom : 12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('بَرگا', style: KT.display.copyWith(color: K.onPrimary)),
          Text('گیاهت رو بشناس،\nبه‌موقع مراقبش باش.', style: KT.h2.copyWith(color: K.onPrimary, fontWeight: FontWeight.w700, height: 1.6)),
          const SizedBox(height: 24),
          KButton('بزن بریم', _next, variant: KVariant.light),
          const SizedBox(height: 8),
          KTap(
            label: 'ورود',
            onTap: () async {
              final ok = await openLogin(context);
              if (ok == true) _next();
            },
            child: SizedBox(height: 44, child: Center(child: Text('قبلاً حساب ساختم · ورود', style: KT.sm.copyWith(color: K.onPrimary)))),
          ),
        ]),
      ),
    ]);
  }

  // ۲ تجربه
  Widget _experience() => _step(1,
      title: 'با گیاه‌ها چقدر رفیقی؟',
      sub: 'بر اساس جوابت، توضیح‌ها رو ساده‌تر یا دقیق‌تر می‌گم.',
      body: [
        for (final (i, t, s, icon) in const [
          (0, 'تازه‌کارم', 'یکی دوتا گیاه دارم، می‌خوام زنده بمونن', Ph.plant),
          (1, 'چندتایی دارم', 'اصول رو بلدم، یادآوری لازم دارم', Ph.leaf),
          (2, 'باغچه‌ی کامل دارم', 'جزئیات دقیق و برنامه‌ی کامل می‌خوام', Ph.flowerFill),
        ]) ...[
          KOption(title: t, subtitle: s, icon: icon, selected: level == i, onTap: () => setState(() => level = i)),
          const SizedBox(height: 12),
        ],
      ],
      footer: [KButton('ادامه', _next)]);

  // ۳ جهت پنجره
  Widget _window() {
    const dirs = [
      ('جنوبی', 'آفتاب پرنور، بیشتر روز', Ph.sun, Tone.sun),
      ('شمالی', 'نور ملایم و یکنواخت', Ph.sunHorizon, Tone.neutral),
      ('غربی', 'آفتاب داغ عصر', Ph.sun, Tone.clay),
      ('شرقی', 'آفتاب ملایم صبح', Ph.sunDim, Tone.sun),
    ];
    Widget tile(int i) {
      final d = dirs[i];
      final on = window == i;
      return Expanded(
        child: KTap(
          label: d.$1,
          onTap: () => setState(() => window = i),
          child: AnimatedContainer(
            duration: Motion.d(context, Motion.fast),
            padding: const EdgeInsets.all(16),
            decoration: ShapeDecoration(color: K.card, shape: kShape(22, side: on ? K.primary : K.border, width: on ? 2 : 1)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [KGlyph(d.$3, tone: d.$4, size: 44), const Spacer(), KRadio(on)]),
              const SizedBox(height: 10),
              Text(d.$1, style: KT.pb),
              Text(d.$2, style: KT.x.copyWith(color: K.mutedFg)),
            ]),
          ),
        ),
      );
    }

    return _step(2,
        title: 'پنجره‌ی اصلی خونه‌ت\nرو به کدوم طرفه؟',
        sub: 'نور، مهم‌ترین چیزیه که گیاه‌ها از خونه‌ت می‌گیرن.',
        body: [
          Row(children: [tile(0), const SizedBox(width: 12), tile(1)]),
          const SizedBox(height: 12),
          Row(children: [tile(2), const SizedBox(width: 12), tile(3)]),
          const SizedBox(height: 14),
          const KNote('مطمئن نیستی؟ بعداً با «نورسنج» دقیق اندازه می‌گیریم.', icon: Ph.question, tone: Tone.water),
        ],
        footer: [KButton('ادامه', _next)]);
  }

  // ۴ یادآوری
  Widget _reminders() => _step(3,
      title: 'یادت می‌ندازم؛ نه بیشتر.',
      sub: 'روزی حداکثر یک یادآوری، همه‌ی کارهای اون روز با هم. ساعتش رو خودت انتخاب کن.',
      body: [
        Container(
          height: 220,
          decoration: ShapeDecoration(color: K.leafSubtle, shape: kShape(32)),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            const Positioned(left: 10, bottom: -6, width: 150, height: 190, child: PlantFigure('dracaena-trifasciata', shadow: false)),
            PositionedDirectional(
              start: 16,
              top: 24,
              end: 110,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: ShapeDecoration(color: K.card, shape: kShape(18), shadows: K.shadow),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('بَرگا · الان', style: KT.x.copyWith(color: K.mutedFg, fontSize: 11)),
                      Text('سانسوریا امروز آب می‌خواد', style: KT.sb),
                      Text('اول خاکش رو لمس کن', style: KT.x.copyWith(color: K.mutedFg)),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: ShapeDecoration(color: K.primary, shape: kShape(11)),
                    child: const Icon(Ph.dropFill, size: 18, color: K.onPrimary),
                  ),
                ]),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < _times.length; i++) KChip(_times[i].$3, icon: Ph.clock, selected: time == i, onTap: () => setState(() => time = i)),
        ]),
      ],
      footer: [
        KButton('باشه، یادم بنداز', () => _remind(true), icon: Ph.bellFill),
        KButton('فعلاً نه', () => _remind(false), variant: KVariant.ghost, size: KSize.lg),
      ]);

  // ۵ اولین گیاه
  Widget _first() => _step(4,
      title: 'اولین گیاهت رو\nبیار تو باغچه',
      sub: 'عکس بگیر تا اسمش رو پیدا کنم، یا اگه می‌دونی جستجو کن.',
      skip: false,
      body: [
        KTap(
          label: 'با دوربین اسکن کن',
          onTap: () => _finish(scan: true),
          child: Container(
            height: 230,
            decoration: ShapeDecoration(color: K.primary, shape: kShape(30)),
            clipBehavior: Clip.antiAlias,
            child: Stack(children: [
              const Positioned(left: 0, bottom: -8, width: 170, height: 220, child: PlantFigure('ficus-lyrata', shadow: false)),
              Positioned(
                left: 24,
                top: 28,
                width: 120,
                height: 160,
                child: DecoratedBox(decoration: ShapeDecoration(shape: kShape(24, side: K.primaryDeep, width: 3))),
              ),
              PositionedDirectional(
                start: 22,
                top: 26,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('با دوربین اسکن کن', style: KT.h3.copyWith(color: K.onPrimary, fontWeight: FontWeight.w800)),
                  Text('چند ثانیه، حتی بدون دونستن اسم', style: KT.sm.copyWith(color: K.onPrimary.withOpacity(0.72))),
                ]),
              ),
              PositionedDirectional(
                start: 22,
                bottom: 22,
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: ShapeDecoration(color: K.cream, shape: const StadiumBorder()),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('باز کردن دوربین', style: KT.sb.copyWith(color: K.night)),
                    const SizedBox(width: 8),
                    const Icon(Ph.scan, size: 18, color: K.night),
                  ]),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        KCard(
          onTap: () => _finish(library: true),
          label: 'اسمش رو می‌دونم',
          child: Row(children: [
            const KGlyph(Ph.magnifyingGlass, tone: Tone.leaf, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('اسمش رو می‌دونم', style: KT.pb),
                Text('جستجو در دانشنامه‌ی ${fa(App.I.plants.all.length)} گیاه', style: KT.x.copyWith(color: K.mutedFg)),
              ]),
            ),
            const Icon(Ph.caretLeft, size: 20, color: K.mutedFg),
          ]),
        ),
      ],
      footer: [KButton('بعداً اضافه می‌کنم', () => _finish(), variant: KVariant.ghost, size: KSize.lg, loading: finishing)]);
}
