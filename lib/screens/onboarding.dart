import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config.dart';
import '../data/app.dart';
import '../data/db.dart';
import '../data/plant.dart';
import '../data/watering.dart';
import '../ui/illus.dart';
import '../ui/theme.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import 'scan.dart';
import 'shell.dart';
import '../ui/ph.dart';

/// انبوردینگ ۷ قدمی: هر امکان با یک کار کوچک یاد داده می‌شود (نه با متن).
/// سلام ← خاک ← نور ← شناسایی ← گیاه‌هات ← یادآور ← باغچه‌ت آماده‌ست
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

/// گیاه‌هایی که برای انتخاب سریع نشان داده می‌شوند (همه تصویر استودیویی دارند)
const _pickable = [
  'monstera-deliciosa',
  'epipremnum-aureum',
  'dracaena-trifasciata',
  'zamioculcas-zamiifolia',
  'spathiphyllum-wallisii',
  'aloe-vera',
  'calathea',
  'ficus-lyrata',
  'crassula-ovata',
];

const _times = [(8, 0, 'صبح زود'), (9, 30, 'صبح'), (18, 0, 'عصر'), (21, 0, 'شب')];
const _pages = 7;

// پالت انبوردینگ: سبزآبی تیره، شیشه‌ی مات، برچسب‌های رنگی
const _tealA = Color(0xFF2D6A4F), _tealB = Color(0xFF1B4332), _tealC = Color(0xFF0F2A1F);
const _mint = Color(0xFF95D5B2), _sun = Color(0xFFF5C242), _rose = Color(0xFFF2A7B5), _peach = Color(0xFFFFB38A);
const _white70 = Color(0xB3FFFFFF);

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int page = 0;

  // ۲ خاک
  Soil? soil;
  bool watered = false;
  // ۳ نور
  int spot = 2;
  // ۴ شناسایی
  int scan = 0; // ۰ آماده، ۱ در حال اسکن، ۲ پیدا شد
  // ۵ گیاه‌هات
  final picked = <String>{};
  bool? pets;
  // ۶ یادآور
  int time = 1;
  bool finishing = false;

  void _go(int p) {
    FocusScope.of(context).unfocus();
    _pc.animateToPage(p, duration: Motion.d(context, const Duration(milliseconds: 420)), curve: Motion.out);
  }

  void _next() => page < _pages - 1 ? _go(page + 1) : _finish();

  /// «رد کردن»: نمایش‌ها رد می‌شوند ولی انتخاب گیاه‌ها و یادآور (که برای خود کاربر لازم است) نه
  void _skip() => page < 4 ? _go(4) : _finish();

  Future<void> _enableReminders() async {
    final app = App.I;
    app.prefs.reminderHour = _times[time].$1;
    app.prefs.reminderMinute = _times[time].$2;
    await Permission.notification.request();
    _next();
  }

  Future<void> _savePlants() async {
    final app = App.I;
    app.prefs.hasPets = pets ?? false;
    for (final id in picked) {
      final p = app.plants.byId(id);
      if (p == null) continue;
      final base = MyPlant(
        speciesId: id,
        nickname: p.nameFa,
        room: 'پذیرایی',
        createdAt: nowMs(),
        waterEveryDays: p.suggestedInterval(),
        lastWateredAt: nowMs(),
      );
      await app.addPlant(app.withPersonalDays(base, factor: 1.0));
    }
    picked.clear();
  }

  Future<void> _finish({bool thenScan = false}) async {
    if (finishing) return;
    setState(() => finishing = true);
    final app = App.I;
    await _savePlants();
    app.prefs.onboarded = true;
    await app.scheduleReminders();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const Shell()));
    if (thenScan) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScanScreen()));
    }
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: _tealB,
      body: DecoratedBox(
       decoration: const BoxDecoration(
         gradient: RadialGradient(center: Alignment(0, -0.4), radius: 1.2, colors: [_tealA, _tealB, _tealC], stops: [0, 0.55, 1]),
       ),
       child: Column(children: [
        SizedBox(height: top + 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(children: [
            Expanded(
              child: Semantics(
                label: 'مرحله‌ی ${fa(page + 1)} از ${fa(_pages)}',
                child: Row(children: [
                  for (var i = 0; i < _pages; i++) ...[
                    if (i > 0) const SizedBox(width: 5),
                    Expanded(
                      child: AnimatedContainer(
                        duration: Motion.d(context, Motion.medium),
                        height: 5,
                        decoration: ShapeDecoration(shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(3)), color: i <= page ? (i == page ? Colors.white : _mint.withOpacity(0.7)) : const Color(0x40FFFFFF)),
                      ),
                    ),
                  ],
                ]),
              ),
            ),
            const SizedBox(width: 10),
            AnimatedOpacity(
              opacity: page == _pages - 1 ? 0 : 1,
              duration: Motion.d(context, Motion.fast),
              child: TextButton(
                onPressed: page == _pages - 1 ? null : _skip,
                child: Text('رد کردن', style: T.callout.copyWith(color: _white70)),
              ),
            ),
          ]),
        ),
        Expanded(
          child: PageView(
            controller: _pc,
            onPageChanged: (i) => setState(() => page = i),
            children: [_hello(), _soil(), _light(), _scan(), _pick(), _remind(), _done()],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24, 8, 24, 16 + bottom),
          child: _cta(),
        ),
      ]),
      ),
    );
  }

  // ───────────── دکمه‌ی پایین هر صفحه ─────────────

  Widget _cta() {
        Widget main(String text, VoidCallback? onTap, {Color? color, IconData icon = Ph.arrowLeft}) => Tactile(
          onTap: onTap,
          width: double.infinity,
          face: color ?? Colors.white,
          haptic: TapFeel.medium,
          label: text,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(text, style: T.headline.copyWith(color: color == null ? _tealB : Colors.white, fontWeight: FontWeight.w800, height: 1.2)),
            const SizedBox(width: 10),
            Icon(icon, color: color == null ? _tealB : Colors.white, size: 20),
          ]),
        );
    Widget secondary(String text, VoidCallback onTap) =>
        TextButton(onPressed: onTap, child: Text(text, style: T.callout.copyWith(color: _white70)));

    return AnimatedSwitcher(
      duration: Motion.d(context, Motion.medium),
      child: KeyedSubtree(
        key: ValueKey('$page-${soil?.index}-$watered-${picked.length}'),
        child: switch (page) {
          0 => main('بزن بریم', _next),
          1 => soil == Soil.dry && !watered
              ? main('آب بده', () {
                  HapticFeedback.mediumImpact();
                  setState(() => watered = true);
                }, color: G.water, icon: Ph.dropFill)
              : main('بعدی', _next),
          4 => main(
              picked.isEmpty ? 'هیچ‌کدوم، با عکس اضافه می‌کنم' : '${fa(picked.length)} گیاه به باغچه‌م اضافه کن',
              _next),
          5 => Column(mainAxisSize: MainAxisSize.min, children: [
              main('یادآور رو روشن کن', _enableReminders, icon: Ph.bellRingingFill),
              secondary('بعداً', _next),
            ]),
          6 => Column(mainAxisSize: MainAxisSize.min, children: [
              main(picked.isEmpty ? 'بریم اولین گلدون رو ثبت کنیم!' : 'بریم سراغ امروز', finishing ? null : () => _finish(thenScan: picked.isEmpty)),
              if (picked.isNotEmpty) secondary('یه گیاه دیگه رو اسکن کن', () => _finish(thenScan: true)),
            ]),
          _ => main('بعدی', _next),
        },
      ),
    );
  }

  Widget _title(String light, String bold, {String? tag, String? sub, double size = 30}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (tag != null) Text(tag, style: T.caption.copyWith(color: _mint, fontWeight: FontWeight.w800)),
      Text.rich(TextSpan(style: T.thin.copyWith(fontSize: size, color: Colors.white, height: 1.35), children: [
        TextSpan(text: '$light '),
        TextSpan(text: bold, style: T.thin.copyWith(fontSize: size, color: Colors.white, height: 1.35, fontWeight: FontWeight.w900)),
      ])),
      if (sub != null) ...[
        const SizedBox(height: 6),
        Text(sub, style: T.callout.copyWith(color: _white70, height: 1.9)),
      ],
    ]);
  }

  // ───────────── ۱ سلام ─────────────

  Widget _hello() {
    // یک گیاه با برچسب‌هایی که یکی‌یکی ظاهر می‌شوند؛ داده‌ها از همان شناسنامه‌ی منبع‌دار
    final p = App.I.plants.byId('monstera-deliciosa');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: LayoutBuilder(builder: (context, c) {
            final h = c.maxHeight, w = c.maxWidth;
            return Stack(clipBehavior: Clip.none, children: [
              Positioned(
                left: w * 0.12,
                right: w * 0.12,
                top: 8,
                bottom: 8,
                child: const _Float(child: PlantFigure('monstera-deliciosa')),
              ),
              if (p != null && page == 0) ...[
                Positioned(top: h * 0.12, left: w * 0.46, child: _Note('${p.nameFa} · ${p.scientificName}', Colors.white, delay: 300, ltrName: true)),
                Positioned(top: h * 0.34, right: w * 0.5, child: _Note(p.lightFa, _mint, delay: 800, dotEnd: true)),
                Positioned(top: h * 0.52, left: w * 0.52, child: _Note(p.waterShortFa, _rose, delay: 1300)),
                Positioned(top: h * 0.74, right: w * 0.46, child: _Note(p.toxicityFa, p.toxicPets ? _peach : _mint, delay: 1800, dotEnd: true)),
              ],
            ]);
          }),
        ),
        _Frost(
          child: _title('به دنیای سبزِ', 'بَرگا خوش اومدی',
              size: 28, sub: 'اینجا قراره با کمک هم خونه‌ت رو سرسبز و شاداب نگه داریم؛ حتی اگه تا حالا هیچ گلدونی رو زنده نگه نداشتی!'),
        ),
        const SizedBox(height: 12),
      ]),
    );
  }

  // ───────────── ۲ خاک ─────────────

  Widget _soil() {
    final g = G.of(context);
    final (word, color, learn) = watered
        ? ('سیراب شد', const Color(0xFF8FD3F4), 'دیدی؟ همین! با هر جواب تو، برنامه‌ی آب هر گیاه دقیق‌تر می‌شه.')
        : switch (soil) {
            Soil.wet => ('خیسه', const Color(0xFF8FD3F4), 'آفرین که آب ندادی! آب زیاد ریشه رو خفه می‌کنه. دفعه‌ی بعد دیرتر می‌پرسیم.'),
            Soil.damp => ('کمی نمه', _mint, 'هنوز زوده. فاصله‌ی آبیاری‌ش رو کمی بیشتر می‌کنیم.'),
            Soil.dry => ('خشکه', _sun, 'تشنه‌ست! دکمه‌ی پایین رو بزن تا آب بخوره.'),
            null => ('چطوره؟', _white70, 'سه حالت داره. یکی رو انتخاب کن تا ببینی چی می‌شه.'),
          };
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 12),
        SizedBox(
          height: 230,
          child: Stack(alignment: Alignment.bottomCenter, clipBehavior: Clip.none, children: [
            const SizedBox(width: 170, height: 230, child: PlantFigure('zamioculcas-zamiifolia')),
            Positioned(top: -10, child: DropsRain(active: watered, width: 130, height: 150)),
            Positioned(
              top: -6,
              left: 0,
              child: AnimatedRotation(
                turns: watered ? 0.06 : 0,
                duration: Motion.d(context, const Duration(milliseconds: 600)),
                curve: Motion.spring,
                child: Illus(Ill.watering, size: 120),
              ),
            ),
            if (soil == Soil.dry && !watered) const Positioned(bottom: 40, right: 0, child: _Note('خاک خشکه', _sun, dotEnd: true)),
            if (watered) const Positioned(bottom: 70, right: 0, child: _Note('آب خورد', _mint, dotEnd: true)),
          ]),
        ),
        const SizedBox(height: 14),
        _Frost(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _title('انگشتت رو بکن توی خاک و', 'بگو چطوره', tag: 'امتحانش کن', size: 24),
            const SizedBox(height: 6),
            AnimatedSwitcher(
              duration: Motion.d(context, Motion.medium),
              child: Text(word, key: ValueKey(word), style: T.number.copyWith(fontSize: 34, color: color, height: 1.25)),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24))),
              child: SoilSlider(value: soil, onChanged: (s) => setState(() {
                    soil = s;
                    watered = false;
                  })),
            ),
            const SizedBox(height: 10),
            AnimatedSize(
              duration: Motion.d(context, Motion.medium),
              child: Text(learn, style: T.footnote.copyWith(color: _white70, height: 1.8)),
            ),
          ]),
        ),
      ]),
    );
  }

  // ───────────── ۳ نور ─────────────

  Widget _light() {
        const spots = [
      ('کنار پنجره', 6200.0, Alignment(-0.78, -0.78), -0.17, 'عالیه! برای بیشتر گیاه‌های آپارتمانی همین نور غیرمستقیم پشت پنجره بهترینه.'),
      ('وسط اتاق', 850.0, Alignment(0.0, -0.6), -0.07, 'نور متوسطه. گیاه‌های کم‌توقع مثل زامیفولیا این‌جا خوشحالن.'),
      ('گوشه‌ی تاریک', 90.0, Alignment(0.82, -0.1), 0.0, 'خیلی کمه. گوشی رو جای گلدونت بذار؛ می‌گیم جاش خوبه یا باید جابه‌جاش کنی.'),
    ];
    final s = spots[spot];
    final bright = s.$2 >= 500;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 12),
        Container(
          height: 300,
          decoration: ShapeDecoration(shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(32)), gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF7F5EE), Colors.white])),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            // پنجره
            Positioned(
              top: 18,
              left: 18,
              child: Container(
                width: 86,
                height: 112,
                decoration: ShapeDecoration(shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: const Color(0xFFE3DFD3), width: 6)), gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFD9ECF7), Color(0xFFEEF6FB)])),
              ),
            ),
            // خورشید
            AnimatedAlign(
              alignment: s.$3,
              duration: Motion.d(context, const Duration(milliseconds: 700)),
              curve: Motion.spring,
              child: AnimatedContainer(
                duration: Motion.d(context, const Duration(milliseconds: 700)),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(colors: [Color(0xFFFFE08A), Color(0xFFFFC94D)]),
                  boxShadow: [BoxShadow(color: Color.fromRGBO(255, 214, 102, bright ? 0.55 : 0.1), blurRadius: 40, spreadRadius: 18)],
                ),
              ),
            ),
            // صفحه‌ی نور
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                decoration: ShapeDecoration(color: Colors.white, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18)), shadows: G.softShadow),
                child: Column(children: [
                  LuxGauge(lux: s.$2, width: 120),
                  Text(fa(s.$2.round()), style: T.title2.copyWith(fontWeight: FontWeight.w900, height: 1.1)),
                  Text('لوکس', style: T.caption.copyWith(color: G.faint, fontSize: 10)),
                ]),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: AnimatedRotation(
                  turns: s.$4 / (2 * math.pi),
                  alignment: Alignment.bottomCenter,
                  duration: Motion.d(context, const Duration(milliseconds: 900)),
                  curve: Motion.spring,
                  child: AnimatedOpacity(
                    opacity: bright ? 1 : 0.75,
                    duration: Motion.d(context, Motion.medium),
                    child: const SizedBox(width: 120, height: 150, child: PlantFigure('epipremnum-aureum', shadow: false)),
                  ),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Text('امتحانش کن · خورشید رو جابه‌جا کن', style: T.caption.copyWith(color: _mint, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Row(children: [
          for (var i = 0; i < spots.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Pressable(
                onTap: () => setState(() => spot = i),
                scale: 0.94,
                label: spots[i].$1,
                child: AnimatedContainer(
                  duration: Motion.d(context, Motion.medium),
                  height: 48,
                  alignment: Alignment.center,
                  decoration: _chipDeco(i == spot, 16),
                  child: Text(spots[i].$1,
                      style: T.footnote.copyWith(color: i == spot ? _tealB : Colors.white, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 14),
        _title('گوشی‌ت', 'نورسنجه', size: 26),
        const SizedBox(height: 4),
        AnimatedSwitcher(
          duration: Motion.d(context, Motion.medium),
          child: Text(s.$5, key: ValueKey(spot), style: T.callout.copyWith(color: _white70, height: 1.9)),
        ),
      ]),
    );
  }

  // ───────────── ۴ شناسایی ─────────────

  Widget _scan() {
    final p = App.I.plants.byId('epipremnum-aureum');
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 12),
        Container(
          height: 340,
          decoration: ShapeDecoration(color: const Color(0x14FFFFFF), shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(32), side: BorderSide(color: const Color(0x2EFFFFFF)))),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            Positioned.fill(
              top: 20,
              bottom: 10,
              child: AnimatedOpacity(
                opacity: scan == 1 ? 0.8 : 1,
                duration: Motion.d(context, Motion.medium),
                child: const PlantFigure('epipremnum-aureum', shadow: false),
              ),
            ),
            if (scan == 1) const Positioned.fill(child: _ScanLine()),
            if (scan == 2 && p != null) ...[
              Positioned(top: 34, right: 18, child: _Note(p.lightFa, _mint, delay: 100, dotEnd: true)),
              Positioned(top: 140, left: 18, child: _Note(p.waterShortFa, _rose, delay: 450)),
              Positioned(bottom: 40, right: 18, child: _Note(p.toxicityFa, p.toxicPets ? _peach : _mint, delay: 800, dotEnd: true)),
            ],
            const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _Corners()))),
            if (scan == 0)
              Align(
                alignment: const Alignment(0, 0.9),
                child: Pressable(
                  label: 'عکس بگیر',
                  scale: 0.9,
                  onTap: () {
                    setState(() => scan = 1);
                    Future.delayed(const Duration(milliseconds: 1500), () {
                      if (mounted) setState(() => scan = 2);
                    });
                  },
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF40916C),
                      border: Border.all(color: Colors.white.withOpacity(0.9), width: 5),
                      boxShadow: const [BoxShadow(color: Color(0x4040916C), spreadRadius: 8)],
                    ),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 14),
        AnimatedSize(
          duration: Motion.d(context, Motion.medium),
          curve: Motion.out,
          child: scan == 2 && p != null
              ? _ScanResult(p)
              : _title('فقط یه عکس بگیر،\n', 'بقیه‌ش با ما', tag: 'امتحانش کن · دکمه‌ی سبز رو بزن'),
        ),
      ]),
    );
  }

  // ───────────── ۵ گیاه‌هات ─────────────

  Widget _pick() {
    final g = G.of(context);
    final app = App.I;
    final toxic = picked.where((id) => app.plants.byId(id)?.petToxicity == 'TOXIC').length;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 12),
        _title('کدوم‌ها رو', 'داری؟', sub: 'روی گیاه‌هایی که خونه داری بزن. بقیه رو بعداً با عکس اضافه کن.'),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.78,
          children: [
            for (final id in _pickable)
              if (app.plants.byId(id) case final Plant p) _PickTile(p, picked.contains(id), () {
                HapticFeedback.selectionClick();
                setState(() => picked.contains(id) ? picked.remove(id) : picked.add(id));
              }),
          ],
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Text('گربه یا سگ داری؟', style: T.callout.copyWith(fontWeight: FontWeight.w700, color: Colors.white))),
          _chip('آره', pets == true, () => setState(() => pets = true)),
          const SizedBox(width: 8),
          _chip('نه', pets == false, () => setState(() => pets = false)),
        ]),
        AnimatedSize(
          duration: Motion.d(context, Motion.medium),
          child: pets == true && toxic > 0
              ? Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: ShapeDecoration(color: g.dangerBg, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(14))),
                  child: Text('${fa(toxic)} تا از گیاه‌هایی که انتخاب کردی برای سگ و گربه سمی‌ان (ASPCA). جایی بذارشون که دستشون نرسه.',
                      style: T.footnote.copyWith(color: g.dangerFg, height: 1.7)),
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 12),
      ]),
    );
  }

  ShapeDecoration _chipDeco(bool on, double r) => ShapeDecoration(color: on ? Colors.white : const Color(0x1FFFFFFF), shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(r), side: BorderSide(color: on ? Colors.white : const Color(0x33FFFFFF))));

  Widget _chip(String text, bool on, VoidCallback onTap) {
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      label: text,
      child: AnimatedContainer(
        duration: Motion.d(context, Motion.medium),
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.center,
        decoration: _chipDeco(on, 22),
        child: Text(text, style: T.footnote.copyWith(color: on ? _tealB : Colors.white, fontWeight: FontWeight.w700)),
      ),
    );
  }

  // ───────────── ۶ یادآور ─────────────

  Widget _remind() {
        final t = _times[time];
    final clock = '${fa(t.$1)}:${t.$2 == 0 ? '۰۰' : fa(t.$2)}';
    final first = picked.isNotEmpty ? App.I.plants.byId(picked.first)?.nameFa : null;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 12),
        Container(
          height: 280,
          decoration: ShapeDecoration(shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(34)), gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFDDE6CF), Color(0xFFEAF6EF)])),
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            AnimatedSwitcher(
              duration: Motion.d(context, Motion.medium),
              child: Text(clock, key: ValueKey(clock), style: T.thin.copyWith(fontSize: 46, color: const Color(0xFF143628), height: 1.1)),
            ),
            Text(todayFa(), style: T.caption.copyWith(color: const Color(0xFF143628))),
            const SizedBox(height: 14),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Motion.d(context, const Duration(milliseconds: 700)),
              curve: Motion.spring,
              builder: (_, v, c) => Transform.translate(offset: Offset(0, (1 - v) * -60), child: Opacity(opacity: v.clamp(0, 1).toDouble(), child: c)),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: ShapeDecoration(color: const Color(0xEBFFFFFF), shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22)), shadows: G.softShadow),
                child: Row(children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: ShapeDecoration(color: G.leaf, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Icon(Ph.leafFill, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('$appNameFa · $clock', style: T.footnote.copyWith(fontWeight: FontWeight.w800)),
                      Text('${first ?? 'مونسترا'} امروز نوبتشه. خاکش رو چک می‌کنی؟',
                          style: T.footnote.copyWith(color: const Color(0xFF4D4D49))),
                    ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              for (final a in const ['چک می‌کنم', 'فردا']) ...[
                if (a == 'فردا') const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(color: const Color(0xBFFFFFFF), shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(14))),
                    child: Text(a, style: T.footnote.copyWith(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ]),
          ]),
        ),
        const SizedBox(height: 18),
        _title('دیگه هیچ آبیاری‌ای', 'یادت نمی‌ره', sub: 'روزی حداکثر یک اعلان، اونم فقط روزهایی که یه گیاه نوبتشه. کی بهت بگیم؟'),
        const SizedBox(height: 12),
        Row(children: [
          for (var i = 0; i < _times.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Pressable(
                onTap: () => setState(() => time = i),
                scale: 0.94,
                label: _times[i].$3,
                child: AnimatedContainer(
                  duration: Motion.d(context, Motion.medium),
                  height: 64,
                  decoration: _chipDeco(i == time, 18),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('${fa(_times[i].$1)}:${_times[i].$2 == 0 ? '۰۰' : fa(_times[i].$2)}',
                        style: T.callout.copyWith(fontWeight: FontWeight.w800, color: i == time ? _tealB : Colors.white, height: 1.3)),
                    Text(_times[i].$3, style: T.caption.copyWith(fontSize: 11, color: i == time ? _tealB.withOpacity(0.7) : _white70)),
                  ]),
                ),
              ),
            ),
          ],
        ]),
      ]),
    );
  }

  // ───────────── ۷ آماده ─────────────

  Widget _done() {
    final g = G.of(context);
    final shelf = picked.take(3).toList();
    final t = _times[time];
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 12),
        Container(
          height: 330,
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(34))),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            if (page == _pages - 1) const Positioned.fill(child: _Confetti()),
            Align(alignment: const Alignment(0, -0.85), child: Illus(Ill.sparkles, size: 96, float: true)),
            Positioned(
              left: 24,
              right: 24,
              bottom: 64,
              child: Container(height: 10, decoration: ShapeDecoration(color: const Color(0xFFE9E4D8), shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(5)))),
            ),
            Positioned(
              left: 30,
              right: 30,
              bottom: 72,
              height: 130,
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (shelf.isEmpty)
                  Text('گیاه‌هات این‌جا می‌شینن', style: T.footnote.copyWith(color: G.faint))
                else
                  for (var i = 0; i < shelf.length; i++)
                    _PopIn(delay: 200 + i * 250, child: SizedBox(width: 86, height: 124, child: PlantFigure(shelf[i]))),
              ]),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (shelf.isNotEmpty) ...[
                  _pill('${fa(picked.length)} گیاه با برنامه‌ی آب', g.waterBg, g.waterFg),
                  const SizedBox(width: 8),
                ],
                _pill('یادآور ساعت ${fa(t.$1)}:${t.$2 == 0 ? '۰۰' : fa(t.$2)}', g.mint, const Color(0xFF1B4332)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        _title(picked.isEmpty ? 'همه چی' : 'باغچه‌ت', 'آماده‌ست',
            size: 36,
            sub: picked.isEmpty
                ? 'اولین گیاهت رو با یه عکس اضافه کن تا برنامه‌ی آب و نورش ساخته بشه.'
                : '${fa(picked.length)} گیاه با برنامه‌ی آب و نور شخصی. هر روز فقط کارهای همون روز رو نشونت می‌دیم.'),
      ]),
    );
  }

  Widget _pill(String text, Color bg, Color fg) => Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: ShapeDecoration(color: bg, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(16))),
        child: Text(text, style: T.caption.copyWith(color: fg, fontWeight: FontWeight.w800)),
      );
}

