import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/db.dart';
import '../data/watering.dart';
import '../ui/kit.dart';
import '../ui/theme.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import 'care_sheets.dart';
import '../ui/ph.dart';

/// چک کردن خاک چند گیاه پشت سر هم (از کارت امروز یا دکمه‌ی «چک می‌کنم» اعلان)
class CheckAllScreen extends StatefulWidget {
  const CheckAllScreen({super.key});
  @override
  State<CheckAllScreen> createState() => _CheckAllScreenState();
}

class _CheckAllScreenState extends State<CheckAllScreen> {
  late final List<MyPlant> queue;
  final results = <int, String>{};
  var i = 0;

  @override
  void initState() {
    super.initState();
    queue = App.I.myPlants.where((m) => m.isDueToday).toList()..sort((a, b) => a.nextWaterAt.compareTo(b.nextWaterAt));
  }

  Future<void> _answer(Soil? s) async {
    final m = App.I.myPlant(queue[i].id) ?? queue[i];
    if (s == null) {
      results[m.id] = 'رد شد · امروز می‌مونه';
    } else {
      final (_, r) = await App.I.soilCheck(m, s);
      results[m.id] = r.watered
          ? 'آب خورد · هر ${fa(r.after)} روز'
          : '${r.askAgainInDays == 1 ? 'فردا' : '${fa(r.askAgainInDays)} روز دیگه'} می‌پرسم';
    }
    if (mounted) setState(() => i++);
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final top = MediaQuery.of(context).padding.top;
    final done = i >= queue.length;
    return Scaffold(
      backgroundColor: g.ground,
      body: Padding(
        padding: EdgeInsets.fromLTRB(16, top + 12, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            KIconButton(Ph.x, 'بستن', () => Navigator.of(context).pop(), variant: KVariant.outline),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                label: done ? 'تمام شد' : 'گیاه ${fa(i + 1)} از ${fa(queue.length)}',
                child: Row(children: [
                  for (var k = 0; k < queue.length; k++) ...[
                    if (k > 0) const SizedBox(width: 6),
                    Expanded(
                      child: AnimatedContainer(
                        duration: Motion.d(context, Motion.medium),
                        height: 6,
                        decoration: ShapeDecoration(shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(3)), color: k < i ? K.primary : (k == i ? K.leafBright : K.border)),
                      ),
                    ),
                  ],
                ]),
              ),
            ),
            const SizedBox(width: 12),
            Text('${fa(done ? queue.length : i + 1)} از ${fa(queue.length)}', style: T.footnote.copyWith(color: g.muted)),
            const SizedBox(width: 8),
            const KHomeButton(),
          ]),
          Expanded(
            child: queue.isEmpty
                ? const Center(child: StateMessage(Ph.checkCircle, 'امروز گیاهی نوبتش نیست', 'همه سیراب‌اند.'))
                : AnimatedSwitcher(
                    duration: Motion.d(context, Motion.medium),
                    child: done ? _summary(context) : _card(context, App.I.myPlant(queue[i].id) ?? queue[i]),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _card(BuildContext context, MyPlant m) {
    final p = App.I.plants.byId(m.speciesId);
    return SingleChildScrollView(
      key: ValueKey(m.id),
      padding: EdgeInsets.only(top: 16, bottom: MediaQuery.of(context).padding.bottom + 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          height: 200,
          decoration: ShapeDecoration(color: K.paper, shape: kShape(28)),
          clipBehavior: Clip.antiAlias,
          child: Row(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 20, 20, 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text(m.room, style: KT.xb.copyWith(color: K.leaf)),
                  Text(m.nickname, maxLines: 2, overflow: TextOverflow.ellipsis, style: KT.h1.copyWith(height: 1.3)),
                  Text('${p?.nameFa ?? ''} · آخرین آب ${relativeDayFa(m.lastWateredAt)}',
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: KT.sm.copyWith(color: K.mutedFg)),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(width: 140, child: PlantFigure(m.speciesId, file: m.photoPath, radius: BorderRadius.circular(24))),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        SoilPanel(
          key: ValueKey('soil-${m.id}'),
          m: m,
          showFigure: false,
          onConfirm: _answer,
          onLater: () => _answer(null),
          laterText: 'رد کن، بعداً',
        ),
      ]),
    );
  }

  Widget _summary(BuildContext context) {
    final g = G.of(context);
    return SingleChildScrollView(
      key: const ValueKey('summary'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 48),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: K.leafSubtle,
            ),
            child: const Icon(Ph.check, size: 48, color: K.primaryStrong),
          ),
        ),
        const SizedBox(height: 18),
        Text('امروز تموم شد', style: KT.title, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        GroupedSection(dividerInset: 16, rows: [
          for (final m in queue)
            ListRow(title: m.nickname, value: results[m.id] ?? '', valueColor: g.waterFg, chevron: false),
        ]),
        const SizedBox(height: 10),
        Text('ثبت اشتباهی بود؟ از صفحه‌ی همون گیاه، روی ردیف تاریخچه بزن و درستش کن.',
            style: T.footnote.copyWith(color: g.muted), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        PrimaryButton('برگرد به امروز', () => Navigator.of(context).pop()),
        SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
      ]),
    );
  }
}
