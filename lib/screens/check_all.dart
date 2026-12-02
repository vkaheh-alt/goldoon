import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app.dart';
import '../data/db.dart';
import '../data/watering.dart';
import '../ui/leaf.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import 'care_sheets.dart';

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
      if (s == Soil.dry) HapticFeedback.mediumImpact();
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
            FillIconButton(Icons.close_rounded, 'بستن', () => Navigator.of(context).pop()),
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
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          color: k < i ? g.tint : (k == i ? const Color(0xFF7CFAB2) : g.line),
                        ),
                      ),
                    ),
                  ],
                ]),
              ),
            ),
            const SizedBox(width: 12),
            Text('${fa(done ? queue.length : i + 1)} از ${fa(queue.length)}', style: T.footnote.copyWith(color: g.muted)),
          ]),
          Expanded(
            child: queue.isEmpty
                ? const Center(child: StateMessage(Icons.check_circle_outline_rounded, 'امروز گیاهی نوبتش نیست', 'همه سیراب‌اند.'))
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
    final g = G.of(context);
    final p = App.I.plants.byId(m.speciesId);
    final copy = soilCopy(p);
    final wc = p?.waterClass ?? 'CUSTOM';
    String again(Soil s) {
      final d = askAgainDays(wc, s);
      return d == 1 ? 'فردا می‌پرسم' : '${fa(d)} روز دیگه می‌پرسم';
    }

    return LayoutBuilder(
      key: ValueKey(m.id),
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 20),
            SizedBox(
              height: (box.maxHeight * 0.36).clamp(180, 300).toDouble(),
              child: Stack(fit: StackFit.expand, children: [
                LeafPhoto(m.speciesId, big: 120, small: 32, file: m.photoPath),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.4, 1],
                        colors: [Color(0x000B110E), Color(0xEB0B110E)],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 20,
                  left: 20,
                  bottom: 16,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m.nickname, style: T.title1),
                    Text('${p?.nameFa ?? ''} · ${m.room} · آخرین آب ${relativeDayFa(m.lastWateredAt)}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: T.footnote.copyWith(color: const Color(0xFFC7D2CB))),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Text(copy.q, style: T.title2),
            Text(soilHint(p), style: T.callout.copyWith(color: g.muted)),
            const SizedBox(height: 18),
            PrimaryButton(copy.dry, () => _answer(Soil.dry), icon: Icons.water_drop_rounded),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: SoilChoice(copy.damp, again(Soil.damp), () => _answer(Soil.damp))),
              const SizedBox(width: 10),
              Expanded(child: SoilChoice(copy.wet, again(Soil.wet), () => _answer(Soil.wet))),
            ]),
            TextButton(onPressed: () => _answer(null), child: Text('رد کن، بعداً', style: T.callout.copyWith(color: g.muted))),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 12),
          ]),
        ),
      ),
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
              color: g.tint.withOpacity(0.14),
              boxShadow: [BoxShadow(color: g.tint.withOpacity(0.3), blurRadius: 40)],
            ),
            child: Icon(Icons.check_rounded, size: 48, color: g.tint),
          ),
        ),
        const SizedBox(height: 18),
        const Text('امروز تموم شد', style: T.title1, textAlign: TextAlign.center),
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