// ───────────── اجزای کوچک ─────────────

class _PickTile extends StatelessWidget {
  final Plant p;
  final bool on;
  final VoidCallback onTap;
  const _PickTile(this.p, this.on, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: on,
      child: Pressable(
        onTap: onTap,
        scale: 0.93,
        haptic: false,
        label: p.nameFa,
        child: AnimatedContainer(
          duration: Motion.d(context, Motion.medium),
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
          decoration: ShapeDecoration(gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: on ? const [Color(0x4D95D5B2), Color(0x1F95D5B2)] : const [Color(0x33FFFFFF), Color(0x12FFFFFF)]), shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: on ? _mint : const Color(0x33FFFFFF), width: on ? 2 : 1))),
          child: Stack(children: [
            Column(children: [
              Expanded(
                child: AnimatedScale(
                  scale: on ? 1.08 : 1,
                  duration: Motion.d(context, Motion.medium),
                  curve: Motion.spring,
                  child: PlantFigure(p.id, shadow: false),
                ),
              ),
              const SizedBox(height: 4),
              Text(p.nameFa, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.caption.copyWith(fontWeight: FontWeight.w700, color: Colors.white)),
            ]),
            if (on)
              Positioned(
                top: 0,
                left: 0,
                child: _PopIn(
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(color: Color(0xFF40916C), shape: BoxShape.circle),
                    child: const Icon(Ph.check, size: 15, color: Colors.white),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _ScanResult extends StatelessWidget {
  final Plant p;
  const _ScanResult(this.p);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return _PopIn(
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(26)), shadows: G.softShadow),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(p.nameFa, style: T.title2.copyWith(fontWeight: FontWeight.w900))),
            Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: ShapeDecoration(color: g.mint, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(14))),
              child: Text('شناسایی شد', style: T.caption.copyWith(color: const Color(0xFF1B4332), fontWeight: FontWeight.w800)),
            ),
          ]),
          LtrText(p.scientificName, style: T.footnote.copyWith(color: G.faint, fontStyle: FontStyle.italic)),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            Tag(p.lightFa, g.warnBg, g.warnFg),
            Tag(p.waterShortFa, g.waterBg, g.waterFg),
            ...plantTags(context, p).skip(1),
          ]),
          const SizedBox(height: 10),
          Text('از بیش از صد گیاه آپارتمانی، با راهنمای منبع‌دار', style: T.caption.copyWith(color: g.muted)),
        ]),
      ),
    );
  }
}

