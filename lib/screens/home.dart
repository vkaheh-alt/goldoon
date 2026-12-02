import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/db.dart';
import '../routes.dart';
import '../ui/leaf.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../data/season_tips.dart';
import 'care_sheets.dart';
import 'check_all.dart';
import 'my_plants.dart';
import 'shell.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// سهم باقی‌مانده تا آب بعدی (۱ = تازه آب خورده، ۰ = موعدش رسیده)
  static double waterLeft(MyPlant m) {
    final span = (m.interval * dayMs).toDouble();
    if (span <= 0) return 0;
    return ((m.nextWaterAt - DateTime.now().millisecondsSinceEpoch) / span).clamp(0, 1).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final g = G.of(context);
        final app = App.I;
        final mine = app.myPlants;
        final due = mine.where((m) => m.isDueToday).toList()..sort((a, b) => a.nextWaterAt.compareTo(b.nextWaterAt));
        final upcoming = [...mine]..sort((a, b) => a.nextWaterAt.compareTo(b.nextWaterAt));
        final hero = due.isNotEmpty ? due.first : (upcoming.isNotEmpty ? upcoming.first : null);
        final noLight = mine.where((m) => m.lastLux == null).take(2).toList();
        final day = DateTime.now().millisecondsSinceEpoch ~/ dayMs;
        final withPhoto = app.plants.all.where((p) => app.plants.hasPhoto(p.id)).toList();
        final featured = withPhoto.isEmpty ? null : withPhoto[day % withPhoto.length];
        final pending = app.prefs.pendingPhotos.length;
        final measured = mine.where((m) => m.lastLux != null).toList()
          ..sort((a, b) => (b.lastLuxAt ?? 0).compareTo(a.lastLuxAt ?? 0));
        final lastLuxPlant = measured.isEmpty ? null : measured.first;
        final tip = app.prefs.seasonTips
            ? activeTip(now: DateTime.now(), mine: mine, species: app.plants.byId, isDone: app.prefs.tipDone)
            : null;

        final others = <Widget>[
          for (final m in due.skip(1))
            ListRow(
              title: m.nickname,
              subtitle: 'امروز آب · ${m.room}',
              leading: LeafPhoto(m.speciesId, width: 48, height: 48, big: 22, small: 8, file: m.photoPath),
              onTap: () => openMyPlant(context, m.id),
              trailing: RowCapsule(app.prefs.askSoil ? 'چک کن' : 'آب دادم', () => waterTap(context, m)),
            ),
          for (final m in noLight)
            ListRow(
              title: m.nickname,
              subtitle: 'نور جای گلدان ثبت نشده',
              leading: LeafPhoto(m.speciesId, width: 48, height: 48, big: 22, small: 8, file: m.photoPath),
              onTap: () => openMyPlant(context, m.id),
              trailing: RowCapsule('بسنج', () => openLux(context, plantId: m.id)),
            ),
        ];

        final (countText, line1, line2) = mine.isEmpty
            ? ('۰', 'هنوز گیاهی', 'اضافه نکردی')
            : due.isEmpty
                ? ('۰', 'همه سیراب‌اند', 'امروز کاری نیست')
                : (fa(due.length), 'گیاه امروز', 'تشنه‌ست');

        var i = 0;
        return Stack(children: [
          const Positioned(top: -40, left: -90, child: GrowthRings()),
          ListView(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 20, tabBarSpace(context)),
            children: [
              Row(children: [
                Expanded(child: Text(todayFa(), style: T.footnote.copyWith(color: g.muted, fontWeight: FontWeight.w600))),
                Icon(Icons.eco_rounded, size: 18, color: g.tint),
                const SizedBox(width: 4),
                Text('گلدون', style: T.headline.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(width: 12),
                FillIconButton(Icons.tune_rounded, 'تنظیمات', () => openSettings(context)),
              ]),
              const SizedBox(height: 12),
              StaggerIn(
                index: i++,
                child: SizedBox(
                  height: 104,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    GlowCount(countText),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: '$line1\n', style: T.title2),
                            TextSpan(text: line2, style: T.title2.copyWith(color: g.muted)),
                          ]),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
              if (pending > 0) ...[
                const SizedBox(height: 12),
                BannerBox('${fa(pending)} عکس در صف شناسایی؛ با اتصال به اینترنت دوباره امتحان می‌کنیم', Icons.hourglass_top_rounded,
                    BannerKind.neutral),
              ],
              const SizedBox(height: 16),
              StaggerIn(
                index: i++,
                child: hero != null
                    ? _HeroPlantCard(hero, onWater: () {
                        if (app.prefs.askSoil && due.length >= 2) {
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CheckAllScreen()));
                        } else {
                          waterTap(context, hero);
                        }
                      })
                    : _EmptyHero(featured?.id),
              ),
              if (app.prefs.askSoil && due.length >= 2) ...[
                const SizedBox(height: 12),
                SecondaryButton('خاک ${fa(due.length)} گیاه رو پشت سر هم چک کن',
                    () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CheckAllScreen())),
                    icon: Icons.touch_app_rounded),
              ],
              if (tip != null) ...[
                const SizedBox(height: 12),
                StaggerIn(index: i++, child: _TipCard(tip.$1, tip.$2)),
              ],
              const SizedBox(height: 12),
              StaggerIn(
                index: i++,
                child: IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(child: _LightCard(lastLuxPlant)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(children: [
                        Expanded(
                          child: StatTile(
                            value: fa(mine.length),
                            label: 'گیاه من',
                            icon: Icons.eco_outlined,
                            onTap: () => tabIndex.value = 1,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: StatTile(
                            value: '',
                            label: 'گیاهم مریضه',
                            icon: Icons.healing_rounded,
                            iconColor: g.warnFg,
                            onTap: () => openDiagnose(context),
                          ),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),
              if (others.isNotEmpty) ...[
                const SizedBox(height: 22),
                const SectionTitle('بعدی‌ها'),
                const SizedBox(height: 10),
                StaggerIn(index: i++, child: GroupedSection(rows: others, dividerInset: 76)),
              ],
              const SizedBox(height: 22),
              StaggerIn(index: i++, child: const FinderEntryCard()),
            ],
          ),
        ]);
      },
    );
  }
}

