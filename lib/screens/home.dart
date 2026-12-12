import 'package:flutter/material.dart';

import '../account.dart';
import '../data/app.dart';
import '../data/db.dart';
import '../data/season_tips.dart';
import '../routes.dart';
import '../ui/kit.dart';
import '../ui/ph.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import 'care_more.dart';
import 'care_sheets.dart';
import 'check_all.dart';
import 'shell.dart';

/// صفحه‌ی «امروز» — طراحی فیگما (صفحه‌ی ۰۳): سلام، نوار هفته، کارت خلاصه، کارهای امروز، نکته‌ی فصل
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// سهم باقی‌مانده تا آب بعدی (۱ = تازه آب خورده، ۰ = موعدش رسیده)
  static double waterLeft(MyPlant m) {
    final span = (m.interval * dayMs).toDouble();
    if (span <= 0) return 0;
    return ((m.nextWaterAt - DateTime.now().millisecondsSinceEpoch) / span).clamp(0, 1).toDouble();
  }

  /// روزهای مانده تا آب بعدی (۰ یعنی امروز یا گذشته)
  static int daysLeft(MyPlant m) {
    if (m.isDueToday) return 0;
    return ((startOfDay(m.nextWaterAt) - startOfDay(nowMs())) / dayMs).round().clamp(0, 999);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final app = App.I;
        final mine = app.myPlants;
        final due = mine.where((m) => m.isDueToday).toList()..sort((a, b) => a.nextWaterAt.compareTo(b.nextWaterAt));
        final todayStart = startOfDay(nowMs());
        final done = mine.where((m) => !m.isDueToday && m.lastWateredAt >= todayStart).toList();
        final next = mine.where((m) => !m.isDueToday).toList()..sort((a, b) => a.nextWaterAt.compareTo(b.nextWaterAt));
        final noLight = mine.where((m) => m.lastLux == null).take(2).toList();
        final pending = app.prefs.pendingPhotos.length;
        final tip = app.prefs.seasonTips
            ? activeTip(now: DateTime.now(), mine: mine, species: app.plants.byId, isDone: app.prefs.tipDone)
            : null;
        final hour = DateTime.now().hour;
        final greet = hour < 5 ? 'شب' : hour < 12 ? 'صبح' : hour < 17 ? 'ظهر' : hour < 20 ? 'عصر' : 'شب';
        final name = Account.I.displayName;

        void startCheck() {
          if (app.prefs.askSoil && due.length >= 2) {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CheckAllScreen()));
          } else if (due.isNotEmpty) {
            waterTap(context, due.first);
          }
        }

        final children = <Widget>[
          // سلام
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(todayFa(), style: KT.sm.copyWith(color: K.mutedFg)),
                Text(name.isEmpty ? '$greet بخیر' : '$greet بخیر، $name',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.h1),
              ]),
            ),
            Stack(clipBehavior: Clip.none, children: [
              KIconButton(Ph.bellFill, 'یادآوری‌ها و تنظیمات', () => openSettings(context), variant: KVariant.outline),
              if (due.isNotEmpty)
                const PositionedDirectional(
                  top: 6,
                  end: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: K.clayAccent, shape: BoxShape.circle, border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 2))),
                    child: SizedBox(width: 11, height: 11),
                  ),
                ),
            ]),
          ]),
          if (app.extras.onTrip) ...[
            const SizedBox(height: 16),
            KCard(
              color: K.waterSubtle,
              border: null,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              onTap: () => endTrip(context),
              label: 'حالت سفر روشنه',
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: ShapeDecoration(color: K.water, shape: kShape(13)),
                  child: const Icon(Ph.suitcaseRolling, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('حالت سفر روشنه', style: KT.pb),
                    Text('تا ${shortDateFa(app.extras.tripBack)} · برگشتی؟ بزن', style: KT.x.copyWith(color: K.water)),
                  ]),
                ),
                const Icon(Ph.caretLeft, color: K.water, size: 20),
              ]),
            ),
          ],
          for (final id in app.extras.propReminders)
            if (DateTime.now().month >= 6 && DateTime.now().month <= 9 && app.plants.byId(id) != null) ...[
              const SizedBox(height: 12),
              KNote('تابستونه؛ وقت قلمه‌ی ${app.plants.byId(id)!.nameFa}', icon: Ph.scissors, tone: Tone.leaf, action: 'راهنما', onAction: () {
                app.extras.propReminders = [for (final x in app.extras.propReminders) if (x != id) x];
                openPropagate(context, id);
              }),
            ],
          if (pending > 0) ...[
            const SizedBox(height: 12),
            KNote('${fa(pending)} عکس در صف شناسایی؛ وقتی اینترنت وصل شد دوباره امتحان می‌کنم', icon: Ph.hourglassHigh),
          ],
          if (mine.isEmpty) ...[
            const SizedBox(height: 18),
            const _EmptyToday(),
          ] else ...[
            const SizedBox(height: 18),
            _WeekStrip(mine),
            const SizedBox(height: 18),
            _TodayHero(due: due, done: done, next: next.isEmpty ? null : next.first, onCheck: startCheck),
            if (due.isNotEmpty || done.isNotEmpty) ...[
              const SizedBox(height: 22),
              KSection('کارهای امروز', meta: '${fa(done.length)} از ${fa(due.length + done.length)}'),
              const SizedBox(height: 8),
              for (final m in due) Padding(padding: const EdgeInsets.only(bottom: 10), child: TaskRow(m)),
              for (final m in done) Padding(padding: const EdgeInsets.only(bottom: 10), child: TaskRow(m, done: true)),
            ],
            if (tip != null) ...[
              const SizedBox(height: 12),
              _TipCard(tip.$1, tip.$2),
            ],
            if (next.isNotEmpty || noLight.isNotEmpty) ...[
              const SizedBox(height: 22),
              KSection('بعدی‌ها', meta: 'همه‌ی باغچه', onMeta: () => tabIndex.value = 1),
              const SizedBox(height: 8),
              KGroup(rows: [
                for (final m in next.where((m) => !noLight.contains(m)).take(3))
                  KRow(
                    title: m.nickname,
                    subtitle: m.room,
                    leading: PopOutPlant(m.speciesId, file: m.photoPath, size: 44, tile: K.muted),
                    value: relativeDayFa(m.nextWaterAt),
                    onTap: () => openMyPlant(context, m.id),
                  ),
                for (final m in noLight)
                  KRow(
                    title: m.nickname,
                    subtitle: 'نور جای گلدون ثبت نشده',
                    leading: PopOutPlant(m.speciesId, file: m.photoPath, size: 44, tile: K.sunSubtle),
                    trailing: KButton('بسنج', () => openLux(context, plantId: m.id), variant: KVariant.secondary, size: KSize.sm, expand: false),
                    onTap: () => openMyPlant(context, m.id),
                  ),
              ]),
            ],
          ],
          const SizedBox(height: 22),
          const KSection('ابزارها'),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _Shortcut(Ph.bandaids, Tone.clay, 'گیاهم چشه؟', 'تشخیص بیماری', () => openDiagnose(context))),
            const SizedBox(width: 10),
            Expanded(child: _Shortcut(Ph.giftFill, Tone.sun, 'چی بخرم؟', 'مشاور گیاه', () => openAdvisor(context))),
            const SizedBox(width: 10),
            Expanded(child: _Shortcut(Ph.suitcaseRolling, Tone.water, 'می‌رم سفر', 'برنامه‌ی سفر', () => openTrip(context))),
          ]),
        ];

        return ListView(
          padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 20, tabBarSpace(context)),
          children: children,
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
      if (t < today) t = today;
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
              decoration: ShapeDecoration(color: on ? K.primary : Colors.transparent, shape: kShape(16)),
              child: Column(children: [
                Text(_wd[d.weekday]!, style: KT.x.copyWith(color: on ? K.leafBright : K.mutedFg)),
                Text(fa(j[2]), style: KT.sb.copyWith(fontSize: 15, color: on ? K.onPrimary : K.fg)),
                const SizedBox(height: 3),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: water ? (on ? K.leafBright : K.water) : Colors.transparent),
                ),
              ]),
            );
          }),
        ),
    ]);
  }
}

