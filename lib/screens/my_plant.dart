import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/db.dart';
import '../routes.dart';
import '../data/watering.dart';
import '../ui/theme.dart';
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
        final g = G.of(context);
        final m = App.I.myPlant(widget.id);
        if (m == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: StateMessage(Ph.plant, 'این گیاه حذف شده', 'از باغچه دوباره انتخاب کن.')),
          );
        }
        final p = App.I.plants.byId(m.speciesId);
        final (lightText, lightStatus) = lightLabel(m);
        final top = MediaQuery.of(context).padding.top;
        final due = m.isDueToday;
        final cut = PlantFigure.isCutout(m.speciesId, m.photoPath);
        final together = ((startOfDay(nowMs()) - startOfDay(m.createdAt)) / dayMs).round();
        final winter = isWinterMonth(DateTime.now().month);

        return Scaffold(
          backgroundColor: g.ground,
          body: ListView(
            padding: EdgeInsets.fromLTRB(0, top + 8, 0, 32 + MediaQuery.of(context).padding.bottom),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  IconButton(
                    tooltip: 'بازگشت',
                    iconSize: 26,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Ph.arrowRight, color: g.ink),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'ویرایش گیاه',
                    onPressed: () => _edit(m),
                    icon: Icon(Ph.pencilSimple, color: g.ink),
                  ),
                ]),
              ),
              // گیاه، بزرگ و وسط
              Center(
                child: SizedBox(
                  width: cut ? 250 : 260,
                  height: cut ? 300 : 280,
                  child: Hero(
                    tag: 'plant-${m.id}',
                    child: PlantFigure(m.speciesId, file: m.photoPath, radius: BorderRadius.circular(36)),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(together > 0 ? '${m.room} · ${fa(together)} روز با هم' : m.room,
                      style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
                  Text(m.nickname, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.title1.copyWith(fontSize: 30, fontWeight: FontWeight.w800, height: 1.3)),
                  if (p != null) ...[
                    if (p.nameFa != m.nickname) Text(p.nameFa, style: T.footnote.copyWith(color: g.muted)),
                    const SizedBox(height: 6),
                    if (p.waterRuleFa.isNotEmpty) Text(p.waterRuleFa, style: T.callout.copyWith(color: g.muted, height: 1.8)),
                    const SizedBox(height: 10),
                    Wrap(spacing: 6, runSpacing: 6, children: plantTags(context, p, long: true)),
                  ],
                ]),
              ),
              const SizedBox(height: 20),
              // پنل سبز: سه عدد اصلی + آب بعدی + چک کردن خاک
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                  decoration: ShapeDecoration(color: g.tint, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(36))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: _PanelStat(
                          icon: Ph.drop,
                          title: 'آب',
                          value: 'هر ${fa(m.interval)} روز${m.autoWater && App.I.canLearn(m) ? ' (${winter ? 'زمستون' : 'تابستون'})' : ''}',
                          onTap: () => _edit(m),
                        ),
                      ),
                      Expanded(
                        child: _PanelStat(
                          icon: Ph.sun,
                          title: 'نور',
                          value: m.lastLux != null
                              ? '${m.lastLuxEstimated ? '≈' : ''}${fa(m.lastLux!)} لوکس · $lightText'
                              : p != null
                                  ? '${fa(p.luxTargetMin)} لوکس به بالا'
                                  : 'بسنج',
                          warn: lightStatus != null && lightStatus != LuxStatus.good,
                          onTap: () => openLux(context, plantId: m.id),
                        ),
                      ),
                      if (p != null && p.tempMinC != null)
                        Expanded(
                          child: _PanelStat(
                            icon: Ph.thermometerSimple,
                            title: 'دما',
                            value: 'نه کمتر از ${fa(p.tempMinC ?? 0)}°',
                            onTap: () => openSpecies(context, p.id),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 20),
                    Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('آب بعدی', style: T.footnote.copyWith(color: Colors.white)),
                          Text(due ? 'امروز' : relativeDayFa(m.nextWaterAt),
                              style: T.title2.copyWith(color: Colors.white, fontWeight: FontWeight.w800, height: 1.3)),
                        ]),
                      ),
                      if (due) ...[
                        Tactile(
                          onTap: () => _snooze(m),
                          label: 'فردا یادم بنداز',
                          height: 58,
                          width: 64,
                          radius: BorderRadius.circular(20),
                          face: const Color(0x26FFFFFF),
                          glow: false,
                          child: Text('فردا', style: T.callout.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Tactile(
                        onTap: () => App.I.prefs.askSoil ? showSoilSheet(context, m) : showWhenSheet(context, m),
                        label: App.I.prefs.askSoil ? 'خاک رو چک کن' : 'آب دادم',
                        height: 58,
                        radius: BorderRadius.circular(20),
                        face: G.leafDeep,
                        glow: false,
                        haptic: TapFeel.medium,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(App.I.prefs.askSoil ? 'خاک رو چک کن' : 'آب دادم',
                              style: T.callout.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ]),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  NewPlantCard(m),
                  WaterTimeline(m),
                  if (App.I.prefs.askSoil)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => showWhenSheet(context, m),
                        icon: Icon(Ph.drop, size: 18, color: g.tint),
                        label: Text('بدون چک کردن خاک، فقط ثبت کن آب دادم', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
                      ),
                    )
                  else
                    const SizedBox(height: 12),
                  WaterRhythm(logs: logs, interval: m.interval),
                  if (WaterRhythm.gaps(logs).length >= 2) const SizedBox(height: 12),
                  GroupedSection(dividerInset: 68, rows: [
                    ListRow(
                      title: 'گیاهم چشه؟',
                      subtitle: 'بنویس چی شده؛ از بین مشکل‌های منبع‌دار حدس می‌زنم',
                      leading: const RowIcon(Ph.chatCircleDots, Color(0xFFB07B2C)),
                      onTap: () => openAsk(context, myPlantId: m.id),
                    ),
                    ListRow(
                      title: 'از باغچه‌دارها بپرس',
                      subtitle: 'با عکس؛ اطلاعات ${m.nickname} خودش ضمیمه می‌شه',
                      leading: const RowIcon(Ph.users, Color(0xFF2D6A4F)),
                      onTap: () => openAskCommunity(context, myPlantId: m.id),
                    ),
                    ListRow(
                      title: 'گیاهم مریضه',
                      subtitle: 'تشخیص با عکس یا چند سؤال، همراه درمان',
                      leading: const RowIcon(Ph.bandaids, Color(0xFFB07B2C)),
                      onTap: () => openDiagnose(context, myPlantId: m.id),
                    ),
                    ListRow(
                      title: 'از گیاه‌پزشک بپرس',
                      subtitle: 'برگ زرد، لکه، پژمردگی… با عکس بپرس',
                      leading: const RowIcon(Ph.firstAidKit, Color(0xFFB5523A)),
                      onTap: () => openDoctor(context, myPlantId: m.id),
                    ),
                    if (p != null && p.propagationFa != null)
                      ListRow(
                        title: 'تکثیرش کن',
                        subtitle: p.propagationFa,
                        leading: const RowIcon(Ph.scissors, Color(0xFF1B4332)),
                        onTap: () => openPropagate(context, p.id, parentName: m.nickname),
                      ),
                    if (p != null)
                      ListRow(
                        title: 'راهنمای نگهداری',
                        subtitle: 'نور، آب، خاک، کود',
                        leading: const RowIcon(Ph.bookOpenTextFill, Color(0xFF1B4332)),
                        onTap: () => openSpecies(context, p.id),
                      ),
                  ]),
                  const SizedBox(height: 22),
                  const SectionTitle('تاریخچه'),
                  if (logs.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
                      child: Text('روی هر ردیف بزن تا روزش رو عوض کنی یا حذفش کنی', style: T.caption.copyWith(color: g.muted)),
                    ),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      child: Text('هنوز کاری ثبت نشده', style: T.callout.copyWith(color: g.muted)),
                    )
                  else
                    Container(
                      decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24))),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(children: [
                        for (final l in logs.take(12))
                          InkWell(
                            onTap: () => showLogSheet(context, m, l),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 50),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: Row(children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: switch (l.type) {
                                        'WATER' => g.waterBg,
                                        'LUX' => g.warnBg,
                                        'SOIL' => g.mint,
                                        _ => g.fill,
                                      },
                                    ),
                                    child: Icon(
                                      switch (l.type) {
                                        'WATER' => Ph.dropFill,
                                        'LUX' => Ph.sunFill,
                                        'SOIL' => Ph.handPointing,
                                        _ => Ph.circleFill,
                                      },
                                      size: 16,
                                      color: switch (l.type) {
                                        'WATER' => G.water,
                                        'LUX' => g.warnFg,
                                        'SOIL' => g.tint,
                                        _ => g.muted,
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(logTitle(l), style: T.callout)),
                                  Text(relativeDayFa(l.at), style: T.footnote.copyWith(color: g.muted)),
                                ]),
                              ),
                            ),
                          ),
                      ]),
                    ),
                ]),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// یک عدد در پنل سبز: آیکون، عنوان، مقدار
class _PanelStat extends StatelessWidget {
  final IconData icon;
  final String title, value;
  final bool warn;
  final VoidCallback? onTap;
  const _PanelStat({required this.icon, required this.title, required this.value, this.warn = false, this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        scale: 0.94,
        label: '$title: $value',
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(children: [
            Icon(icon, size: 28, color: Colors.white),
            const SizedBox(height: 4),
            Text(title, style: T.callout.copyWith(color: Colors.white, fontWeight: FontWeight.w700, height: 1.3)),
            const SizedBox(height: 2),
            Text(value,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: T.caption.copyWith(color: warn ? const Color(0xFFFFE2A8) : Colors.white, fontSize: 11.5, height: 1.4)),
          ]),
        ),
      );
}