/// کارت برگ‌شکل گیاهی که امروز (یا زودتر از بقیه) آب می‌خواهد
class _HeroPlantCard extends StatelessWidget {
  final MyPlant m;
  final VoidCallback onWater;
  const _HeroPlantCard(this.m, {required this.onWater});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final p = App.I.plants.byId(m.speciesId);
    final left = HomeScreen.waterLeft(m);
    final due = m.isDueToday;
    return Pressable(
      onTap: () => openMyPlant(context, m.id),
      scale: 0.98,
      haptic: false,
      child: SizedBox(
        height: 268,
        child: Stack(fit: StackFit.expand, children: [
          Hero(tag: 'plant-${m.id}', child: LeafPhoto(m.speciesId, big: 120, small: 32, file: m.photoPath)),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: leafRadius(120, 32),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.35, 1],
                  colors: [Color(0x000B110E), Color(0xE60B110E)],
                ),
              ),
            ),
          ),
          Positioned(
            top: 18,
            right: 18,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                color: const Color(0xB30B110E),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text('تا آب بعدی', style: T.caption.copyWith(color: const Color(0xFFC7D2CB), fontSize: 11)),
                  const SizedBox(height: 4),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    WaterSegments(left, color: due ? g.waterFg : g.tint),
                    const SizedBox(width: 8),
                    Text(due ? 'امروز' : relativeDayFa(m.nextWaterAt), style: T.footnote.copyWith(fontWeight: FontWeight.w800, color: g.ink)),
                  ]),
                ]),
              ),
            ),
          ),
          Positioned(
            right: 22,
            left: 18,
            bottom: 18,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(m.nickname, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.title2.copyWith(color: g.ink)),
                  Text('${m.room} · ${p?.nameFa ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: T.footnote.copyWith(color: const Color(0xFFC7D2CB))),
                ]),
              ),
              const SizedBox(width: 12),
              PulseButton(
                icon: Icons.water_drop_rounded,
                label: App.I.prefs.askSoil ? 'خاک رو چک کن' : 'آب دادم',
                pulsing: due,
                color: due ? null : g.ink,
                onTap: onWater,
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// وقتی هنوز گیاهی نیست: کارت برگ‌شکل «گیاه امروز» از دانشنامه + دعوت به اسکن
class _EmptyHero extends StatelessWidget {
  final String? speciesId;
  const _EmptyHero(this.speciesId);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return SizedBox(
      height: 268,
      child: Stack(fit: StackFit.expand, children: [
        LeafPhoto(speciesId, big: 120, small: 32),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: leafRadius(120, 32),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.3, 1],
                colors: [Color(0x000B110E), Color(0xF00B110E)],
              ),
            ),
          ),
        ),
        Positioned(
          right: 22,
          left: 18,
          bottom: 18,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text('اولین گیاهت', style: T.title2.copyWith(color: g.ink)),
                Text('ازش عکس بگیر تا بشناسیمش و یادت بندازیم کی آب بدی', style: T.footnote.copyWith(color: const Color(0xFFC7D2CB))),
              ]),
            ),
            const SizedBox(width: 12),
            PulseButton(icon: Icons.center_focus_weak_rounded, label: 'شناسایی با دوربین', onTap: () => openScan(context)),
          ]),
        ),
      ]),
    );
  }
}