/// کارت خلاصه‌ی امروز (سبز جنگلی؛ وقتی همه انجام شد سبز روشن)
class _TodayHero extends StatelessWidget {
  final List<MyPlant> due, done;
  final MyPlant? next;
  final VoidCallback onCheck;
  const _TodayHero({required this.due, required this.done, required this.next, required this.onCheck});

  @override
  Widget build(BuildContext context) {
    final allDone = due.isEmpty;
    final total = due.length + done.length;
    final bg = allDone ? K.leafBright : K.primary;
    final fg = allDone ? K.night : K.onPrimary;
    final sub = allDone ? K.primary : K.leafBright;
    final title = allDone
        ? (done.isEmpty ? 'امروز کاری نیست' : 'همه سیراب‌ان!')
        : due.length == 1
            ? 'یه کار برای امروز'
            : '${fa(due.length)} کار برای امروز';
    final subtitle = allDone
        ? (next == null ? 'از گیاه‌هات لذت ببر' : 'بعدی: ${relativeDayFa(next!.nextWaterAt)} · ${next!.nickname}')
        : App.I.prefs.askSoil
            ? 'قبل از آب، خاکشون رو لمس کن'
            : 'نوبت آب ${due.first.nickname}${due.length > 1 ? ' و بقیه' : ''}';
    final pics = [...due, ...done, if (next != null) next!].where((m) => PlantFigure.isCutout(m.speciesId, m.photoPath)).map((m) => m.speciesId).toSet().take(2).toList();
    return KTap(
      onTap: allDone ? null : onCheck,
      label: '$title. $subtitle',
      scale: 0.98,
      child: Container(
        height: 160,
        decoration: ShapeDecoration(color: bg, shape: kShape(28)),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          for (var k = pics.length - 1; k >= 0; k--)
            Positioned(
              left: k == 0 ? -4 : 96,
              bottom: -8,
              width: k == 0 ? 140 : 96,
              height: k == 0 ? 150 : 100,
              child: ExcludeSemantics(child: PlantFigure(pics[k], shadow: false)),
            ),
          PositionedDirectional(
            top: 22,
            start: 22,
            end: pics.isEmpty ? 22 : 140,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: KT.title.copyWith(color: fg, fontWeight: FontWeight.w900)),
              Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: KT.sm.copyWith(color: sub)),
            ]),
          ),
          if (total > 0)
            PositionedDirectional(
              start: 22,
              bottom: 24,
              child: Row(children: [
                for (var k = 0; k < total.clamp(1, 6); k++)
                  Container(
                    width: 36,
                    height: 8,
                    margin: const EdgeInsetsDirectional.only(end: 6),
                    decoration: ShapeDecoration(color: k < done.length ? (allDone ? K.primary : K.leafBright) : fg.withOpacity(0.2), shape: const StadiumBorder()),
                  ),
              ]),
            ),
        ]),
      ),
    );
  }
}

