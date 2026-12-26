import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/extras.dart' show normalizeFa;
import '../data/zones.dart';
import '../ui/feature_intro.dart';
import '../ui/intros.dart';
import '../ui/kit.dart';
import '../ui/ph.dart';
import '../util/fa.dart';
import 'library.dart' show PlantCard;

/// زون سرمایی شهر کاربر و گیاه‌هایی که زمستانش را بیرون تحمل می‌کنند
class ZoneScreen extends StatefulWidget {
  const ZoneScreen({super.key});
  @override
  State<ZoneScreen> createState() => _ZoneScreenState();
}

class _ZoneScreenState extends State<ZoneScreen> {
  int tab = 0;
  bool showAll = false;
  bool refreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await FeatureIntro.once(context, 'zone', zoneIntro(), doneLabel: 'انتخاب شهر');
      if (!mounted) return;
      if (App.I.prefs.zone == null) {
        _pick();
      } else if (App.I.prefs.zoneStale) {
        _refresh();
      }
    });
  }

  /// زون‌هایی که با روش قدیمی (بدون اصلاح ایستگاه) حساب شده بودند، بی‌صدا دوباره حساب می‌شوند
  Future<void> _refresh() async {
    final name = App.I.prefs.zoneCity;
    final c = iranCities.where((c) => c.name == name).firstOrNull;
    if (c == null) return;
    setState(() => refreshing = true);
    try {
      final r = await ZoneService.compute(c.lat, c.lon);
      App.I.prefs.setZone(r.zone, city: c.name, avgMinC: r.avgMinC);
      App.I.touch();
    } catch (_) {}
    if (mounted) setState(() => refreshing = false);
  }

  Future<void> _pick() async {
    await showKSheet<void>(context, (_) => const _CityPicker(), scroll: false);
    if (mounted) setState(() => showAll = false);
  }

  @override
  Widget build(BuildContext context) {
    final zone = App.I.prefs.zone;
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) => KPage(
        title: 'زون سرمایی',
        action: KIconButton(Ph.info, 'این عدد یعنی چی؟', () => _showInfo(context)),
        children: zone == null
            ? [_EmptyHero(onPick: _pick)]
            : [
                _Hero(zone: zone, refreshing: refreshing, onChange: _pick),
                const SizedBox(height: 20),
                ..._plants(zone),
              ],
      ),
    );
  }

  List<Widget> _plants(double zone) {
    final all = App.I.plants.all;
    final groups = [
      [for (final p in all) if (p.fitFor(zone) == ZoneFit.outdoor) p],
      [for (final p in all) if (p.fitFor(zone) == ZoneFit.borderline) p],
      [for (final p in all) if (p.fitFor(zone) == ZoneFit.indoorWinter) p],
    ];
    const hints = [
      (Ph.checkCircleFill, Tone.leaf, 'کل سال توی حیاط و بالکن می‌مونن'),
      (Ph.warningCircle, Tone.sun, 'کنار دیوار آفتابی و با پوشش در شب‌های یخبندان'),
      (Ph.houseFill, Tone.clay, 'تابستون بیرون، زمستون بیاد داخل'),
    ];
    final list = groups[tab];
    final shown = showAll ? list : list.take(8).toList();
    final h = hints[tab];
    final unknown = all.where((p) => !p.hasZone).length;
    return [
      KSegmented(
        ['بیرون ${fa(groups[0].length)}', 'با محافظت ${fa(groups[1].length)}', 'داخل ${fa(groups[2].length)}'],
        index: tab,
        onChanged: (i) => setState(() {
          tab = i;
          showAll = false;
        }),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Icon(h.$1, size: 18, color: h.$2.fg),
        const SizedBox(width: 6),
        Expanded(child: Text(h.$3, style: KT.sm.copyWith(color: K.fgAlt))),
      ]),
      const SizedBox(height: 12),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Text('توی این دسته گیاهی نداریم', textAlign: TextAlign.center, style: KT.s.copyWith(color: K.mutedFg)),
        )
      else
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          itemCount: shown.length,
          itemBuilder: (_, i) => PlantCard(shown[i]),
        ),
      if (list.length > shown.length) ...[
        const SizedBox(height: 14),
        KButton('همه‌ی ${fa(list.length)} گونه', () => setState(() => showAll = true), variant: KVariant.secondary, icon: Ph.caretDown),
      ],
      if (unknown > 0) ...[
        const SizedBox(height: 18),
        Text('برای ${fa(unknown)} گیاه هنوز منبع معتبری برای زون پیدا نکردیم.',
            textAlign: TextAlign.center, style: KT.x.copyWith(color: K.mutedFg)),
      ],
    ];
  }
}

// ───────────── کارت اصلی ─────────────

const _scale = [Color(0xFF6C9BE0), Color(0xFF8FD3E8), Color(0xFFB9E3A0), Color(0xFFF3C969), Color(0xFFE88A5C)];