class _PopIn extends StatelessWidget {
  final Widget child;
  final int delay;
  const _PopIn({required this.child, this.delay = 0});

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    final total = 450 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: const Cubic(0.2, 0.9, 0.3, 1.5)),
      builder: (_, v, c) => Opacity(opacity: v.clamp(0, 1).toDouble(), child: Transform.scale(scale: 0.4 + 0.6 * v, child: c)),
      child: child,
    );
  }
}

class _ScanLine extends StatefulWidget {
  const _ScanLine();
  @override
  State<_ScanLine> createState() => _ScanLineState();
}

class _ScanLineState extends State<_ScanLine> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Align(
          alignment: Alignment(0, -0.85 + 1.7 * Curves.easeInOut.transform(_c.value)),
          child: Container(
            height: 3,
            margin: const EdgeInsets.symmetric(horizontal: 28),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0x0095D5B2), Color(0xFF95D5B2), Color(0x0095D5B2)]),
              boxShadow: [BoxShadow(color: Color(0xFF95D5B2), blurRadius: 18)],
            ),
          ),
        ),
      );
}

class _Corners extends CustomPainter {
  const _Corners();
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const m = 22.0, l = 34.0, r = 12.0;
    for (final (x, y, sx, sy) in [(m, m, 1.0, 1.0), (s.width - m, m, -1.0, 1.0), (m, s.height - m, 1.0, -1.0), (s.width - m, s.height - m, -1.0, -1.0)]) {
      final path = Path()
        ..moveTo(x, y + sy * l)
        ..lineTo(x, y + sy * r)
        ..quadraticBezierTo(x, y, x + sx * r, y)
        ..lineTo(x + sx * l, y);
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_Corners o) => false;
}

