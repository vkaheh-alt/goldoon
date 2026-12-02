import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/plant.dart';
import '../routes.dart';
import '../ui/glass.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';

class SpeciesScreen extends StatelessWidget {
  final String id;
  const SpeciesScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final p = App.I.plants.byId(id);
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: StateMessage(Icons.air_rounded, 'این گیاه در دانشنامه نیست', 'شاید از نسخه‌ی جدید دانشنامه حذف شده. از جستجو پیداش کن.'),
        ),
      );
    }
    return _SpeciesBody(p);
  }
}

class _SpeciesBody extends StatelessWidget {
  final Plant p;
  const _SpeciesBody(this.p);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final credit = App.I.plants.credit(p.id);
    final hasPets = App.I.prefs.hasPets;
    final top = MediaQuery.of(context).padding.top;

    final care = <Widget>[
      ListRow(
          title: 'نور',
          leading: const RowIcon(Icons.wb_sunny_outlined, Color(0xFFFF9F0A)),
          value: '${fa(p.luxTargetMin)} تا ${fa(p.luxTargetMax)} لوکس'),
      ListRow(title: 'آب', leading: const RowIcon(Icons.water_drop_rounded, Color(0xFF0A84FF)), value: p.waterShortFa),
      ListRow(
          title: 'دما',
          leading: const RowIcon(Icons.thermostat_rounded, Color(0xFFFF453A)),
          value: p.tempMinC != null ? 'حداقل ${fa(p.tempMinC!)}°' : (p.tempNoteFa.isNotEmpty ? p.tempNoteFa.replaceFirst('دمای مناسب: ', '') : 'دمای معمول خانه')),
      ListRow(title: 'رطوبت', leading: const RowIcon(Icons.air_rounded, Color(0xFF64D2FF)), value: p.humidityFa ?? '—'),
      ListRow(
        title: 'حیوانات خانگی',
        leading: const RowIcon(Icons.pets_rounded, Color(0xFF8E8E93)),
        value: switch (p.petToxicity) { 'TOXIC' => 'سمی', 'NON_TOXIC' => 'ایمن', _ => 'بررسی نشده' },
        valueColor: switch (p.petToxicity) { 'TOXIC' => g.dangerFg, 'NON_TOXIC' => g.tint, _ => g.warnFg },
      ),
    ];

