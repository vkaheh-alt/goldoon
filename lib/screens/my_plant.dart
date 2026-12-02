import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app.dart';
import '../data/db.dart';
import '../routes.dart';
import '../ui/glass.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../util/lux_math.dart';
import 'my_plants.dart';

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
  }

  Future<void> _loadLogs() async {
    final l = await App.I.db.logs(widget.id);
    if (mounted) setState(() => logs = l);
  }

  Future<void> _act(Future<MyPlant> Function(MyPlant) action, MyPlant m, String msg) async {
    final prev = await action(m);
    await _loadLogs();
    if (!mounted) return;
    showToast(context, msg, action: 'برگرداندن', onAction: () => App.I.restore(prev), bottom: 84);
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
            body: const Center(child: StateMessage(Icons.spa_outlined, 'این گیاه حذف شده', 'از فهرست گیاه‌های من دوباره انتخاب کن.')),
          );
        }
        final p = App.I.plants.byId(m.speciesId);
        final (lightText, lightStatus) = lightLabel(m);
        final top = MediaQuery.of(context).padding.top;
        final due = m.isDueToday;

        return Scaffold(
          backgroundColor: g.ground,
          body: Stack(children: [
            ListView(
              padding: EdgeInsets.only(bottom: 130 + MediaQuery.of(context).padding.bottom),
              children: [
                SizedBox(
                  height: 380 + top,
                  child: Stack(fit: StackFit.expand, children: [
                    Hero(
                      tag: 'plant-${m.id}',
                      child: PlantPhoto(m.speciesId, radius: const BorderRadius.only(bottomLeft: Radius.circular(140))),
                    ),
                    const IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.only(bottomLeft: Radius.circular(140)),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0, 0.28, 0.55, 1],
                            colors: [Color(0x590B110E), Color(0x000B110E), Color(0x000B110E), Color(0xEB0B110E)],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 20,
                      left: 120,
                      bottom: 22,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text(m.room, style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
                        Text(m.nickname, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.title1.copyWith(color: g.ink, height: 1.2)),
                        if (p != null)
                          LtrText(p.scientificName,
                              style: T.footnote.copyWith(color: const Color(0xFFC7D2CB), fontStyle: FontStyle.italic)),
                      ]),
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Expanded(
                        child: _Stat(
                          icon: Icons.water_drop_rounded,
                          color: g.waterFg,
                          value: due ? 'امروز' : relativeDayFa(m.nextWaterAt),
                          label: 'هر ${fa(m.waterEveryDays)} روز',
                          onTap: () => _editInterval(m),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Stat(
                          icon: Icons.wb_sunny_rounded,
                          color: g.warnFg,
                          value: m.lastLux == null ? 'بسنج' : '${m.lastLuxEstimated ? '≈' : ''}${fa(m.lastLux!)}',
                          label: m.lastLux == null ? 'نور ثبت نشده' : 'لوکس · $lightText',
                          valueColor: lightStatus == null || lightStatus == LuxStatus.good ? null : g.warnFg,
                          onTap: () => openLux(context, plantId: m.id),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Stat(
                          icon: Icons.air_rounded,
                          color: g.tint,
                          value: p?.humidityFa == null ? '—' : _short(p!.humidityFa!),
                          label: 'رطوبت هوا',
                          onTap: p == null ? null : () => openSpecies(context, p.id),
                        ),
                      ),
                    ]),
                    if (due) ...[
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(child: SecondaryButton('فردا', () => _act(App.I.snoozeOneDay, m, 'فردا یادت می‌ندازیم'))),
                        const SizedBox(width: 10),
                        Expanded(child: SecondaryButton('خاکش هنوز خیسه', () => _act(App.I.stillWet, m, 'دو روز دیگه دوباره می‌پرسیم'))),
                      ]),
                    ],
                    const SizedBox(height: 14),
                    GroupedSection(dividerInset: 68, rows: [
                      ListRow(
                        title: 'گیاهم مریضه',
                        subtitle: 'تشخیص با عکس یا چند سؤال، همراه درمان',
                        leading: const RowIcon(Icons.healing_rounded, Color(0xFFFFB547)),
                        onTap: () => openDiagnose(context, myPlantId: m.id),
                      ),
                      ListRow(
                        title: 'از گیاه‌پزشک بپرس',
                        subtitle: 'برگ زرد، لکه، پژمردگی… با عکس بپرس',
                        leading: const RowIcon(Icons.medical_services_outlined, Color(0xFFFF7B9C)),
                        onTap: () => openDoctor(context, myPlantId: m.id),
                      ),
                      if (p != null)
                        ListRow(
                          title: 'راهنمای نگهداری',
                          subtitle: 'نور، آب، خاک، کود',
                          leading: const RowIcon(Icons.menu_book_rounded, Color(0xFF3CF58C)),
                          onTap: () => openSpecies(context, p.id),
                        ),
                    ]),
                    const SizedBox(height: 22),
                    const SectionTitle('تاریخچه'),
                    const SizedBox(height: 8),
                    if (logs.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text('هنوز کاری ثبت نشده', style: T.callout.copyWith(color: g.muted)),
                      )
                    else
                      for (final l in logs.take(10))
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                          child: Row(children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: switch (l.type) {
                                  'WATER' => g.waterFg,
                                  'LUX' => g.warnFg,
                                  _ => g.muted,
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                switch (l.type) {
                                  'WATER' => 'آب داده شد',
                                  'LUX' => 'نور سنجیده شد: ${fa(l.value ?? 0)} لوکس',
                                  'SNOOZE' => 'به فردا موکول شد',
                                  'STILL_WET' => 'خاک هنوز خیس بود',
                                  _ => l.type,
                                },
                                style: T.callout.copyWith(color: const Color(0xFFC7D2CB)),
                              ),
                            ),
                            Text(relativeDayFa(l.at), style: T.footnote.copyWith(color: g.muted)),
                          ]),
                        ),
                    const SizedBox(height: 18),
                    TextButton(
                      onPressed: () async {
                        final ok = await confirmDialog(context, 'حذف ${m.nickname}؟', 'یادآورها و تاریخچه‌ی این گیاه پاک می‌شه.', 'حذف',
                            destructive: true);
                        if (!ok) return;
                        await App.I.deletePlant(m.id);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      child: Text('حذف از گیاه‌های من', style: T.callout.copyWith(color: g.dangerFg)),
                    ),
                  ]),
                ),
              ],
            ),
            Positioned(
              top: top + 12,
              right: 16,
              child: GlassIconButton(icon: Icons.arrow_back_rounded, label: 'بازگشت', size: 46, onTap: () => Navigator.of(context).pop()),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(children: [
                  Expanded(
                    child: PrimaryButton(
                      due ? 'آب دادم' : 'الان آب دادم',
                      () {
                        HapticFeedback.mediumImpact();
                        _act(App.I.water, m, 'آب دادی! نوبت بعد: ${fa(m.waterEveryDays)} روز دیگه');
                      },
                      icon: Icons.water_drop_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Pressable(
                    label: 'سنجش نور',
                    scale: 0.9,
                    onTap: () => openLux(context, plantId: m.id),
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(color: g.card, shape: BoxShape.circle, border: Border.all(color: g.line)),
                      child: Icon(Icons.wb_sunny_outlined, color: g.warnFg),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }

  /// متن رطوبت دانشنامه را به یک واژه‌ی کوتاه برای کاشی تبدیل می‌کند
  static String _short(String h) {
    if (h.contains('زیاد') || h.contains('بالا')) return 'زیاد';
    if (h.contains('کم') || h.contains('خشک')) return 'کم';
    return 'متوسط';
  }

  Future<void> _editInterval(MyPlant m) async {
    var days = m.waterEveryDays;
    final g = G.of(context);
    final r = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: g.card,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (c, set) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('هر چند روز یادآوری کنیم؟', style: T.headline),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  IconButton.filledTonal(onPressed: days > 1 ? () => set(() => days--) : null, icon: const Icon(Icons.remove_rounded)),
                  SizedBox(width: 120, child: Text('${fa(days)} روز', style: T.title2, textAlign: TextAlign.center)),
                  IconButton.filledTonal(onPressed: days < 60 ? () => set(() => days++) : null, icon: const Icon(Icons.add_rounded)),
                ]),
                const SizedBox(height: 16),
                PrimaryButton('ذخیره', () => Navigator.pop(c, days)),
              ]),
            ),
          ),
        ),
      ),
    );
    if (r != null) await App.I.updatePlant(m.copyWith(waterEveryDays: r));
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value, label;
  final Color? valueColor;
  final VoidCallback? onTap;
  const _Stat({required this.icon, required this.color, required this.value, required this.label, this.valueColor, this.onTap});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Pressable(
      onTap: onTap,
      scale: 0.95,
      child: Container(
        height: 112,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: g.card, borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Icon(icon, size: 21, color: color),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.headline.copyWith(fontSize: 18, fontWeight: FontWeight.w800, height: 1.3, color: valueColor)),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.caption.copyWith(color: g.muted, fontSize: 11)),
          ]),
        ]),
      ),
    );
  }
}