/// کاغذرنگی جشن پایان (یک بار)
class _Confetti extends StatefulWidget {
  const _Confetti();
  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!Motion.reduced(context) && !_c.isAnimating && _c.value == 0) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: AnimatedBuilder(animation: _c, builder: (_, __) => CustomPaint(painter: _ConfettiPainter(_c.value))));
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  _ConfettiPainter(this.t);
  static const _cols = [Color(0xFF2D6A4F), Color(0xFF95D5B2), Color(0xFF5FA8D8), Color(0xFFFFC94D), Color(0xFFF2B8A8)];

  @override
  void paint(Canvas canvas, Size s) {
    if (t == 0 || t == 1) return;
    final o = Offset(s.width / 2, s.height * 0.45);
    for (var i = 0; i < 28; i++) {
      final a = i * 2.39996; // زاویه‌ی طلایی برای پخش یکنواخت
      final speed = 120 + (i * 37 % 90);
      final d = Curves.easeOut.transform(t) * speed;
      final p = o + Offset(math.cos(a) * d, math.sin(a) * d - 60 * t + 140 * t * t);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(t * 9 + i);
      canvas.drawRRect(RRect.fromLTRBR(-4, -6, 4, 6, const Radius.circular(2)),
          Paint()..color = _cols[i % _cols.length].withOpacity((1 - t).clamp(0, 1).toDouble()));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter o) => o.t != t;
}