/// کارت نور: صفحه‌ی نیم‌دایره با آخرین نور ثبت‌شده؛ لمس = لوکس‌متر
class _LightCard extends StatelessWidget {
  final MyPlant? m;
  const _LightCard(this.m);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final p = m == null ? null : App.I.plants.byId(m!.speciesId);
    final lux = m?.lastLux;
    final (status, _) = m == null ? ('', null) : lightLabel(m!);
    return Pressable(
      onTap: () => tabIndex.value = 3,
      scale: 0.96,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        decoration: BoxDecoration(color: g.card, borderRadius: BorderRadius.circular(26)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          LightDial(lux: lux, target: p?.target),
          const SizedBox(height: 2),
          Text(lux == null ? 'بسنج' : fa(lux), style: T.title2.copyWith(height: 1.2)),
          Text(lux == null ? 'نور همین‌جا' : 'لوکس · $status', style: T.caption.copyWith(color: g.muted)),
        ]),
      ),
    );
  }
}

/// ورودی «گیاه مناسب من»
class FinderEntryCard extends StatelessWidget {
  const FinderEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Material(
      color: g.card,
      borderRadius: sectionRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openFinder(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            SizedBox(
              width: 80,
              height: 52,
              child: Stack(children: [
                Positioned(right: 0, child: _ring(context, 'zamioculcas-zamiifolia')),
                Positioned(left: 0, child: _ring(context, 'hoya-carnosa')),
              ]),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('گیاه مناسب من', style: T.headline),
                Text('با چند سؤال، گیاه درست رو برای خونه یا محل کارت پیدا کن', style: T.footnote.copyWith(color: g.muted)),
              ]),
            ),
            ForwardChevron(color: g.muted.withOpacity(0.45)),
          ]),
        ),
      ),
    );
  }

  Widget _ring(BuildContext context, String id) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: G.of(context).card, shape: BoxShape.circle),
        child: PlantBubble(id, 46),
      );
}

/// کارت نکته‌ی فصل (فقط وقتی به گیاه‌های کاربر ربط دارد)
class _TipCard extends StatelessWidget {
  final SeasonTip tip;
  final List<MyPlant> plants;
  const _TipCard(this.tip, this.plants);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Pressable(
      label: tip.title,
      scale: 0.98,
      onTap: () => showTipSheet(context, tip, plants),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(32),
            topRight: Radius.circular(32),
            bottomRight: Radius.circular(32),
            bottomLeft: Radius.circular(56),
          ),
          border: Border.all(color: g.warnFg.withOpacity(0.28)),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            stops: const [0, 0.6],
            colors: [g.warnFg.withOpacity(0.12), g.card],
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(tip.id == 'summer_sun' ? Icons.wb_sunny_rounded : Icons.ac_unit_rounded, size: 16, color: g.warnFg),
            const SizedBox(width: 6),
            Text(tip.badge, style: T.caption.copyWith(color: g.warnFg, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 6),
          Text(tip.title, style: T.title2.copyWith(fontSize: 19, height: 1.5)),
          const SizedBox(height: 2),
          Text('${fa(plants.length)} تا از گیاه‌هات درگیرن. ${tip.summary}', style: T.footnote.copyWith(color: const Color(0xFFC7D2CB))),
          const SizedBox(height: 10),
          Row(children: [
            for (var k = 0; k < plants.length && k < 3; k++)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: PlantBubble(plants[k].speciesId, 30),
              ),
            if (plants.length > 3) Text('+${fa(plants.length - 3)}', style: T.caption.copyWith(color: g.muted)),
            const Spacer(),
            Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: g.warnFg.withOpacity(0.16), borderRadius: BorderRadius.circular(18)),
              child: Text('چی کار کنم؟', style: T.footnote.copyWith(color: g.warnFg, fontWeight: FontWeight.w800)),
            ),
          ]),
        ]),
      ),
    );
  }
}
