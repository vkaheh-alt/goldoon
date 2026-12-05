import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/db.dart';
import '../routes.dart';
import '../ui/leaf.dart';
import '../ui/theme.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../data/season_tips.dart';
import 'care_sheets.dart';
import 'care_more.dart';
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
              leading: PlantFigure(m.speciesId, file: m.photoPath, width: 46, height: 50, radius: BorderRadius.circular(14), shadow: false),
              onTap: () => openMyPlant(context, m.id),
              trailing: RowCapsule(app.prefs.askSoil ? 'چک کن' : 'آب دادم', () => waterTap(context, m)),
            ),
          for (final m in upcoming.where((m) => !m.isDueToday && m.id != hero?.id && !noLight.contains(m)).take(3))
            ListRow(
              title: m.nickname,
              subtitle: m.room,
              leading: PlantFigure(m.speciesId, file: m.photoPath, width: 46, height: 50, radius: BorderRadius.circular(14), shadow: false),
              onTap: () => openMyPlant(context, m.id),
              value: relativeDayFa(m.nextWaterAt),
              valueColor: g.ink,
            ),
          for (final m in noLight)
            ListRow(
              title: m.nickname,
              subtitle: 'نور جای گلدان ثبت نشده',
              leading: PlantFigure(m.speciesId, file: m.photoPath, width: 46, height: 50, radius: BorderRadius.circular(14), shadow: false),
              onTap: () => openMyPlant(context, m.id),
              trailing: RowCapsule('بسنج', () => openLux(context, plantId: m.id)),
            ),
        ];

        final hour = DateTime.now().hour;
        final greet = hour < 5 ? 'شب' : hour < 12 ? 'صبح' : hour < 17 ? 'ظهر' : hour < 20 ? 'عصر' : 'شب';
        void startCheck() {
          if (app.prefs.askSoil && due.length >= 2) {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CheckAllScreen()));
          } else if (hero != null) {
            waterTap(context, hero);
          }
        }

        var i = 0;
        return ListView(
          padding: EdgeInsets.fromLTRB(22, MediaQuery.of(context).padding.top + 14, 22, tabBarSpace(context)),
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(todayFa(), style: T.footnote.copyWith(color: g.muted)),
                  TwoWeight(greet, 'بخیر', size: 32),
                ]),
              ),
              FillIconButton(Icons.tune_rounded, 'تنظیمات', () => openSettings(context)),
            ]),
            if (app.extras.onTrip) ...[
              const SizedBox(height: 12),
              BannerBox('حالت سفر روشنه؛ تا ${shortDateFa(app.extras.tripBack)} یادآوری نمی‌فرستیم.', Icons.luggage_rounded, BannerKind.neutral,
                  action: 'برگشتم', onAction: () => endTrip(context)),
            ],
            for (final id in app.extras.propReminders)
              if (DateTime.now().month >= 6 && DateTime.now().month <= 9 && app.plants.byId(id) != null) ...[
                const SizedBox(height: 12),
                BannerBox('تابستونه؛ وقت قلمه‌ی ${app.plants.byId(id)!.nameFa}', Icons.content_cut_rounded, BannerKind.neutral,
                    action: 'راهنما', onAction: () {
                  app.extras.propReminders = [for (final x in app.extras.propReminders) if (x != id) x];
                  openPropagate(context, id);
                }),
              ],
            if (pending > 0) ...[
              const SizedBox(height: 12),
              BannerBox('${fa(pending)} عکس در صف شناسایی؛ با اتصال به اینترنت دوباره امتحان می‌کنیم', Icons.hourglass_top_rounded,
                  BannerKind.neutral),
            ],
            const SizedBox(height: 18),
            StaggerIn(
              index: i++,
              child: hero != null ? _HeroPlantCard(hero, dueCount: due.length, onCheck: startCheck) : _EmptyHero(featured?.id),
            ),
            if (tip != null) ...[
              const SizedBox(height: 12),
              StaggerIn(index: i++, child: _TipCard(tip.$1, tip.$2)),
            ],
            const SizedBox(height: 12),
            StaggerIn(
              index: i++,
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: _NumberCard(
                      label: 'گیاه‌های من',
                      value: fa(mine.length),
                      foot: mine.isEmpty ? 'هنوز هیچی' : due.isEmpty ? 'همه سیراب‌ان' : '${fa(due.length)} گیاه امروز نوبتشه',
                      footColor: due.isEmpty ? g.tint : G.water,
                      onTap: () => tabIndex.value = 1,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: _LightCard(lastLuxPlant)),
                ]),
              ),
            ),
            if (others.isNotEmpty) ...[
              const SizedBox(height: 22),
              const SectionTitle('بعدی‌ها'),
              const SizedBox(height: 8),
              StaggerIn(index: i++, child: GroupedSection(rows: others, dividerInset: 74)),
            ],
            const SizedBox(height: 12),
            StaggerIn(
              index: i++,
              child: GroupedSection(dividerInset: 68, rows: [
                ListRow(
                  title: 'گیاهم چشه؟',
                  subtitle: 'بنویس چی شده، مثل وقتی به یه دوست می‌گی',
                  leading: const RowIcon(Icons.chat_bubble_outline_rounded, Color(0xFFB07B2C)),
                  onTap: () => openAsk(context),
                ),
                ListRow(
                  title: 'تشخیص با عکس یا چند سؤال',
                  subtitle: 'برگ زرد، لکه، آفت، پژمردگی',
                  leading: const RowIcon(Icons.healing_rounded, Color(0xFFB4483A)),
                  onTap: () => openDiagnose(context),
                ),
                if (mine.isNotEmpty && !app.extras.onTrip)
                  ListRow(
                    title: 'دارم می‌رم سفر',
                    subtitle: 'برنامه‌ی آب گیاه‌ها و پیام برای همسایه',
                    leading: const RowIcon(Icons.luggage_rounded, Color(0xFF2F7FB8)),
                    onTap: () => openTrip(context),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            StaggerIn(index: i++, child: const FinderEntryCard()),
          ],
        );
      },
    );
  }
}

