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
import '../data/season_tips.dart';
import 'care_sheets.dart';
import 'care_more.dart';
import 'check_all.dart';
import 'my_plants.dart';
import 'shell.dart';
import '../ui/ph.dart';
import '../ui/illus.dart';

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
        final todayStart = startOfDay(nowMs());
        final doneToday = mine.where((m) => !m.isDueToday && m.lastWateredAt >= todayStart).toList();
        final next = upcoming.where((m) => !m.isDueToday).toList();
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
          for (final m in upcoming.where((m) => !m.isDueToday && !noLight.contains(m)).take(3))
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
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(todayFa(), style: T.footnote.copyWith(color: g.muted)),
                  Text(Account.I.displayName.isEmpty ? '$greet بخیر' : '$greet بخیر، ${Account.I.displayName}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: T.title1.copyWith(fontSize: 26, fontWeight: FontWeight.w800)),
                ]),
              ),
              FillIconButton(Ph.slidersHorizontal, 'تنظیمات', () => openSettings(context)),
            ]),
            if (mine.isNotEmpty) ...[
              const SizedBox(height: 16),
              _WeekStrip(mine),
            ],
            if (app.extras.onTrip) ...[
              const SizedBox(height: 12),
              BannerBox('حالت سفر روشنه؛ تا ${shortDateFa(app.extras.tripBack)} یادآوری نمی‌فرستم.', Ph.suitcaseRolling, BannerKind.neutral,
                  action: 'برگشتم', onAction: () => endTrip(context)),
            ],
            for (final id in app.extras.propReminders)
              if (DateTime.now().month >= 6 && DateTime.now().month <= 9 && app.plants.byId(id) != null) ...[
                const SizedBox(height: 12),
                BannerBox('تابستونه؛ وقت قلمه‌ی ${app.plants.byId(id)!.nameFa}', Ph.scissors, BannerKind.neutral,
                    action: 'راهنما', onAction: () {
                  app.extras.propReminders = [for (final x in app.extras.propReminders) if (x != id) x];
                  openPropagate(context, id);
                }),
              ],
            if (pending > 0) ...[
              const SizedBox(height: 12),
              BannerBox('${fa(pending)} عکس در صف شناسایی؛ وقتی اینترنت وصل شد دوباره امتحان می‌کنم', Ph.hourglassHigh,
                  BannerKind.neutral),
            ],
            const SizedBox(height: 18),
            StaggerIn(
              index: i++,
              child: mine.isEmpty
                  ? _EmptyHero(featured?.id)
                  : _TodayHero(due: due, done: doneToday, next: next.isEmpty ? null : next.first, onCheck: startCheck),
            ),
            if (due.isNotEmpty || doneToday.isNotEmpty) ...[
              const SizedBox(height: 22),
              Row(children: [
                const Expanded(child: SectionTitle('کارهای امروز')),
                Text('${fa(doneToday.length)} از ${fa(due.length + doneToday.length)}', style: T.caption.copyWith(color: g.muted)),
              ]),
              const SizedBox(height: 8),
              for (final m in due) Padding(padding: const EdgeInsets.only(bottom: 10), child: _TaskRow(m, done: false)),
              for (final m in doneToday) Padding(padding: const EdgeInsets.only(bottom: 10), child: _TaskRow(m, done: true)),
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
                  Expanded(
                    child: _NumberCard(
                      label: 'باغچه‌ی من',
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
            if (mine.isNotEmpty && !app.extras.onTrip) ...[
              const SizedBox(height: 12),
              StaggerIn(index: i++, child: _TripCard(mine.length)),
            ],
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
                  leading: const RowIcon(Ph.chatCircleDots, Color(0xFFB07B2C)),
                  onTap: () => openAsk(context),
                ),
                ListRow(
                  title: 'تشخیص با عکس یا چند سؤال',
                  subtitle: 'برگ زرد، لکه، آفت، پژمردگی',
                  leading: const RowIcon(Ph.bandaids, Color(0xFFB5523A)),
                  onTap: () => openDiagnose(context),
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

/// نوار هفته: امروز تا شش روز بعد؛ نقطه‌ی آبی یعنی آن روز نوبت آب دست‌کم یک گیاه است
class _WeekStrip extends StatelessWidget {
  final List<MyPlant> mine;
  const _WeekStrip(this.mine);

  static const _wd = {6: 'ش', 7: 'ی', 1: 'د', 2: 'س', 3: 'چ', 4: 'پ', 5: 'ج'};

  bool _hasWater(int dayStart) {
    final dayEnd = dayStart + dayMs - 1;
    final today = startOfDay(nowMs());
    for (final m in mine) {
      var t = m.nextWaterAt;
      if (t < today) t = today; // عقب‌افتاده‌ها همین امروزند
      final step = m.interval * dayMs;
      if (step <= 0) continue;
      while (t < dayStart) {
        t += step;
      }
      if (t <= dayEnd) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final today = startOfDay(nowMs());
    return Row(children: [
      for (var k = 0; k < 7; k++)
        Expanded(
          child: Builder(builder: (context) {
            final start = today + k * dayMs;
            final d = DateTime.fromMillisecondsSinceEpoch(start + dayMs ~/ 2);
            final j = gregorianToJalali(d.year, d.month, d.day);
            final on = k == 0;
            final water = _hasWater(start);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: ShapeDecoration(
                color: on ? g.tint : Colors.transparent,
                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Column(children: [
                Text(_wd[d.weekday]!, style: T.caption.copyWith(color: on ? const Color(0xFF95D5B2) : g.muted)),
                Text(fa(j[2]), style: T.callout.copyWith(fontWeight: FontWeight.w700, height: 1.4, color: on ? Colors.white : g.ink)),
                const SizedBox(height: 3),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: water ? (on ? const Color(0xFF95D5B2) : G.water) : Colors.transparent,
                  ),
                ),
              ]),
            );
          }),
        ),
    ]);
  }
}

/// کارت خلاصه‌ی امروز: تعداد کارها + نوار پیشرفت تکه‌ای + عکس گیاه‌ها که از پایین کارت بیرون آمده‌اند
class _TodayHero extends StatelessWidget {
  final List<MyPlant> due, done;
  final MyPlant? next;
  final VoidCallback onCheck;
  const _TodayHero({required this.due, required this.done, required this.next, required this.onCheck});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final allDone = due.isEmpty;
    final total = due.length + done.length;
    final bg = allDone ? const Color(0xFF74C69D) : g.tint;
    final fg = allDone ? const Color(0xFF0F2A1F) : Colors.white;
    final sub = allDone ? const Color(0xFF1B4332) : const Color(0xFF95D5B2);
    final title = allDone ? (done.isEmpty ? 'امروز کاری نیست' : 'همه سیراب‌ان!') : due.length == 1 ? 'یه کار برای امروز' : '${fa(due.length)} کار برای امروز';
    final subtitle = allDone
        ? (next == null ? '' : 'بعدی: ${relativeDayFa(next!.nextWaterAt)} · ${next!.nickname}')
        : App.I.prefs.askSoil
            ? 'اول خاکشون رو لمس کن'
            : 'نوبت آب ${due.first.nickname}${due.length > 1 ? ' و بقیه' : ''}';
    final pics = [...due, ...done].where((m) => PlantFigure.isCutout(m.speciesId, m.photoPath)).take(2).toList();
    return Pressable(
      onTap: allDone ? null : onCheck,
      scale: 0.98,
      haptic: false,
      label: '$title. $subtitle',
      child: Container(
        height: 168,
        decoration: ShapeDecoration(color: bg, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(32))),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          for (var k = 0; k < pics.length; k++)
            Positioned(
              left: k == 0 ? 2 : 104,
              bottom: -6,
              width: k == 0 ? 150 : 100,
              height: k == 0 ? 160 : 104,
              child: ExcludeSemantics(child: PlantFigure(pics[k].speciesId, file: pics[k].photoPath, shadow: false)),
            ),
          PositionedDirectional(
            top: 22,
            start: 22,
            end: pics.isEmpty ? 22 : 150,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: T.title1.copyWith(color: fg, fontSize: 28, height: 1.3)),
              if (subtitle.isNotEmpty)
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.footnote.copyWith(color: sub, fontWeight: FontWeight.w600)),
            ]),
          ),
          if (total > 0)
            PositionedDirectional(
              start: 22,
              bottom: 24,
              child: Row(children: [
                for (var k = 0; k < total.clamp(1, 6); k++)
                  Container(
                    width: 34,
                    height: 8,
                    margin: const EdgeInsetsDirectional.only(end: 6),
                    decoration: ShapeDecoration(
                      color: k < done.length ? const Color(0xFF95D5B2) : fg.withOpacity(0.2),
                      shape: const StadiumBorder(),
                    ),
                  ),
              ]),
            ),
        ]),
      ),
    );
  }
}