BoxDecoration get _heroDeco => const BoxDecoration(
      borderRadius: BorderRadius.all(Radius.circular(28)),
      gradient: LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF173A2A), K.night],
      ),
    );

class _Hero extends StatelessWidget {
  final double zone;
  final bool refreshing;
  final VoidCallback onChange;
  const _Hero({required this.zone, required this.refreshing, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final prefs = App.I.prefs;
    final avg = prefs.zoneAvgMinC;
    final label = Zones.label(zone);
    return Container(
      decoration: _heroDeco,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _CityPill(prefs.zoneCity.isEmpty ? 'زون دستی' : prefs.zoneCity, onChange),
          const Spacer(),
          if (refreshing)
            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: K.leafBright))
          else
            const Icon(Ph.snowflake, color: K.leafBright, size: 22),
        ]),
        const SizedBox(height: 18),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(label, style: KT.display.copyWith(color: K.cream, fontSize: 68, height: 1.0)),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('زون سرمایی', style: KT.xb.copyWith(color: K.leafBright)),
                const SizedBox(height: 2),
                Text(
                  avg != null ? 'سردترین شب سال حدود ${Zones.tempFa(avg)}°' : 'سردترین شب ${Zones.tempRangeFa(zone)}',
                  style: KT.sm.copyWith(color: K.cream.withOpacity(0.85)),
                ),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 18),
        _ZoneScale(zone: zone),
      ]),
    );
  }
}

/// دکمه‌ی شهر: کاملاً دیده می‌شود و معلوم است که قابل لمس است
class _CityPill extends StatelessWidget {
  final String city;
  final VoidCallback onTap;
  const _CityPill(this.city, this.onTap);

  @override
  Widget build(BuildContext context) => KTap(
        label: 'تغییر شهر',
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
          decoration: ShapeDecoration(color: K.cream, shape: const StadiumBorder()),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Ph.mapPinFill, size: 16, color: K.primaryStrong),
            const SizedBox(width: 6),
            Text(city, style: KT.sb.copyWith(color: K.fg, height: 1.2)),
            const SizedBox(width: 8),
            Text('تغییر', style: KT.xb.copyWith(color: K.primaryStrong, height: 1.2)),
            const SizedBox(width: 2),
            const Icon(Ph.caretDown, size: 14, color: K.primaryStrong),
          ]),
        ),
      );
}

/// نوار زون ۴ تا ۱۲ با نشانگر زون کاربر (در راست‌به‌چپ سرد در راست)
class _ZoneScale extends StatelessWidget {
  final double zone;
  const _ZoneScale({required this.zone});

  @override
  Widget build(BuildContext context) {
    final at = ((zone - 4) / 8.5).clamp(0.0, 1.0);
    return LayoutBuilder(builder: (_, c) {
      final w = c.maxWidth;
      return Column(children: [
        SizedBox(
          height: 22,
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.centerRight, children: [
            Container(
              height: 8,
              decoration: const ShapeDecoration(
                shape: StadiumBorder(),
                gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: _scale),
              ),
            ),
            Positioned(
              right: (w - 22) * at,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: K.cream,
                  border: Border.all(color: K.night, width: 4),
                  boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 8)],
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Text('سردتر · ۴', style: KT.x.copyWith(color: K.cream.withOpacity(0.6))),
          const Spacer(),
          Text('۱۲ · گرم‌تر', style: KT.x.copyWith(color: K.cream.withOpacity(0.6))),
        ]),
      ]);
    });
  }
}

class _EmptyHero extends StatelessWidget {
  final VoidCallback onPick;
  const _EmptyHero({required this.onPick});

  @override
  Widget build(BuildContext context) => Container(
        decoration: _heroDeco,
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Ph.snowflake, color: K.leafBright, size: 30),
          const SizedBox(height: 14),
          Text('زمستون شهرت چقدر سرده؟', style: KT.h2.copyWith(color: K.cream)),
          const SizedBox(height: 6),
          Text('شهرت رو بزن تا ببینی کدوم گیاه کل سال بیرون می‌مونه.', style: KT.s.copyWith(color: K.cream.withOpacity(0.8))),
          const SizedBox(height: 18),
          const _ZoneScale(zone: 8),
          const SizedBox(height: 20),
          KButton('انتخاب شهر', onPick, icon: Ph.mapPinFill),
        ]),
      );
}

// ───────────── راهنما ─────────────