/// ردیف کار امروز (کامپوننت Row/Task فیگما)
class TaskRow extends StatelessWidget {
  final MyPlant m;
  final bool done;
  const TaskRow(this.m, {super.key, this.done = false});

  @override
  Widget build(BuildContext context) {
    final askSoil = App.I.prefs.askSoil;
    final p = App.I.plants.byId(m.speciesId);
    final detail = done
        ? 'آب خورد · ${m.room}'
        : askSoil
            ? '${m.room} · اول خاک رو لمس کن'
            : p == null
                ? m.room
                : '${m.room} · هر ${fa(m.interval)} روز';
    return KCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      onTap: () => openMyPlant(context, m.id),
      label: m.nickname,
      child: Row(children: [
        PopOutPlant(m.speciesId, file: m.photoPath, size: 48, tile: done ? K.muted : K.waterSubtle),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('آب بده به ${m.nickname}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.sb.copyWith(color: done ? K.mutedFg : K.fg)),
            Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.x.copyWith(color: K.mutedFg)),
          ]),
        ),
        const SizedBox(width: 8),
        if (done)
          const KTag('انجام شد', tone: Tone.leaf, icon: Ph.check)
        else
          KButton(askSoil ? 'چک کن' : 'آب دادم', () => waterTap(context, m), size: KSize.md, expand: false, icon: Ph.dropFill),
      ]),
    );
  }
}