/// ردیف یک کار امروز: عکس بیرون‌زده، نام و توضیح، دکمه‌ی یک‌لمسی (یا «انجام شد»)
class _TaskRow extends StatelessWidget {
  final MyPlant m;
  final bool done;
  const _TaskRow(this.m, {required this.done});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final askSoil = App.I.prefs.askSoil;
    return Pressable(
      onTap: () => openMyPlant(context, m.id),
      scale: 0.98,
      haptic: false,
      label: m.nickname,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
        child: Row(children: [
          PopOutPlant(m.speciesId, file: m.photoPath, size: 52, tile: done ? g.fill : g.waterBg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text('آب بده به ${m.nickname}',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: T.callout.copyWith(fontWeight: FontWeight.w700, height: 1.4, color: done ? g.muted : g.ink)),
              Text(done ? m.room : (askSoil ? '${m.room} · اول خاک رو لمس کن' : m.room),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: T.caption.copyWith(color: g.muted)),
            ]),
          ),
          const SizedBox(width: 8),
          if (done)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: ShapeDecoration(color: g.mint, shape: const StadiumBorder()),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Ph.check, size: 14, color: g.tint),
                const SizedBox(width: 4),
                Text('انجام شد', style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
              ]),
            )
          else
            RowCapsule(askSoil ? 'چک کن' : 'آب دادم', () => waterTap(context, m)),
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
      decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(32))),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned(left: 18, bottom: 18, width: 150, height: 200, child: PlantFigure(speciesId, radius: BorderRadius.circular(24))),
        Positioned(
          top: 22,
          right: 22,
          left: 180,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('شروع', style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
            const TwoWeight('هنوز خالیه!', 'باغچه‌ت', boldFirst: true, size: 26),
            const SizedBox(height: 4),
            Text('با یه عکس از اولین گلدونت، شناسنامه‌ش رو بساز تا مراقبت رو شروع کنیم.', style: T.footnote.copyWith(color: g.muted)),
          ]),
        ),
        Positioned(
          right: 22,
          bottom: 22,
          child: PulseButton(
            icon: Ph.scan,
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
        decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24))),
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
        decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24))),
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
        decoration: ShapeDecoration(color: g.tint, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(26))),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(7),
            decoration: const BoxDecoration(color: Color(0x33FFFFFF), shape: BoxShape.circle),
            child: Illus(tip.id == 'summer_sun' ? Ill.sun : Ill.snowflake, size: 34),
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
            child: const Icon(Ph.arrowLeft, size: 18, color: Colors.white),
          ),
        ]),
      ),
    );
  }
}