/// کارت شیشه‌ی مات روی زمینه‌ی سبزآبی
class _Frost extends StatelessWidget {
  final Widget child;
  const _Frost({required this.child});

  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            decoration: ShapeDecoration(shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(30), side: BorderSide(color: const Color(0x38FFFFFF))), gradient: const LinearGradient(
                  begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0x33FFFFFF), Color(0x12FFFFFF)])),
            child: child,
          ),
        ),
      );
}

/// برچسب توضیحی: نقطه، خط راهنما و یک قرص رنگی؛ با تأخیر ظاهر می‌شود
class _Note extends StatelessWidget {
  final String text;
  final Color color;
  final int delay;
  final bool dotEnd; // نقطه سمت چپ قرص (برای برچسب‌های سمت راست تصویر)
  final bool ltrName;
  const _Note(this.text, this.color, {this.delay = 0, this.dotEnd = false, this.ltrName = false});

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0x33FFFFFF), spreadRadius: 4)],
      ),
    );
    final line = Container(width: 28, height: 1, color: const Color(0xB3FFFFFF));
    final pill = Container(
      constraints: const BoxConstraints(maxWidth: 190),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: ShapeDecoration(color: color, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(9))),
      child: Text(text,
          maxLines: 2,
          textDirection: ltrName ? null : TextDirection.rtl,
          style: T.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFF0F2A1F), height: 1.4)),
    );
    // در RTL اولین فرزند سمت راست است
    final row = Row(mainAxisSize: MainAxisSize.min, children: dotEnd ? [pill, line, dot] : [dot, line, pill]);
    return _PopIn(delay: delay, child: Semantics(label: text, child: row));
  }
}

/// شناوری آرام (با «کاهش حرکت» ثابت)
class _Float extends StatefulWidget {
  final Widget child;
  const _Float({required this.child});
  @override
  State<_Float> createState() => _FloatState();
}

class _FloatState extends State<_Float> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 5000));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!Motion.reduced(context) && !_c.isAnimating) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, c) => Transform.translate(offset: Offset(0, -8 * Curves.easeInOut.transform(_c.value)), child: c),
        child: widget.child,
      );
}
