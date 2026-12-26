import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/plant.dart';
import '../data/extras.dart' show normalizeFa;
import '../data/zones.dart';
import '../ui/feature_intro.dart';
import '../ui/intros.dart';
import '../ui/kit.dart';
import '../ui/ph.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import 'library.dart' show PlantCard;

/// انتخاب شهر و نمایش زون سرمایی آن + گیاه‌هایی که زمستانش را بیرون تحمل می‌کنند
class ZoneScreen extends StatefulWidget {
  const ZoneScreen({super.key});
  @override
  State<ZoneScreen> createState() => _ZoneScreenState();
}

class _ZoneScreenState extends State<ZoneScreen> {
  final _q = TextEditingController();
  String? busyCity;
  String? error;
  bool pickCity = false;

  @override
  void initState() {
    super.initState();
    pickCity = App.I.prefs.zone == null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) FeatureIntro.once(context, 'zone', zoneIntro(), doneLabel: 'انتخاب شهر');
    });
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _choose(IranCity c) async {
    setState(() {
      busyCity = c.name;
      error = null;
    });
    try {
      final r = await ZoneService.compute(c.lat, c.lon);
      App.I.prefs.setZone(r.zone, city: c.name, avgMinC: r.avgMinC);
      App.I.touch();
      if (!mounted) return;
      setState(() {
        busyCity = null;
        pickCity = false;
        _q.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busyCity = null;
        error = e is ZoneError
            ? '${e.message}. اینترنت رو چک کن و دوباره بزن، یا زونت رو از پایین دستی انتخاب کن.'
            : 'به سرور داده‌ی اقلیمی وصل نشدیم. اینترنت رو چک کن و دوباره بزن، یا زونت رو از پایین دستی انتخاب کن.';
      });
    }
  }

  void _manual(double z) {
    App.I.prefs.setZone(z);
    App.I.touch();
    setState(() {
      pickCity = false;
      error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final prefs = App.I.prefs;
    final zone = prefs.zone;
    return KPage(
        title: 'زون سرمایی',
        action: KIconButton(Ph.question, 'راهنمای زون', () => FeatureIntro.show(context, zoneIntro(), doneLabel: 'فهمیدم')),
        children: [
      Text(
        'زون سرمایی نشون می‌ده زمستان شهرت معمولاً تا چه دمایی سرد می‌شه. با زون شهرت می‌فهمی کدوم گیاه می‌تونه کل سال توی حیاط یا بالکن باز بمونه و کدوم باید زمستون بیاد داخل.',
        style: KT.s.copyWith(color: K.mutedFg),
      ),
      const SizedBox(height: 16),
      if (zone != null && !pickCity) ...[
        _ZoneCard(zone: zone, onChange: () => setState(() => pickCity = true)),
        const SizedBox(height: 22),
        _Suitable(zone: zone),
      ] else
        ..._picker(zone),
    ]);
  }

  List<Widget> _picker(double? current) {
    final q = normalizeFa(_q.text.trim());
    final cities = [for (final c in iranCities) if (q.isEmpty || normalizeFa(c.name).contains(q)) c];
    return [
      KSection('شهرت کجاست؟', meta: current != null ? 'انصراف' : null, onMeta: current != null ? () => setState(() => pickCity = false) : null),
      const SizedBox(height: 10),
      KField(controller: _q, hint: 'اسم شهر…', onChanged: (_) => setState(() {})),
      if (error != null) ...[
        const SizedBox(height: 10),
        KNote(error!, icon: Ph.warningCircle, tone: Tone.clay),
      ],
      const SizedBox(height: 10),
      GroupedSection(dividerInset: 16, rows: [
        for (final c in cities)
          ListRow(
            title: c.name,
            trailing: busyCity == c.name
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : null,
            onTap: busyCity == null ? () => _choose(c) : null,
          ),
        if (cities.isEmpty) const ListRow(title: 'این شهر توی فهرست نیست', subtitle: 'نزدیک‌ترین شهر رو انتخاب کن یا زون رو دستی بزن'),
      ]),
      const SizedBox(height: 22),
      const KSection('یا زونت رو دستی انتخاب کن'),
      const SizedBox(height: 4),
      Text('اگه روستا یا ارتفاعی زندگی می‌کنی که با مرکز شهر فرق داره، یا زونت رو از جای دیگه می‌دونی.', style: KT.x.copyWith(color: K.mutedFg)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final z in Zones.choices) KChip(Zones.label(z), selected: current == z && App.I.prefs.zoneCity.isEmpty, onTap: () => _manual(z)),
      ]),
      const SizedBox(height: 18),
      const KNote(
        'زون هر شهر از میانگین سردترین دمای هر سال در سال‌های ۱۹۹۱ تا ۲۰۲۰ حساب می‌شه (داده‌ی اقلیمی ERA5 کوپرنیکوس، از Open-Meteo). '
        'این داده برای مرکز شهره و تقریبیه؛ ارتفاع، دره‌ها و حیاط‌های محصور می‌تونن نیم زون سردتر یا گرم‌تر باشن.',
        icon: Ph.info,
      ),
    ];
  }
}

