import 'package:flutter/material.dart';

import '../account.dart';
import '../data/app.dart';
import '../data/db.dart';
import '../routes.dart';
import '../ui/leaf.dart';
import '../ui/theme.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../util/lux_math.dart';
import 'care_more.dart';
import 'care_sheets.dart';
import 'home.dart';
import 'shell.dart';
import '../ui/ph.dart';

/// متن و وضعیت نور ثبت‌شده‌ی یک گیاه
(String, LuxStatus?) lightLabel(MyPlant m) {
  final lux = m.lastLux;
  if (lux == null) return ('ثبت نشده', null);
  final p = App.I.plants.byId(m.speciesId);
  if (p == null) return ('${fa(lux)} لوکس', null);
  final s = LuxMath.status(lux, p.target);
  return (
    switch (s) {
      LuxStatus.good => 'مناسب',
      LuxStatus.low || LuxStatus.dark => 'کم',
      LuxStatus.high => 'زیاد',
    },
    s
  );
}

class MyPlantsScreen extends StatefulWidget {
  const MyPlantsScreen({super.key});
  @override
  State<MyPlantsScreen> createState() => _MyPlantsScreenState();
}

class _MyPlantsScreenState extends State<MyPlantsScreen> {
  /// فیلتر: null = همه، '#thirsty'، '#lowlight' یا نام اتاق
  String? filter;

  bool _match(MyPlant m) => switch (filter) {
        null => true,
        '#thirsty' => m.isDueToday,
        '#lowlight' => lightLabel(m).$2 == LuxStatus.low || lightLabel(m).$2 == LuxStatus.dark,
        final r => m.room == r,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final g = G.of(context);
        final list = App.I.myPlants;
        final due = list.where((m) => m.isDueToday).length;
        final low = list.where((m) => const [LuxStatus.low, LuxStatus.dark].contains(lightLabel(m).$2)).length;
        final rooms = list.map((m) => m.room).toSet().toList();
        final shown = list.where(_match).toList();
        final top = MediaQuery.of(context).padding.top + 14;

        if (list.isEmpty) {
          return Padding(
            padding: EdgeInsets.fromLTRB(20, top, 20, tabBarSpace(context)),
            child: Column(children: [
              const Align(alignment: AlignmentDirectional.centerStart, child: Text('گیاه‌های من', style: T.largeTitle)),
              const Expanded(
                child: Center(
                  child: StateMessage(Ph.plant, 'هنوز گیاهی اضافه نکردی',
                      'از گیاهت عکس بگیر تا بشناسیمش، برنامه‌ی آب‌دهی بسازیم و جای مناسبش رو پیدا کنیم.'),
                ),
              ),
              PrimaryButton('اسکن اولین گیاه', () => openScan(context), icon: Ph.scan),
              TextButton(
                onPressed: () => tabIndex.value = 2,
                child: Text('یا از دانشنامه انتخاب کن', style: T.callout.copyWith(color: g.tint, fontWeight: FontWeight.w600)),
              ),
            ]),
          );
        }

        // دو ستون نامساوی (masonry): ستون راست با تیتر شروع می‌شود
        final colA = <Widget>[], colB = <Widget>[];
        const heights = [150.0, 128.0, 162.0, 138.0];
        for (var i = 0; i < shown.length; i++) {
          final card = StaggerIn(
            index: i,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _PlantCard(shown[i], figureHeight: heights[i % heights.length]),
            ),
          );
          (i.isEven ? colB : colA).add(card);
        }
        final headline = Padding(
          padding: const EdgeInsets.fromLTRB(2, 6, 2, 18),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: due > 0 ? '${fa(due)} گیاه\n' : 'همه\n', style: T.thin.copyWith(fontSize: 26, fontWeight: FontWeight.w800, color: g.ink)),
            TextSpan(text: due > 0 ? 'امروز تشنه‌ان' : 'سیراب‌ان', style: T.thin.copyWith(fontSize: 26, fontWeight: FontWeight.w300, color: g.ink)),
          ])),
        );

        return ListView(
          padding: EdgeInsets.fromLTRB(20, top, 20, tabBarSpace(context)),
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${fa(list.length)} گیاه · ${fa(rooms.length)} اتاق',
                      style: T.footnote.copyWith(color: g.muted, fontWeight: FontWeight.w600)),
                  const TwoWeight('من', 'گیاه‌های', boldFirst: true, size: 28),
                ]),
              ),
              if (list.isNotEmpty && !App.I.extras.onTrip) ...[
                Pressable(
                  label: 'دارم می‌رم سفر',
                  scale: 0.88,
                  onTap: () => openTrip(context),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: G.softShadow),
                    child: const Icon(Ph.suitcaseRolling, size: 21, color: Color(0xFF2F7FB8)),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Pressable(
                label: 'افزودن گیاه',
                scale: 0.88,
                onTap: () => openScan(context),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: G.softShadow),
                  child: Icon(Ph.plus, color: g.ink, size: 24),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            SizedBox(
              height: 42,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                _pill(context, 'همه', filter == null, () => setState(() => filter = null)),
                if (due > 0) _pill(context, 'تشنه · ${fa(due)}', filter == '#thirsty', () => setState(() => filter = filter == '#thirsty' ? null : '#thirsty')),
                if (low > 0) _pill(context, 'کم‌نور · ${fa(low)}', filter == '#lowlight', () => setState(() => filter = filter == '#lowlight' ? null : '#lowlight')),
                if (rooms.length > 1)
                  for (final r in rooms) _pill(context, r, filter == r, () => setState(() => filter = filter == r ? null : r)),
              ]),
            ),
            if (Account.I.available && !Account.I.signedIn) ...[
              const SizedBox(height: 14),
              BannerBox('با ورود، از گیاه‌ها و تاریخچه‌شون پشتیبان بگیر تا با عوض کردن گوشی گم نشن.', Ph.cloudArrowUp,
                  BannerKind.neutral, action: 'ورود', onAction: () => openLogin(context)),
            ],
            const SizedBox(height: 10),
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Text('موردی نیست', textAlign: TextAlign.center, style: T.callout.copyWith(color: g.muted)),
              )
            else
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Column(children: [headline, ...colA])),
                const SizedBox(width: 14),
                Expanded(child: Column(children: colB)),
              ]),
            const CuttingsSection(),
          ],
        );
      },
    );
  }

  Widget _pill(BuildContext context, String text, bool on, VoidCallback onTap) {
    final g = G.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Pressable(
        onTap: onTap,
        scale: 0.94,
        child: AnimatedContainer(
          duration: Motion.d(context, Motion.medium),
          curve: Motion.out,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: on ? g.ink : Colors.white,
            borderRadius: BorderRadius.circular(21),
          ),
          child: Text(text,
              style: T.footnote.copyWith(color: on ? Colors.white : g.ink, fontWeight: on ? FontWeight.w800 : FontWeight.w600, height: 1.2)),
        ),
      ),
    );
  }
}

