import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/plant.dart';
import '../data/zones.dart';
import '../routes.dart';
import '../ui/kit.dart';
import '../ui/visuals.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../ui/ph.dart';

class SpeciesScreen extends StatelessWidget {
  final String id;
  const SpeciesScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final p = App.I.plants.byId(id);
    if (p == null) {
      return Scaffold(
        appBar: AppBar(actions: kHomeActions(context)),
        body: const Center(
          child: StateMessage(Ph.wind, 'این گیاه در دانشنامه نیست', 'شاید از نسخه‌ی جدید دانشنامه حذف شده. از جستجو پیداش کن.'),
        ),
      );
    }
    // بعد از انتخاب شهر در صفحه‌ی زون، کارت زون همین‌جا به‌روز می‌شود
    return ListenableBuilder(listenable: App.I, builder: (_, __) => _SpeciesBody(p));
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
    final userZone = App.I.prefs.zone;
    final fit = p.fitFor(userZone);
    final where = App.I.prefs.zoneWhereFa;

    final care = <Widget>[
      ListRow(
          title: 'نور',
          leading: const RowIcon(Ph.sun, Color(0xFFFF9F0A)),
          value: '${fa(p.luxTargetMin)} تا ${fa(p.luxTargetMax)} لوکس'),
      ListRow(title: 'آب', leading: const RowIcon(Ph.dropFill, Color(0xFF0A84FF)), value: p.waterShortFa),
      ListRow(
          title: 'دما',
          leading: const RowIcon(Ph.thermometerSimpleFill, Color(0xFFFF453A)),
          value: p.tempMinC != null ? 'حداقل ${fa(p.tempMinC!)}°' : (p.tempNoteFa.isNotEmpty ? p.tempNoteFa.replaceFirst('دمای مناسب: ', '') : 'دمای معمول خانه')),
      ListRow(title: 'رطوبت', leading: const RowIcon(Ph.wind, Color(0xFF64D2FF)), value: p.humidityFa ?? '—'),
      ListRow(
        title: 'زون سرمایی',
        subtitle: userZone == null
            ? (p.hasZone ? 'شهرت رو انتخاب کن تا بگیم زمستون بیرون می‌مونه یا نه' : null)
            : fit.shortFa,
        leading: const RowIcon(Ph.snowflake, Color(0xFF5AC8FA)),
        value: p.hasZone ? Zones.rangeLabel(p.zoneMin!, p.zoneMax!) : '—',
        valueColor: switch (fit) {
          ZoneFit.outdoor => g.tint,
          ZoneFit.borderline || ZoneFit.tooWarm => g.warnFg,
          ZoneFit.indoorWinter => g.dangerFg,
          ZoneFit.unknown => null,
        },
        onTap: userZone == null && p.hasZone ? () => openZone(context) : null,
      ),
      ListRow(
        title: 'حیوانات خانگی',
        leading: const RowIcon(Ph.pawPrintFill, Color(0xFF8E8E93)),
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
              : 'یادآور بَرگا برای بررسی خاک: تابستان هر ${fa(p.waterDaysSummer)} روز، زمستان هر ${fa(p.waterDaysWinter)} روز. این فاصله پیشنهاد بَرگاست؛ همیشه قبل از آب دادن خاک رو لمس کن.',
          style: T.footnote.copyWith(color: g.muted),
        ),
      ]),
      _Expandable('نور', [
        Text('بازه‌ی مناسب: ${fa(p.luxTargetMin)} تا ${fa(p.luxTargetMax)} لوکس · ${p.directSunFa}', style: T.callout),
        if (p.luxMin < p.luxTargetMin) Text('کمترین نوری که تحمل می‌کنه: حدود ${fa(p.luxMin)} لوکس.', style: T.callout),
        Text('بازه‌ها از دسته‌بندی نور منابع (فوت‌کندل) به لوکس تبدیل شدن. لوکس دقیقاً همون نوری نیست که گیاه مصرف می‌کنه (PAR)، ولی راهنمای خوبیه.',
            style: T.footnote.copyWith(color: g.muted)),
      ]),
      _Expandable('دما و رطوبت', [
        Text((p.tempMinC != null ? 'حداقل دما: ${fa(p.tempMinC!)} درجه. ' : '') + p.tempNoteFa, style: T.callout),
        Text('رطوبت هوا: ${p.humidityFa ?? 'منبع اشاره‌ای نکرده'}', style: T.callout),
      ]),
      if (p.soilFa != null) _Expandable('خاک و گلدان', [Text(p.soilFa!, style: T.callout)]),
      if (p.fertilizerFa != null) _Expandable('کود', [Text(p.fertilizerFa!, style: T.callout)]),
      if (p.propagationFa != null) _Expandable('تکثیر', [Text(p.propagationFa!, style: T.callout)]),
      _Expandable('زون سرمایی و زمستان بیرون', [
        if (p.hasZone) ...[
          Text(
              'زون ${Zones.rangeLabel(p.zoneMin!, p.zoneMax!)}: یعنی اگه توی خاک باغچه کاشته بشه، سرمای زمستان تا حدود ${Zones.tempFa(Zones.lowC(p.zoneMin!))} درجه رو تحمل می‌کنه.',
              style: T.callout),
          if (userZone != null) Text(fit.longFa(p.nameFa, where), style: T.callout),
          Text('گیاه توی گلدون سرما رو کمتر از گیاه توی زمین تحمل می‌کنه، چون ریشه‌اش زودتر یخ می‌زنه. توی گلدون نیم تا یک زون محتاط‌تر باش.',
              style: T.footnote.copyWith(color: g.muted)),
          if (p.zoneApprox)
            Text('منبع زون فقط برای جنس یا گونه‌ی نزدیک این گیاه داشت؛ عدد تقریبیه.', style: T.footnote.copyWith(color: g.warnFg)),
          if (p.zoneSource != null) _link(context, 'منبع زون: ${p.zoneSource!.title}', p.zoneSource!.url),
        ] else
          Text('منبع معتبری برای زون سرمایی این گیاه پیدا نکردیم. اگه حداقل دمای مناسبش رو بالا می‌بینی، زمستون داخل خونه نگهش دار.',
              style: T.callout),
        if (userZone == null && p.hasZone)
          TextButton(onPressed: () => openZone(context), child: Text('انتخاب شهر من', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700))),
      ]),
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
            height: 400,
            child: Stack(fit: StackFit.expand, children: [
              Container(
                decoration: const ShapeDecoration(
                  color: K.leafSubtle,
                  shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(36))),
                ),
                clipBehavior: Clip.antiAlias,
                padding: EdgeInsets.only(top: top + 56, left: 40, right: 40),
                child: PlantFigure(p.id, shadow: false, radius: BorderRadius.circular(28)),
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
                          style: const TextStyle(fontSize: 10, color: K.mutedFg)),
                    ),
                  ),
                ),
            ]),
          ),
          Transform.translate(
            offset: Offset.zero,
            child: Container(
              color: K.bg,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 130),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.nameFa, style: KT.display.copyWith(fontSize: 32, height: 1.3)),
                    LtrText(p.scientificName + (p.family.isNotEmpty ? ' · ${p.family}' : ''),
                        style: KT.s.copyWith(color: K.mutedFg, fontStyle: FontStyle.italic)),
                  ]),
                ),
                if (p.pendingReview) ...[
                  const SizedBox(height: 12),
                  const KNote('این گیاه تازه به دانشنامه اضافه شده و اطلاعاتش از منابع دانشگاهی جمع شده، ولی هنوز در انتظار تأیید متخصص است.',
                      icon: Ph.flask, tone: Tone.sun),
                ],
                if (hasPets && p.petToxicity != 'NON_TOXIC') ...[
                  const SizedBox(height: 12),
                  BannerBox(p.petToxicityNoteFa, Ph.pawPrintFill, p.toxicPets ? BannerKind.danger : BannerKind.warning),
                ],
                const SizedBox(height: 12),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  if (p.difficultyFa != null) KTag('نگهداری ${p.difficultyFa}', tone: Tone.leaf, icon: Ph.leaf),
                  KTag(p.lightFa, tone: Tone.sun, icon: Ph.sunDim),
                  KTag(p.waterShortFa, tone: Tone.water, icon: Ph.drop),
                  KTag(switch (p.petToxicity) { 'TOXIC' => 'سمی برای پت', 'NON_TOXIC' => 'امن برای پت', _ => 'سمیت بررسی نشده' },
                      tone: switch (p.petToxicity) { 'TOXIC' => Tone.clay, 'NON_TOXIC' => Tone.leaf, _ => Tone.neutral }, icon: Ph.pawPrintFill),
                ]),
                if (p.descriptionFa.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(p.descriptionFa, style: KT.s.copyWith(color: K.mutedFg)),
                  ),
                ],
                const SizedBox(height: 16),
                GroupedSection(rows: care),
                const SizedBox(height: 12),
                GroupedSection(rows: [
                  ListRow(
                    title: 'تشخیص بیماری و آفت',
                    subtitle: 'با عکس یا چند سؤال؛ همراه روش درمان',
                    leading: const RowIcon(Ph.bandaids, Color(0xFFFF9F0A)),
                    onTap: () => openDiagnose(context, speciesId: p.id),
                  ),
                  ListRow(
                    title: 'از گیاه‌پزشک بپرس',
                    subtitle: 'سؤالت درباره‌ی ${p.nameFa} رو با عکس بپرس',
                    leading: const RowIcon(Ph.firstAidKit, Color(0xFFFF375F)),
                    onTap: () => openDoctor(context, speciesId: p.id),
                  ),
                ]),
                const SizedBox(height: 22),
                const SectionTitle('راهنمای نگهداری'),
                const SizedBox(height: 10),
                GroupedSection(rows: guide, dividerInset: 16),
                const SizedBox(height: 12),
                Text('اطلاعات از منابع ترویجی دانشگاه‌ها، ASPCA و منابع باغبانی جمع شده و کارشناس داره بازبینیش می‌کنه.',
                    style: T.caption.copyWith(color: g.muted)),
              ]),
            ),
          ),
        ]),

        Positioned(
          top: top + 6,
          right: 12,
          child: KIconButton(Ph.caretLeft, 'بازگشت', () => Navigator.of(context).pop(), variant: KVariant.outline, mirror: true),
        ),
        Positioned(top: top + 6, left: 12, child: const KHomeButton()),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 12 + MediaQuery.of(context).padding.bottom),
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [K.bg.withOpacity(0), K.bg, K.bg], stops: const [0, 0.3, 1])),
            child: Row(children: [
              KButton('زنده می‌مونه؟', () => openSurvive(context, p.id), variant: KVariant.outline, expand: false, icon: Ph.houseFill),
              const SizedBox(width: 10),
              Expanded(child: KButton('اضافه به باغچه', () => openAddPlant(context, p.id), icon: Ph.plus)),
            ]),
          ),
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
              Icon(open ? Ph.caretUp : Ph.caretDown, color: g.muted),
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