class _ZoneCard extends StatelessWidget {
  final double zone;
  final VoidCallback onChange;
  const _ZoneCard({required this.zone, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final prefs = App.I.prefs;
    final avg = prefs.zoneAvgMinC;
    return KCard(
      color: K.primary,
      border: null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Ph.snowflake, color: K.onPrimary, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(prefs.zoneCity.isEmpty ? 'زون انتخابی شما' : 'زون ${prefs.zoneCity}',
                style: KT.pb.copyWith(color: K.onPrimary)),
          ),
          TextButton(onPressed: onChange, child: Text('تغییر شهر', style: KT.xb.copyWith(color: K.leafBright))),
        ]),
        const SizedBox(height: 6),
        Text('زون ${Zones.label(zone)}', style: KT.display.copyWith(color: K.onPrimary, fontSize: 40)),
        const SizedBox(height: 4),
        Text(
          avg != null
              ? 'به‌طور میانگین سردترین شب سال حدود ${Zones.tempFa(avg)} درجه است.'
              : 'سردترین شب سال معمولاً بین ${Zones.tempRangeFa(zone)} است.',
          style: KT.s.copyWith(color: K.onPrimary.withOpacity(0.8)),
        ),
      ]),
    );
  }
}

/// گیاه‌هایی که زمستان این زون را بیرون تحمل می‌کنند
class _Suitable extends StatelessWidget {
  final double zone;
  const _Suitable({required this.zone});

  @override
  Widget build(BuildContext context) {
    final all = App.I.plants.all;
    final ok = [for (final p in all) if (p.fitFor(zone) == ZoneFit.outdoor) p];
    final edge = [for (final p in all) if (p.fitFor(zone) == ZoneFit.borderline) p];
    final unknown = all.where((p) => !p.hasZone).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      KSection('کل سال توی حیاط می‌مونن', meta: '${fa(ok.length)} گونه'),
      const SizedBox(height: 4),
      Text(
        'این گیاه‌ها سرمای زمستان ${App.I.prefs.zoneWhereFa} رو تحمل می‌کنن. بقیه می‌تونن تابستون بیرون باشن ولی زمستون باید بیان داخل.'
        '${unknown > 0 ? ' برای ${fa(unknown)} گیاه منبع معتبری برای زون پیدا نکردیم.' : ''}',
        style: KT.x.copyWith(color: K.mutedFg),
      ),
      const SizedBox(height: 10),
      const KNote('زون فقط سرمای زمستان رو نشون می‌ده. آفتاب تند و گرمای تابستون رو از بخش نور هر گیاه ببین؛ خیلی از این‌ها توی تابستون‌های داغ سایه‌ی بعدازظهر می‌خوان.',
          icon: Ph.sun, tone: Tone.sun),
      const SizedBox(height: 12),
      _grid(ok),
      if (edge.isNotEmpty) ...[
        const SizedBox(height: 22),
        KSection('مرزی؛ با محافظت', meta: '${fa(edge.length)} گونه'),
        const SizedBox(height: 4),
        Text('کنار دیوار رو به جنوب، دور از باد و با پوشش در شب‌های یخبندان شاید زمستون رو بگذرونن.',
            style: KT.x.copyWith(color: K.mutedFg)),
        const SizedBox(height: 12),
        _grid(edge),
      ],
    ]);
  }

  Widget _grid(List<Plant> list) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.72,
        ),
        itemCount: list.length,
        itemBuilder: (_, i) => PlantCard(list[i]),
      );
}