/// کارت «داری می‌ری سفر؟» روی خانه؛ نزدیک نوروز و تابستون متنش فصلی می‌شود
class _TripCard extends StatelessWidget {
  final int count;
  const _TripCard(this.count);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final now = DateTime.now();
    // ۱ تا ۲۰ مارس: روزهای پیش از نوروز
    final nowruz = now.month == 3 && now.day <= 20;
    final summer = now.month >= 6 && now.month <= 8;
    final title = nowruz ? 'نوروز می‌ری سفر؟' : summer ? 'تابستون می‌ری سفر؟' : 'داری می‌ری سفر؟';
    return Pressable(
      label: title,
      scale: 0.98,
      onTap: () => openTrip(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
        decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(26)), shadows: G.softShadow),
        child: Row(children: [
          Container(
            width: 58,
            height: 58,
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(color: Color(0xFFE6F2FA), shape: BoxShape.circle),
            child: Illus(Ill.luggage, size: 46),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: T.callout.copyWith(fontWeight: FontWeight.w800, color: g.ink)),
              const SizedBox(height: 2),
              Text('بگو چند روز نیستی؛ می‌گیم کدوم از ${fa(count)} گیاهت وسط سفر آب می‌خواد و برای همسایه پیام می‌نویسیم.',
                  style: T.footnote.copyWith(color: g.muted, height: 1.7)),
            ]),
          ),
          const SizedBox(width: 8),
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(color: Color(0xFF2F7FB8), shape: BoxShape.circle),
            child: const Icon(Ph.arrowLeft, size: 18, color: Colors.white),
          ),
        ]),
      ),
    );
  }
}