void _showInfo(BuildContext context) {
  showKSheet<void>(context, (c) {
    Widget item(IconData i, Tone t, String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            KGlyph(i, tone: t, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: KT.sb),
                Text(body, style: KT.x.copyWith(color: K.mutedFg)),
              ]),
            ),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('زون سرمایی یعنی چی؟', style: KT.h3),
      const SizedBox(height: 6),
      Text('میانگین سردترین شب هر سال، در یک عدد. هر نیم‌زون ۲٫۸ درجه فرق دارد؛ عدد کمتر یعنی زمستان سردتر.',
          style: KT.s.copyWith(color: K.mutedFg)),
      const SizedBox(height: 18),
      item(Ph.checkCircleFill, Tone.leaf, 'بیرون', 'زون شهرت در محدوده‌ی تحمل گیاهه؛ کل سال توی خاک یا گلدون بیرون می‌مونه.'),
      item(Ph.warningCircle, Tone.sun, 'با محافظت', 'تا نیم زون سردتر از تحمل گیاه. کنار دیوار رو به جنوب، دور از باد و با پوشش شبانه.'),
      item(Ph.houseFill, Tone.clay, 'داخل', 'زمستون شهرت براش سرده؛ قبل از اولین یخبندان بیاد داخل.'),
      item(Ph.sun, Tone.sun, 'تابستون جدا حساب می‌شه', 'زون فقط سرما رو می‌گه. آفتاب و گرمای تابستون رو از بخش نور هر گیاه ببین.'),
      item(Ph.plant, Tone.water, 'گلدون سردتر از زمینه', 'ریشه‌ی گلدون زودتر یخ می‌زنه؛ برای گلدون بیرون یک زون سخت‌گیرتر باش.'),
      const SizedBox(height: 4),
      const KNote(
        'زون از داده‌ی روزانه‌ی ERA5 کوپرنیکوس (Open-Meteo) در سال‌های ۱۹۹۱ تا ۲۰۲۰ حساب و با نرمال نزدیک‌ترین ایستگاه سازمان هواشناسی اصلاح می‌شه. '
        'عدد برای مرکز شهره؛ ارتفاع و حیاط محصور می‌تونن نیم زون فرق بدن. اگه زونت رو دقیق‌تر می‌دونی، از «تغییر» دستی انتخابش کن.',
        icon: Ph.info,
      ),
    ]);
  });
}

// ───────────── انتخاب شهر ─────────────

class _CityPicker extends StatefulWidget {
  const _CityPicker();
  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  final _q = TextEditingController();
  String? busy, error;
  bool manual = false;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _choose(IranCity c) async {
    setState(() {
      busy = c.name;
      error = null;
    });
    try {
      final r = await ZoneService.compute(c.lat, c.lon);
      App.I.prefs.setZone(r.zone, city: c.name, avgMinC: r.avgMinC);
      App.I.touch();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = null;
        error = '${e is ZoneError ? e.message : 'به سرور داده‌ی اقلیمی وصل نشدیم'}. اینترنت رو چک کن و دوباره بزن.';
      });
    }
  }

  void _manual(double z) {
    App.I.prefs.setZone(z);
    App.I.touch();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = App.I.prefs;
    final q = normalizeFa(_q.text.trim());
    final cities = [for (final c in iranCities) if (q.isEmpty || normalizeFa(c.name).contains(q)) c];
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(manual ? 'زونت رو انتخاب کن' : 'شهرت کجاست؟', style: KT.h3)),
        TextButton(
          onPressed: () => setState(() => manual = !manual),
          child: Text(manual ? 'انتخاب با شهر' : 'زونم رو می‌دونم', style: KT.sb.copyWith(color: K.primaryStrong)),
        ),
      ]),
      const SizedBox(height: 10),
      if (manual) ...[
        Text('برای روستا، ارتفاع یا وقتی زونت رو از جای دیگه می‌دونی.', style: KT.x.copyWith(color: K.mutedFg)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final z in Zones.choices)
            KChip(Zones.label(z), selected: prefs.zone == z && prefs.zoneCity.isEmpty, onTap: () => _manual(z)),
        ]),
        const SizedBox(height: 8),
      ] else ...[
        KField(controller: _q, hint: 'جستجوی شهر', onChanged: (_) => setState(() {})),
        if (error != null) ...[
          const SizedBox(height: 10),
          KNote(error!, icon: Ph.warningCircle, tone: Tone.clay),
        ],
        const SizedBox(height: 8),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: cities.isEmpty ? 1 : cities.length,
            itemBuilder: (_, i) {
              if (cities.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text('پیدا نشد؛ نزدیک‌ترین شهر رو بزن یا زونت رو دستی انتخاب کن.',
                      textAlign: TextAlign.center, style: KT.s.copyWith(color: K.mutedFg)),
                );
              }
              final c = cities[i];
              final on = prefs.zoneCity == c.name;
              return KTap(
                label: c.name,
                onTap: busy == null ? () => _choose(c) : null,
                scale: 0.99,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: ShapeDecoration(color: on ? K.secondary : K.card, shape: kShape(16)),
                  child: Row(children: [
                    Icon(Ph.mapPinFill, size: 18, color: on ? K.primaryStrong : K.mutedFg),
                    const SizedBox(width: 10),
                    Expanded(child: Text(c.name, style: on ? KT.sb : KT.sm)),
                    if (busy == c.name)
                      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    else if (on)
                      Text('زون ${Zones.label(prefs.zone ?? 0)}', style: KT.xb.copyWith(color: K.primaryStrong)),
                  ]),
                ),
              );
            },
          ),
        ),
      ],
    ]);
  }
}