    final guide = <Widget>[
      _Expandable('آب‌دهی', [
        Text(p.waterRuleFa, style: T.callout),
        Text(
          p.waterClass == 'CUSTOM'
              ? 'فاصله‌ی یادآور طبق منبع: تابستان هر ${fa(p.waterDaysSummer)} روز، زمستان هر ${fa(p.waterDaysWinter)} روز.'
              : 'یادآور اپ برای بررسی خاک: تابستان هر ${fa(p.waterDaysSummer)} روز، زمستان هر ${fa(p.waterDaysWinter)} روز. این فاصله پیشنهاد اپ است؛ همیشه قبل از آب دادن خاک را لمس کن.',
          style: T.footnote.copyWith(color: g.muted),
        ),
      ]),
      _Expandable('نور', [
        Text('بازه‌ی مناسب: ${fa(p.luxTargetMin)} تا ${fa(p.luxTargetMax)} لوکس · ${p.directSunFa}', style: T.callout),
        if (p.luxMin < p.luxTargetMin) Text('کمترین نوری که تحمل می‌کند: حدود ${fa(p.luxMin)} لوکس.', style: T.callout),
        Text('بازه‌ها از دسته‌بندی نور منابع (فوت‌کندل) به لوکس تبدیل شده‌اند. لوکس معیار مستقیم نور مورد استفاده‌ی گیاه (PAR) نیست.',
            style: T.footnote.copyWith(color: g.muted)),
      ]),
      _Expandable('دما و رطوبت', [
        Text((p.tempMinC != null ? 'حداقل دما: ${fa(p.tempMinC!)} درجه. ' : '') + p.tempNoteFa, style: T.callout),
        Text('رطوبت هوا: ${p.humidityFa ?? 'منبع اشاره‌ای نکرده'}', style: T.callout),
      ]),
      if (p.soilFa != null) _Expandable('خاک و گلدان', [Text(p.soilFa!, style: T.callout)]),
      if (p.fertilizerFa != null) _Expandable('کود', [Text(p.fertilizerFa!, style: T.callout)]),
      if (p.propagationFa != null) _Expandable('تکثیر', [Text(p.propagationFa!, style: T.callout)]),
      _Expandable('سمیت برای حیوانات', [Text(p.petToxicityNoteFa, style: T.callout)]),
      if (p.problems.isNotEmpty)
        _Expandable('مشکلات رایج', [
          for (final pr in p.problems)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(pr.symptom, style: T.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                Text('علت: ${pr.cause}', style: T.footnote.copyWith(color: g.muted)),
                Text('راه‌حل: ${pr.fix}', style: T.footnote),
              ]),
            ),
        ]),
      if (p.sources.isNotEmpty || credit != null)
        _Expandable('منابع', [
          for (final s in p.sources) _link(context, s.title, s.url),
          if (credit != null) _link(context, 'عکس: ${credit.artist} — ${credit.license} (ویکی‌مدیا کامنز)', credit.page),
        ]),
    ];

    return Scaffold(
      backgroundColor: g.ground,
      body: Stack(children: [
        // لایه‌ی محتوا
        ListView(padding: EdgeInsets.zero, children: [
          SizedBox(
            height: 430,
            child: Stack(fit: StackFit.expand, children: [
              PlantPhoto(p.id),
              // لایه‌ی تیره‌کننده‌ی بالا برای خوانایی دکمه‌های شیشه‌ی شفاف (قاعده‌ی clear glass)
              const Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x59000000), Color(0x00000000)])),
                  ),
                ),
              ),
              if (credit != null)
                Positioned(
                  left: 14,
                  bottom: 44,
                  right: 80,
                  child: GestureDetector(
                    onTap: () => openUrl(credit.page),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text('Photo: ${credit.artist} · ${credit.license} · Wikimedia Commons',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, color: Color(0xD9FFFFFF), shadows: [Shadow(blurRadius: 4)])),
                    ),
                  ),
                ),
            ]),
          ),
          Transform.translate(
            offset: const Offset(0, -32),
            child: Container(
              decoration: BoxDecoration(color: g.ground, borderRadius: const BorderRadius.vertical(top: Radius.circular(34))),
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 120),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.nameFa, style: T.title1),
                    LtrText(p.scientificName + (p.family.isNotEmpty ? ' · ${p.family}' : ''),
                        style: T.callout.copyWith(color: g.muted, fontStyle: FontStyle.italic)),
                  ]),
                ),
                if (hasPets && p.petToxicity != 'NON_TOXIC') ...[
                  const SizedBox(height: 12),
                  BannerBox(p.petToxicityNoteFa, Icons.pets_rounded, p.toxicPets ? BannerKind.danger : BannerKind.warning),
                ],
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  if (p.difficultyFa != null) Tag('نگهداری ${p.difficultyFa}', g.mint, g.tint),
                  ...plantTags(context, p, long: true),
                ]),
                if (p.descriptionFa.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(p.descriptionFa, style: T.callout.copyWith(color: g.muted)),
                  ),
                ],
                const SizedBox(height: 16),
                GroupedSection(rows: care),
                const SizedBox(height: 12),
                GroupedSection(rows: [
                  ListRow(
                    title: 'تشخیص بیماری و آفت',
                    subtitle: 'با عکس یا چند سؤال؛ همراه روش درمان',
                    leading: const RowIcon(Icons.healing_rounded, Color(0xFFFF9F0A)),
                    onTap: () => openDiagnose(context, speciesId: p.id),
                  ),
                  ListRow(
                    title: 'از گیاه‌پزشک بپرس',
                    subtitle: 'سؤالت درباره‌ی ${p.nameFa} رو با عکس بپرس',
                    leading: const RowIcon(Icons.medical_services_outlined, Color(0xFFFF375F)),
                    onTap: () => openDoctor(context, speciesId: p.id),
                  ),
                ]),
                const SizedBox(height: 22),
                const SectionTitle('راهنمای نگهداری'),
                const SizedBox(height: 10),
                GroupedSection(rows: guide, dividerInset: 16),
                const SizedBox(height: 12),
                Text('اطلاعات از منابع ترویجی دانشگاه‌ها، ASPCA و وبلاگ باغ گل رضوان گردآوری شده و در دست بازبینی کارشناس است.',
                    style: T.caption.copyWith(color: g.muted)),
              ]),
            ),
          ),
        ]),

        // لایه‌ی کنترل‌ها: شیشه
        Positioned(
          top: top + 12,
          right: 16,
          child: GlassIconButton(
            icon: Icons.arrow_back_rounded,
            label: 'بازگشت',
            variant: GlassVariant.clear,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassBottomBar(children: [
            Expanded(
              child: TintedCapsule(
                text: 'نور این‌جا مناسبه؟',
                icon: Icons.wb_sunny_outlined,
                expand: true,
                onTap: () => openLux(context, speciesId: p.id),
              ),
            ),
            const SizedBox(width: 8),
            FillCircleButton(icon: Icons.add_rounded, label: 'افزودن به گیاه‌های من', onTap: () => openAddPlant(context, p.id)),
          ]),
        ),
      ]),
    );
  }

  Widget _link(BuildContext context, String text, String url) => InkWell(
        onTap: () => openUrl(url),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(text, style: T.footnote.copyWith(color: G.of(context).tint)),
        ),
      );
}

class _Expandable extends StatefulWidget {
  final String title;
  final List<Widget> children;
  const _Expandable(this.title, this.children);
  @override
  State<_Expandable> createState() => _ExpandableState();
}

class _ExpandableState extends State<_Expandable> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      InkWell(
        onTap: () => setState(() => open = !open),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              Expanded(child: Text(widget.title, style: T.bodyMedium)),
              Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: g.muted),
            ]),
          ),
        ),
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        child: open
            ? Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final c in widget.children) Padding(padding: const EdgeInsets.only(bottom: 6), child: c),
                ]),
              )
            : const SizedBox(width: double.infinity),
      ),
    ]);
  }
}