/// کارت بزرگ سفید: گیاهی که امروز (یا زودتر از بقیه) آب می‌خواهد؛ دکمه‌ی گرد زیتونی = چک کردن خاک
class _HeroPlantCard extends StatelessWidget {
  final MyPlant m;
  final int dueCount;
  final VoidCallback onCheck;
  const _HeroPlantCard(this.m, {required this.dueCount, required this.onCheck});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final due = m.isDueToday;
    final askSoil = App.I.prefs.askSoil;
    final cut = PlantFigure.isCutout(m.speciesId, m.photoPath);
    final cta = !due
        ? 'زودتر چک کن'
        : dueCount >= 2 && askSoil
            ? 'خاک ${fa(dueCount)} گیاه رو چک کن'
            : askSoil
                ? 'خاکش رو چک کن'
                : 'آب دادم';
    return Pressable(
      onTap: () => openMyPlant(context, m.id),
      scale: 0.98,
      haptic: false,
      label: m.nickname,
      child: Container(
        height: 300,
        decoration: BoxDecoration(color: g.card, borderRadius: BorderRadius.circular(32)),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          // گیاه در پایین سمت چپ
          Positioned(
            left: cut ? 10 : 18,
            bottom: cut ? 8 : 18,
            width: cut ? 178 : 150,
            height: cut ? 228 : 190,
            child: Hero(
              tag: 'plant-${m.id}',
              child: PlantFigure(m.speciesId, file: m.photoPath, radius: BorderRadius.circular(24)),
            ),
          ),
          Positioned(
            top: 20,
            right: 22,
            left: cut ? 150 : 176,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(due ? 'امروز نوبتشه' : 'آب بعدی ${relativeDayFa(m.nextWaterAt)}',
                  style: T.caption.copyWith(color: due ? G.water : g.tint, fontWeight: FontWeight.w800)),
              Text(m.nickname, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.title2.copyWith(fontSize: 24, height: 1.3)),
              Text('${m.room} · آخرین آب ${relativeDayFa(m.lastWateredAt)}',
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: T.caption.copyWith(color: G.faint)),
              const SizedBox(height: 12),
              WaterSegments(HomeScreen.waterLeft(m), color: due ? G.water : G.leaf),
            ]),
          ),
          Positioned(
            right: 22,
            bottom: 22,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(cta, style: T.footnote.copyWith(color: g.muted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              PulseButton(
                icon: Icons.arrow_back_rounded,
                label: cta,
                pulsing: due,
                size: 72,
                color: G.leaf,
                iconColor: Colors.white,
                onTap: onCheck,
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// وقتی هنوز گیاهی نیست: «گیاه امروز» از دانشنامه + دعوت به اسکن
class _EmptyHero extends StatelessWidget {
  final String? speciesId;
  const _EmptyHero(this.speciesId);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Container(
      height: 300,
      decoration: BoxDecoration(color: g.card, borderRadius: BorderRadius.circular(32)),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned(left: 18, bottom: 18, width: 150, height: 200, child: PlantFigure(speciesId, radius: BorderRadius.circular(24))),
        Positioned(
          top: 22,
          right: 22,
          left: 180,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('شروع', style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
            const TwoWeight('گیاهت', 'اولین', boldFirst: true, size: 26),
            const SizedBox(height: 4),
            Text('ازش عکس بگیر تا بشناسیمش و یادت بندازیم کی آب بدی', style: T.footnote.copyWith(color: g.muted)),
          ]),
        ),
        Positioned(
          right: 22,
          bottom: 22,
          child: PulseButton(
            icon: Icons.center_focus_weak_rounded,
            label: 'شناسایی با دوربین',
            size: 72,
            color: G.leaf,
            iconColor: Colors.white,
            onTap: () => openScan(context),
          ),
        ),
      ]),
    );
  }
}

/// کارت عدد ساده (طراحی ۳)
class _NumberCard extends StatelessWidget {
  final String label, value, foot;
  final Color footColor;
  final VoidCallback onTap;
  const _NumberCard({required this.label, required this.value, required this.foot, required this.footColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Pressable(
      onTap: onTap,
      scale: 0.96,
      label: '$label: $value',
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(color: g.card, borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: T.caption.copyWith(color: G.faint)),
          Text(value, style: T.number.copyWith(fontSize: 34, height: 1.25)),
          Text(foot, style: T.caption.copyWith(color: footColor, fontWeight: FontWeight.w700, fontSize: 11)),
        ]),
      ),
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
      label: lux == null ? 'نورسنج' : 'آخرین نور سنجیده: ${fa(lux)} لوکس',
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        decoration: BoxDecoration(color: g.card, borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(lux == null ? 'نورسنج' : 'آخرین نور سنجیده', style: T.caption.copyWith(color: G.faint)),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Text(lux == null ? 'بسنج' : fa(lux), style: T.number.copyWith(fontSize: 34, height: 1.25))),
            LightDial(lux: lux, target: p?.target, width: 54, stroke: 6),
          ]),
          Text(lux == null ? 'نور جای گلدون' : 'لوکس · ${m!.room} · $status',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: T.caption.copyWith(color: G.faint, fontSize: 11)),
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
        onTap: () => openAdvisor(context),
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
                const Text('مشاور خرید گیاه', style: T.headline),
                Text('برای خونه، هدیه یا محل کار؛ با دلیل و بر اساس نور واقعی', style: T.footnote.copyWith(color: g.muted)),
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
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(color: g.tint, borderRadius: BorderRadius.circular(26)),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(color: Color(0x26FFFFFF), shape: BoxShape.circle),
            child: Icon(tip.id == 'summer_sun' ? Icons.wb_sunny_rounded : Icons.ac_unit_rounded, size: 22, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('نکته‌ی فصل · ${fa(plants.length)} گیاهت', style: T.caption.copyWith(color: Colors.white, fontSize: 11)),
              Text(tip.title, style: T.callout.copyWith(color: Colors.white, fontWeight: FontWeight.w700, height: 1.5)),
            ]),
          ),
          const SizedBox(width: 8),
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(color: G.leafDeep, shape: BoxShape.circle),
            child: const Icon(Icons.arrow_back_rounded, size: 18, color: Colors.white),
          ),
        ]),
      ),
    );
  }
}