/// وقتی باغچه خالی است
class _EmptyToday extends StatelessWidget {
  const _EmptyToday();

  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          height: 280,
          decoration: ShapeDecoration(color: K.paper, shape: kShape(32)),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            Positioned(left: 0, right: 0, bottom: 0, height: 70, child: Container(color: K.muted)),
            const Positioned(left: 0, right: 0, bottom: 40, height: 210, child: PlantFigure('epipremnum-aureum', shadow: false)),
          ]),
        ),
        const SizedBox(height: 20),
        const KTitle('باغچه‌ت هنوز خالیه', subtitle: 'یه گیاه اضافه کن تا هر روز بدونی دقیقاً چی لازم داره.', align: TextAlign.center),
        const SizedBox(height: 20),
        KButton('اضافه کردن اولین گیاه', () => openScan(context), icon: Ph.plus),
        const SizedBox(height: 8),
        KButton('نمی‌دونم چی بخرم · مشاور گیاه', () => openAdvisor(context), variant: KVariant.ghost, size: KSize.lg),
      ]);
}

/// کارت نکته‌ی فصل (کرم آفتابی)
class _TipCard extends StatelessWidget {
  final SeasonTip tip;
  final List<MyPlant> plants;
  const _TipCard(this.tip, this.plants);

  @override
  Widget build(BuildContext context) => KCard(
        color: K.sunSubtle,
        border: null,
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        onTap: () => showTipSheet(context, tip, plants),
        label: tip.title,
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${tip.badge} · ${fa(plants.length)} گیاهت', style: KT.xb.copyWith(color: K.sun)),
              Text(tip.title, style: KT.sm.copyWith(height: 1.6)),
            ]),
          ),
          const SizedBox(width: 12),
          const KGlyph(Ph.sunDim, tone: Tone.sun, size: 40, bg: Colors.white),
        ]),
      );
}

class _Shortcut extends StatelessWidget {
  final IconData icon;
  final Tone tone;
  final String title, sub;
  final VoidCallback onTap;
  const _Shortcut(this.icon, this.tone, this.title, this.sub, this.onTap);

  @override
  Widget build(BuildContext context) => KCard(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        onTap: onTap,
        label: title,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          KGlyph(icon, tone: tone, size: 36),
          const SizedBox(height: 10),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.sb),
          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.x.copyWith(color: K.mutedFg)),
        ]),
      );
}

/// ورودی «گیاه مناسب من» (در دانشنامه هم استفاده می‌شود)
class FinderEntryCard extends StatelessWidget {
  const FinderEntryCard({super.key});

  @override
  Widget build(BuildContext context) => KCard(
        onTap: () => openAdvisor(context),
        label: 'مشاور گیاه',
        child: Row(children: [
          const KGlyph(Ph.giftFill, tone: Tone.sun, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('چه گیاهی بخرم؟', style: KT.pb),
              Text('چند سؤال، بعد گیاه‌هایی که تو خونه‌ت زنده می‌مونن', style: KT.x.copyWith(color: K.mutedFg)),
            ]),
          ),
          const Icon(Ph.caretLeft, size: 18, color: K.mutedFg),
        ]),
      );
}
