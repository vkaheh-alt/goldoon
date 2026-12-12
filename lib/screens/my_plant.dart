import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/db.dart';
import '../routes.dart';
import '../data/watering.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../ui/kit.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../util/lux_math.dart';
import 'care_more.dart';
import 'care_sheets.dart';
import 'my_plants.dart';
import '../ui/ph.dart';

class MyPlantScreen extends StatefulWidget {
  final int id;
  const MyPlantScreen({super.key, required this.id});
  @override
  State<MyPlantScreen> createState() => _MyPlantScreenState();
}

class _MyPlantScreenState extends State<MyPlantScreen> {
  List<CareLog> logs = const [];

  @override
  void initState() {
    super.initState();
    _loadLogs();
    App.I.addListener(_loadLogs);
  }

  @override
  void dispose() {
    App.I.removeListener(_loadLogs);
    super.dispose();
  }

  Future<void> _loadLogs() async {
    final l = await App.I.db.logs(widget.id);
    if (mounted) setState(() => logs = l);
  }

  Future<void> _snooze(MyPlant m) async {
    final u = await App.I.snoozeOneDay(m);
    if (!mounted) return;
    showToast(context, 'فردا یادت می‌ندازیم', action: 'برگرداندن', onAction: () => App.I.undo(u));
  }

