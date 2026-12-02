import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../account.dart';
import '../data/app.dart';
import '../data/db.dart';
import '../routes.dart';
import '../ui/leaf.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../util/lux_math.dart';
import 'shell.dart';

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
                  child: StateMessage(Icons.spa_outlined, 'هنوز گیاهی اضافه نکردی',
                      'از گیاهت عکس بگیر تا بشناسیمش، برنامه‌ی آب‌دهی بسازیم و جای مناسبش رو پیدا کنیم.'),
                ),
              ),
              PrimaryButton('اسکن اولین گیاه', () => openScan(context), icon: Icons.center_focus_weak_rounded),
              TextButton(
                onPressed: () => tabIndex.value = 2,
                child: Text('یا از دانشنامه انتخاب کن', style: T.callout.copyWith(color: g.tint, fontWeight: FontWeight.w600)),
              ),
            ]),
          );
        }

        final cards = <Widget>[];
        for (var i = 0; i < shown.length; i += 2) {
          cards.add(StaggerIn(
            index: i ~/ 2,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _LeafCard(shown[i], flip: false)),
                const SizedBox(width: 12),
                Expanded(child: i + 1 < shown.length ? _LeafCard(shown[i + 1], flip: true) : const SizedBox()),
              ]),
            ),
          ));
        }

        return ListView(
          padding: EdgeInsets.fromLTRB(20, top, 20, tabBarSpace(context)),
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${fa(list.length)} گیاه · ${fa(rooms.length)} اتاق',
                      style: T.footnote.copyWith(color: g.muted, fontWeight: FontWeight.w600)),
                  const Text('گیاه‌های من', style: T.largeTitle),
                ]),
              ),
              Pressable(
                label: 'افزودن گیاه',
                scale: 0.88,
                onTap: () => openScan(context),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: g.tint, shape: BoxShape.circle),
                  child: Icon(Icons.add_rounded, color: g.onTint, size: 26),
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
              BannerBox('با ورود، از گیاه‌ها و تاریخچه‌شون پشتیبان بگیر تا با عوض کردن گوشی گم نشن.', Icons.cloud_upload_outlined,
                  BannerKind.neutral, action: 'ورود', onAction: () => openLogin(context)),
            ],
            const SizedBox(height: 16),
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Text('موردی نیست', textAlign: TextAlign.center, style: T.callout.copyWith(color: g.muted)),
              ),
            ...cards,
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
            color: on ? g.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: on ? g.ink : g.line),
          ),
          child: Text(text,
              style: T.footnote.copyWith(color: on ? g.ground : g.ink, fontWeight: on ? FontWeight.w800 : FontWeight.w600, height: 1.2)),
        ),
      ),
    );
  }
}

/// کارت برگ‌شکل یک گیاه در شبکه‌ی «گیاه‌های من»
class _LeafCard extends StatelessWidget {
  final MyPlant m;
  final bool flip;
  const _LeafCard(this.m, {required this.flip});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final species = App.I.plants.byId(m.speciesId);
    final (lightText, lightStatus) = lightLabel(m);
    final lowLight = lightStatus == LuxStatus.low || lightStatus == LuxStatus.dark;
    return Pressable(
      onTap: () => openMyPlant(context, m.id),
      scale: 0.96,
      haptic: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          height: 180,
          child: Stack(fit: StackFit.expand, children: [
            LeafPhoto(m.speciesId, big: 64, small: 18, flip: flip),
            Positioned(
              // نشان در گوشه‌ی کم‌انحنای برگ می‌نشیند تا بریده نشود
              bottom: 12,
              left: flip ? null : 12,
              right: flip ? 12 : null,
              child: m.isDueToday
                  ? Pressable(
                      label: 'آب دادم',
                      scale: 0.9,
                      onTap: () async {
                        HapticFeedback.mediumImpact();
                        final prev = await App.I.water(m);
                        if (!context.mounted) return;
                        showToast(context, 'آب دادی! نوبت بعد: ${fa(m.waterEveryDays)} روز دیگه',
                            action: 'برگرداندن', onAction: () => App.I.restore(prev), bottom: 84);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: g.tint, borderRadius: BorderRadius.circular(999)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.water_drop_rounded, size: 14, color: g.onTint),
                          const SizedBox(width: 4),
                          Text('آب دادم', style: T.caption.copyWith(color: g.onTint, fontWeight: FontWeight.w800)),
                        ]),
                      ),
                    )
                  : lowLight
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: const Color(0xB30B110E), borderRadius: BorderRadius.circular(999)),
                          child: Text('کم‌نور', style: T.caption.copyWith(color: g.warnFg, fontWeight: FontWeight.w800)),
                        )
                      : const SizedBox(),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m.nickname, style: T.headline.copyWith(height: 1.3), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              m.isDueToday ? '${m.room} · امروز آب' : '${m.room} · ${relativeDayFa(m.nextWaterAt)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.caption.copyWith(color: g.muted),
            ),
            if (species != null && lightStatus == null)
              Text('نور: $lightText', style: T.caption.copyWith(color: g.muted)),
          ]),
        ),
      ]),
    );
  }
}
