import 'package:flutter/material.dart';

import '../account.dart';
import '../data/app.dart';
import '../data/db.dart';
import '../routes.dart';
import '../ui/art.dart';
import '../ui/kit.dart';
import '../ui/profile_button.dart';
import '../ui/leaf.dart';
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
  bool shelf = false;
  bool searching = false;
  String query = '';

  bool _match(MyPlant m) {
    if (query.trim().isNotEmpty) {
      final q = query.trim();
      final p = App.I.plants.byId(m.speciesId);
      if (!m.nickname.contains(q) && !m.room.contains(q) && !(p?.nameFa.contains(q) ?? false)) return false;
    }
    return switch (filter) {
      null => true,
      '#thirsty' => m.isDueToday,
      '#lowlight' => lightLabel(m).$2 == LuxStatus.low || lightLabel(m).$2 == LuxStatus.dark,
      final r => m.room == r,
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final list = App.I.myPlants;
        final due = list.where((m) => m.isDueToday).length;
        final low = list.where((m) => const [LuxStatus.low, LuxStatus.dark].contains(lightLabel(m).$2)).length;
        final rooms = list.map((m) => m.room).toSet().toList();
        final shown = list.where(_match).toList()..sort((a, b) => a.nextWaterAt.compareTo(b.nextWaterAt));
        final top = MediaQuery.of(context).padding.top + 12;

        final header = Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(list.isEmpty ? 'هنوز گیاهی نیست' : '${fa(list.length)} گیاه${due > 0 ? ' · ${fa(due)} تا تشنه' : ''}',
                  style: KT.sm.copyWith(color: K.mutedFg)),
              Text('باغچه', style: KT.title),
            ]),
          ),
          if (list.isNotEmpty) ...[
            KIconButton(shelf ? Ph.listChecks : Ph.stack, shelf ? 'نمای فهرست' : 'نمای قفسه', () => setState(() => shelf = !shelf)),
            KIconButton(Ph.magnifyingGlass, 'جستجو', () => setState(() {
                  searching = !searching;
                  if (!searching) query = '';
                })),
          ],
          KIconButton(Ph.plus, 'افزودن گیاه', () => openScan(context), variant: KVariant.outline),
          const SizedBox(width: 8),
          const ProfileButton(),
        ]);

        if (list.isEmpty) {
          return Padding(
            padding: EdgeInsets.fromLTRB(20, top, 20, tabBarSpace(context)),
            child: Column(children: [
              header,
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: KEmpty(
                      icon: Ph.plant,
                      tone: Tone.leaf,
                      title: 'باغچه‌ت هنوز خالیه',
                      body: 'با یه عکس از اولین گلدونت، شناسنامه‌ش رو بساز تا برنامه‌ی آب و جای مناسبش رو پیدا کنیم.',
                      actions: [
                        KButton('افزودن اولین گیاه', () => openScan(context), icon: Ph.plus),
                        KButton('از دانشنامه انتخاب کن', () => tabIndex.value = 2, variant: KVariant.ghost, size: KSize.lg),
                      ],
                    ),
                  ),
                ),
              ),
            ]),
          );
        }

        // گروه‌بندی بر اساس اتاق
        final byRoom = <String, List<MyPlant>>{};
        for (final m in shown) {
          byRoom.putIfAbsent(m.room, () => []).add(m);
        }

        return ListView(
          padding: EdgeInsets.fromLTRB(20, top, 20, tabBarSpace(context)),
          children: [
            header,
            if (searching) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: KField(hint: 'اسم گیاه یا اتاق…', autofocus: true, onChanged: (v) => setState(() => query = v))),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => setState(() {
                    searching = false;
                    query = '';
                  }),
                  child: Text('لغو', style: KT.sb.copyWith(color: K.leaf)),
                ),
              ]),
            ],
            const SizedBox(height: 14),
            SizedBox(
              height: 38,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                KChip('همه', selected: filter == null, onTap: () => setState(() => filter = null)),
                if (due > 0) ...[
                  const SizedBox(width: 8),
                  KChip('تشنه · ${fa(due)}', dot: K.clayAccent, selected: filter == '#thirsty', onTap: () => setState(() => filter = filter == '#thirsty' ? null : '#thirsty')),
                ],
                if (low > 0) ...[
                  const SizedBox(width: 8),
                  KChip('نور کم · ${fa(low)}', dot: K.sun, selected: filter == '#lowlight', onTap: () => setState(() => filter = filter == '#lowlight' ? null : '#lowlight')),
                ],
                if (rooms.length > 1)
                  for (final r in rooms) ...[
                    const SizedBox(width: 8),
                    KChip(r, selected: filter == r, onTap: () => setState(() => filter = filter == r ? null : r)),
                  ],
              ]),
            ),
            if (Account.I.available && !Account.I.signedIn) ...[
              const SizedBox(height: 14),
              KNote('با ورود، از گیاه‌ها و تاریخچه‌شون پشتیبان بگیر تا با عوض کردن گوشی گم نشن.',
                  icon: Ph.cloudArrowUp, tone: Tone.water, action: 'ورود', onAction: () => openLogin(context)),
            ],
            const SizedBox(height: 8),
            if (shown.isEmpty)
              query.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 24),
                      child: ArtState(
                        fill: false,
                        artHeight: 210,
                        art: 'empty_search',
                        title: 'توی باغچه‌ت نیست',
                        body: 'گیاهی به اسم «$query» توی باغچه‌ت نداری. می‌خوای اضافه‌ش کنی یا توی دانشنامه دنبالش بگردی؟',
                        actions: [
                          PillButton('اضافه کردن گیاه', () => openScan(context), icon: Ph.plus),
                          PillButton('جستجو در دانشنامه', () => tabIndex.value = 2, icon: Ph.bookOpenText, outline: true, height: 52),
                        ],
                      ),
                    )
                  : const KEmpty(icon: Ph.magnifyingGlass, title: 'موردی نیست')
            else if (shelf)
              _Shelves(shown)
            else
              for (final e in byRoom.entries) ...[
                const SizedBox(height: 10),
                KSection(e.key, meta: '${fa(e.value.length)} گیاه'),
                const SizedBox(height: 10),
                for (var i = 0; i < e.value.length; i++)
                  StaggerIn(index: i, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: GardenCard(e.value[i]))),
              ],
            const CuttingsSection(),
          ],
        );
      },
    );
  }
}