  Future<void> _edit(MyPlant m) async {
    final deleted = await showEditPlantSheet(context, m);
    if (deleted && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final m = App.I.myPlant(widget.id);
        if (m == null) {
          return KPage(children: [
            KEmpty(icon: Ph.plant, title: 'این گیاه حذف شده', body: 'از باغچه دوباره انتخاب کن.', actions: [
              KButton('برگشت به باغچه', () => Navigator.of(context).pop(), variant: KVariant.outline, size: KSize.lg),
            ]),
          ]);
        }
        final p = App.I.plants.byId(m.speciesId);
        final (lightText, lightStatus) = lightLabel(m);
        final top = MediaQuery.of(context).padding.top;
        final due = m.isDueToday;
        final cut = PlantFigure.isCutout(m.speciesId, m.photoPath);
        final together = ((startOfDay(nowMs()) - startOfDay(m.createdAt)) / dayMs).round();
        final winter = isWinterMonth(DateTime.now().month);
        final askSoil = App.I.prefs.askSoil;

        Widget stat(IconData icon, Tone tone, String label, String value, String sub, VoidCallback? onTap) => Expanded(
              child: KCard(
                padding: const EdgeInsets.all(12),
                onTap: onTap,
                label: '$label: $value',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  KGlyph(icon, tone: tone, size: 32),
                  const SizedBox(height: 8),
                  Text(label, style: KT.x.copyWith(color: K.mutedFg)),
                  Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.sb),
                  Text(sub, maxLines: 2, style: KT.x.copyWith(color: tone.fg, fontSize: 11)),
                ]),
              ),
            );

        Widget careRow(IconData icon, Tone tone, String title, String body, String? meta) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                KGlyph(icon, tone: tone, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: KT.sb),
                    Text(body, style: KT.x.copyWith(color: K.mutedFg, height: 1.6)),
                  ]),
                ),
                if (meta != null) ...[const SizedBox(width: 8), Text(meta, style: KT.xm.copyWith(color: K.leaf))],
              ]),
            );

        final sources = p == null ? '' : p.sources.map((s) => s.title).take(2).join(' · ');

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: K.bg,
            body: ListView(
              padding: EdgeInsets.only(bottom: 32 + MediaQuery.of(context).padding.bottom),
              children: [
                // قاب عکس بزرگ
                SizedBox(
                  height: top + 340,
                  child: Stack(children: [
                    Positioned.fill(
                      child: Container(
                        decoration: const ShapeDecoration(
                          color: K.paper,
                          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(36))),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 34,
                      top: top + 60,
                      child: Container(width: 120, height: 120, decoration: const BoxDecoration(color: K.sunSubtle, shape: BoxShape.circle)),
                    ),
                    Positioned(
                      left: 40,
                      right: 40,
                      top: top + 40,
                      bottom: cut ? 0 : 30,
                      child: Hero(
                        tag: 'plant-${m.id}',
                        child: PlantFigure(m.speciesId, file: m.photoPath, radius: BorderRadius.circular(28)),
                      ),
                    ),
                    Positioned(
                      top: top + 6,
                      left: 12,
                      right: 12,
                      child: Row(children: [
                        KIconButton(Ph.caretLeft, 'بازگشت', () => Navigator.of(context).pop(), variant: KVariant.outline, mirror: true),
                        const Spacer(),
                        KIconButton(Ph.pencilSimple, 'ویرایش گیاه', () => _edit(m), variant: KVariant.outline),
                        const SizedBox(width: 8),
                        const KHomeButton(),
                      ]),
                    ),
                    if (p != null)
                      PositionedDirectional(
                        end: 20,
                        bottom: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: ShapeDecoration(color: K.card, shape: const StadiumBorder(), shadows: K.shadow),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text('نمونه‌ی ${fa(m.id).padLeft(3, '۰')}', style: KT.xb.copyWith(color: K.leaf)),
                            const SizedBox(width: 8),
                            Text(p.scientificName, textDirection: TextDirection.ltr, style: KT.xm.copyWith(color: K.mutedFg, fontStyle: FontStyle.italic)),
                          ]),
                        ),
                      ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(m.nickname, maxLines: 2, overflow: TextOverflow.ellipsis, style: KT.display.copyWith(fontSize: 34, height: 1.25)),
                    Text(
                      [m.room, if (p != null && p.nameFa != m.nickname) p.nameFa, if (together > 0) '${fa(together)} روز با هم'].join(' · '),
                      style: KT.s.copyWith(color: K.mutedFg),
                    ),
                    const SizedBox(height: 16),
                    IntrinsicHeight(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        stat(Ph.dropFill, due ? Tone.clay : Tone.water, 'آب', due ? 'امروز' : relativeDayFa(m.nextWaterAt),
                            'هر ${fa(m.interval)} روز${m.autoWater && App.I.canLearn(m) ? ' · ${winter ? 'زمستون' : 'تابستون'}' : ''}', () => _edit(m)),
                        const SizedBox(width: 10),
                        stat(
                          Ph.sunDim,
                          lightStatus == null || lightStatus == LuxStatus.good ? Tone.sun : Tone.clay,
                          'نور',
                          m.lastLux != null ? lightText : (p != null ? p.directSunFa : 'بسنج'),
                          m.lastLux != null ? '${m.lastLuxEstimated ? '≈' : ''}${fa(m.lastLux!)} لوکس' : 'هنوز سنجیده نشده',
                          () => openLux(context, plantId: m.id),
                        ),
                        if (p != null && p.tempMinC != null) ...[
                          const SizedBox(width: 10),
                          stat(Ph.thermometerSimple, Tone.leaf, 'دما', 'نه کمتر از ${fa(p.tempMinC ?? 0)}°', p.humidityFa == null ? 'دمای اتاق' : 'رطوبت: ${p.humidityFa}', () => openSpecies(context, p.id)),
                        ],
                      ]),
                    ),
                    const SizedBox(height: 14),
                    Row(children: [
                      KButton('تشخیص سلامت', () => openDiagnose(context, myPlantId: m.id), variant: KVariant.outline, expand: false, icon: Ph.camera),
                      const SizedBox(width: 10),
                      Expanded(
                        child: KButton(askSoil ? 'خاک رو چک کن' : 'آب دادم',
                            () => askSoil ? showSoilSheet(context, m) : showWhenSheet(context, m), icon: Ph.dropFill),
                      ),
                    ]),
                    if (due || askSoil)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          if (due) TextButton(onPressed: () => _snooze(m), child: Text('فردا یادم بنداز', style: KT.sm.copyWith(color: K.leaf))),
                          if (askSoil) TextButton(onPressed: () => showWhenSheet(context, m), child: Text('فقط ثبت کن آب دادم', style: KT.sm.copyWith(color: K.leaf))),
                        ]),
                      ),
                    const SizedBox(height: 10),
                    NewPlantCard(m),
                    WaterTimeline(m),
                    const SizedBox(height: 4),
                    WaterRhythm(logs: logs, interval: m.interval),
                    if (p != null) ...[
                      const SizedBox(height: 12),
                      KCard(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Row(children: [
                            Expanded(child: Text('برنامه‌ی مراقبت', style: KT.pb)),
                            if (sources.isNotEmpty) Flexible(child: Text('منبع: $sources', maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.x.copyWith(color: K.mutedFg))),
                          ]),
                          if (p.waterRuleFa.isNotEmpty) careRow(Ph.dropFill, Tone.water, 'آبیاری', p.waterRuleFa, 'هر ~${fa(winter ? p.waterDaysWinter : p.waterDaysSummer)} روز'),
                          if (p.tempNoteFa.isNotEmpty) careRow(Ph.thermometerSimple, Tone.leaf, 'دما', p.tempNoteFa, null),
                          if (p.fertilizerFa != null) careRow(Ph.plant, Tone.leaf, 'کوددهی', p.fertilizerFa!, null),
                          if (p.soilFa != null) careRow(Ph.grains, Tone.sun, 'خاک', p.soilFa!, null),
                        ]),
                      ),
                    ],
                    const SizedBox(height: 18),
                    const KSection('کمک لازم داری؟'),
                    const SizedBox(height: 8),
                    KGroup(rows: [
                      KRow(title: 'گیاهم چشه؟', subtitle: 'بنویس چی شده؛ از بین مشکل‌های منبع‌دار حدس می‌زنم', leading: const KGlyph(Ph.chatCircleDots, tone: Tone.sun, size: 40), onTap: () => openAsk(context, myPlantId: m.id)),
                      KRow(title: 'تشخیص با عکس', subtitle: 'برگ زرد، لکه، آفت؛ همراه درمان', leading: const KGlyph(Ph.bandaids, tone: Tone.clay, size: 40), onTap: () => openDiagnose(context, myPlantId: m.id)),
                      KRow(title: 'از باغچه‌دارها بپرس', subtitle: 'با عکس؛ اطلاعات ${m.nickname} خودش ضمیمه می‌شه', leading: const KGlyph(Ph.users, tone: Tone.leaf, size: 40), onTap: () => openAskCommunity(context, myPlantId: m.id)),
                      KRow(title: 'از گیاه‌پزشک بپرس', subtitle: 'برگ زرد، لکه، پژمردگی… با عکس', leading: const KGlyph(Ph.firstAidKit, tone: Tone.clay, size: 40), onTap: () => openDoctor(context, myPlantId: m.id)),
                      if (p != null && p.propagationFa != null)
                        KRow(title: 'تکثیرش کن', subtitle: p.propagationFa, leading: const KGlyph(Ph.scissors, tone: Tone.leaf, size: 40), onTap: () => openPropagate(context, p.id, parentName: m.nickname)),
                      if (p != null)
                        KRow(title: 'راهنمای نگهداری', subtitle: 'نور، آب، خاک، کود', leading: const KGlyph(Ph.bookOpenText, tone: Tone.water, size: 40), onTap: () => openSpecies(context, p.id)),
                    ]),
                    const SizedBox(height: 18),
                    KSection('تاریخچه', meta: logs.isEmpty ? null : 'برای ویرایش، روی هر ردیف بزن'),
                    const SizedBox(height: 8),
                    if (logs.isEmpty)
                      Text('هنوز کاری ثبت نشده', style: KT.s.copyWith(color: K.mutedFg))
                    else
                      KCard(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: Column(children: [
                          for (final l in logs.take(12))
                            KRow(
                              title: logTitle(l),
                              leading: KGlyph(
                                switch (l.type) {
                                  'WATER' => Ph.dropFill,
                                  'LUX' => Ph.sunFill,
                                  'SOIL' => Ph.handPointing,
                                  _ => Ph.circleFill,
                                },
                                tone: switch (l.type) {
                                  'WATER' => Tone.water,
                                  'LUX' => Tone.sun,
                                  'SOIL' => Tone.leaf,
                                  _ => Tone.neutral,
                                },
                                size: 34,
                              ),
                              value: relativeDayFa(l.at),
                              chevron: false,
                              onTap: () => showLogSheet(context, m, l),
                            ),
                        ]),
                      ),
                  ]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