/// کارت سفید یک گیاه در شبکه‌ی «گیاه‌های من» (طراحی ۳)
class _PlantCard extends StatelessWidget {
  final MyPlant m;
  final double figureHeight;
  const _PlantCard(this.m, {required this.figureHeight});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final (_, lightStatus) = lightLabel(m);
    final lowLight = lightStatus == LuxStatus.low || lightStatus == LuxStatus.dark;
    final due = m.isDueToday;
    final cut = PlantFigure.isCutout(m.speciesId, m.photoPath);
    final askSoil = App.I.prefs.askSoil;
    return Pressable(
      onTap: () => openMyPlant(context, m.id),
      scale: 0.97,
      haptic: false,
      label: m.nickname,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: g.card, borderRadius: BorderRadius.circular(26)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PlantFigure(
            m.speciesId,
            file: m.photoPath,
            height: figureHeight,
            radius: BorderRadius.circular(18),
            shadow: cut,
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.nickname, style: T.callout.copyWith(fontWeight: FontWeight.w700, height: 1.35), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(m.room, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.caption.copyWith(color: G.faint, fontSize: 11)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(due ? 'امروز' : relativeDayFa(m.nextWaterAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.callout.copyWith(fontWeight: FontWeight.w800, color: due ? G.water : g.ink, height: 1.3)),
                    if (lowLight) Text('کم‌نور', style: T.caption.copyWith(color: g.warnFg, fontWeight: FontWeight.w700, fontSize: 11)),
                  ]),
                ),
                Pressable(
                  label: askSoil ? 'خاک ${m.nickname} رو چک کن' : 'به ${m.nickname} آب دادم',
                  scale: 0.88,
                  onTap: () => waterTap(context, m),
                  child: WaterRing(
                    fraction: HomeScreen.waterLeft(m),
                    size: 48,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(color: due ? G.water : g.ink, shape: BoxShape.circle),
                      child: const Icon(Ph.dropFill, size: 17, color: Colors.white),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