/// کارت گیاه در باغچه (کامپوننت Card/Plant فیگما): عکس بیرون‌زده، نام، جا، برچسب وضعیت، حلقه‌ی روزهای آب
class GardenCard extends StatelessWidget {
  final MyPlant m;
  const GardenCard(this.m, {super.key});

  @override
  Widget build(BuildContext context) {
    final (_, lightStatus) = lightLabel(m);
    final lowLight = lightStatus == LuxStatus.low || lightStatus == LuxStatus.dark;
    final due = m.isDueToday;
    final days = HomeScreen.daysLeft(m);
    final askSoil = App.I.prefs.askSoil;
    final (tagText, tone, icon) = due
        ? ('امروز آب', Tone.clay, Ph.dropFill)
        : lowLight
            ? ('نور کمه', Tone.sun, Ph.sunDim)
            : days <= 1
                ? ('فردا آب', Tone.water, Ph.drop)
                : ('حالش خوبه', Tone.leaf, Ph.leaf);
    return KCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      onTap: () => openMyPlant(context, m.id),
      label: m.nickname,
      child: Row(children: [
        PopOutPlant(m.speciesId, file: m.photoPath, size: 64, tile: tone.bg),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m.nickname, maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.pb),
            Text(m.room, maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.x.copyWith(color: K.mutedFg)),
            const SizedBox(height: 6),
            KTag(tagText, tone: tone, icon: icon),
          ]),
        ),
        const SizedBox(width: 8),
        KTap(
          label: askSoil ? 'خاک ${m.nickname} رو چک کن' : 'به ${m.nickname} آب دادم',
          scale: 0.9,
          onTap: () => waterTap(context, m),
          child: KWaterRing(fraction: HomeScreen.waterLeft(m), daysLeft: days),
        ),
      ]),
    );
  }
}

/// نمای قفسه: گیاه‌ها روی طبقه‌های چوبی، دوتا دوتا
class _Shelves extends StatelessWidget {
  final List<MyPlant> plants;
  const _Shelves(this.plants);

  @override
  Widget build(BuildContext context) {
    final rows = <List<MyPlant>>[];
    for (var i = 0; i < plants.length; i += 2) {
      rows.add(plants.sublist(i, (i + 2).clamp(0, plants.length)));
    }
    return Column(children: [
      for (final r in rows)
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: SizedBox(
            height: 230,
            child: Stack(children: [
              Positioned(left: 0, right: 0, top: 168, height: 12, child: Container(decoration: ShapeDecoration(color: K.paper, shape: kShape(6)))),
              Positioned(left: 0, right: 0, top: 180, height: 6, child: Container(decoration: ShapeDecoration(color: K.muted, shape: kShape(3)))),
              Row(children: [
                for (final m in r)
                  Expanded(
                    child: KTap(
                      label: m.nickname,
                      onTap: () => openMyPlant(context, m.id),
                      child: Column(children: [
                        SizedBox(height: 170, child: PlantFigure(m.speciesId, file: m.photoPath, shadow: false, radius: BorderRadius.circular(20))),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: ShapeDecoration(color: K.card, shape: StadiumBorder(side: const BorderSide(color: K.border))),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            if (m.isDueToday) ...[Container(width: 7, height: 7, decoration: const BoxDecoration(color: K.clayAccent, shape: BoxShape.circle)), const SizedBox(width: 6)],
                            Text(m.nickname, style: KT.xb),
                            const SizedBox(width: 6),
                            Text(m.isDueToday ? 'امروز' : relativeDayFa(m.nextWaterAt), style: KT.x.copyWith(color: K.mutedFg)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                if (r.length == 1) const Expanded(child: SizedBox()),
              ]),
            ]),
          ),
        ),
    ]);
  }
}
