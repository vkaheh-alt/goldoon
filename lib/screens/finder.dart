import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/plant.dart';
import '../routes.dart';
import '../ui/glass.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import 'library.dart';

/*
 * «گیاه مناسب من» — پیشنهاد خرید گیاه با چهار سؤال.
 * قواعد فقط از داده‌های دانشنامه استفاده می‌کنند:
 *  - نور: دسته‌ی نور منبع (کم/متوسط/زیاد) و تحمل آفتاب مستقیم
 *  - حیوانات: فقط گیاه‌هایی که ASPCA «غیرسمی» دانسته (بررسی‌نشده‌ها کنار می‌روند)
 *  - محل کار و آب‌دهی: قاعده‌ی آب‌دهی منبع
 */

enum Place { home, work }

enum Light { low, medium, high }

enum Water { often, weekly, rare }

class FinderQuery {
  final Place place;
  final Light light;
  final bool pets;
  final Water water;
  const FinderQuery({this.place = Place.home, this.light = Light.medium, this.pets = true, this.water = Water.weekly});

  bool matches(Plant p) {
    final lightOk = switch (light) {
      // جای کم‌نور: فقط گیاه‌هایی که منبع «نور کم» را برایشان کافی دانسته
      Light.low => p.lightLevel == 'LOW',
      // نزدیک پنجره بدون آفتاب: کم‌نورها هم آن‌جا خوب‌اند
      Light.medium => p.lightLevel == 'LOW' || p.lightLevel == 'MEDIUM',
      // آفتاب‌گیر: پرنورها یا گیاه‌هایی که آفتاب مستقیم را تحمل می‌کنند
      Light.high => p.lightLevel == 'HIGH' || p.lightLevel == 'DIRECT' || p.directSun != 'NONE',
    };
    if (!lightOk) return false;
    if (pets && p.petToxicity != 'NON_TOXIC') return false;
    // محل کار: آخر هفته کسی نیست؛ گیاه‌هایی که خاکشان باید همیشه مرطوب بماند حذف
    if (place == Place.work && p.waterClass == 'MOIST') return false;
    return switch (water) {
      Water.often => true,
      Water.weekly => p.waterClass != 'MOIST',
      Water.rare => p.waterClass == 'MOSTLY_DRY' || (p.waterClass == 'CUSTOM' && p.waterDaysSummer >= 14),
    };
  }

  String summaryFa() => [
        place == Place.home ? 'خانه' : 'محل کار',
        switch (light) { Light.low => 'نور کم', Light.medium => 'نور متوسط', Light.high => 'نور زیاد' },
        if (pets) 'ایمن برای حیوانات',
        switch (water) { Water.often => 'آب‌دهی چند روز یک‌بار', Water.weekly => 'آب‌دهی هفتگی', Water.rare => 'آب‌دهی دو هفته یک‌بار' },
      ].join(' · ');
}

class FinderScreen extends StatefulWidget {
  const FinderScreen({super.key});
  @override
  State<FinderScreen> createState() => _FinderScreenState();
}

class _FinderScreenState extends State<FinderScreen> {
  FinderQuery q = FinderQuery(pets: App.I.prefs.hasPets);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final all = App.I.plants.all;
    final count = all.where(q.matches).length;
    final top = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: g.ground,
      body: Stack(children: [
        ListView(
          padding: EdgeInsets.fromLTRB(16, top + 72, 16, 140),
          children: [
            const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Text('گیاه مناسب من', style: T.largeTitle)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text('چهار سؤال کوتاه؛ از بین ${fa(all.length)} گیاه دانشنامه، اون‌هایی رو نشون می‌دیم که با شرایطت جورن.',
                  style: T.callout.copyWith(color: g.muted)),
            ),
            const SizedBox(height: 16),
            _Question<Place>(
              title: 'کجا نگهش می‌داری؟',
              hint: 'برای محل کار گیاه‌هایی که تعطیلی آخر هفته رو تحمل می‌کنن.',
              options: const {Place.home: 'خانه', Place.work: 'محل کار'},
              selected: q.place,
              onPick: (v) => setState(() => q = FinderQuery(place: v, light: q.light, pets: q.pets, water: q.water)),
            ),
            _Question<Light>(
              title: 'نور اون‌جا چطوره؟',
              hint: 'کم: دور از پنجره · متوسط: نزدیک پنجره · زیاد: آفتاب‌گیر',
              options: const {Light.low: 'کم', Light.medium: 'متوسط', Light.high: 'زیاد'},
              selected: q.light,
              onPick: (v) => setState(() => q = FinderQuery(place: q.place, light: v, pets: q.pets, water: q.water)),
            ),
            _Question<bool>(
              title: 'گربه یا سگ داری؟',
              hint: 'فقط گیاه‌هایی که ASPCA غیرسمی می‌دونه.',
              options: const {true: 'بله', false: 'نه'},
              selected: q.pets,
              onPick: (v) => setState(() => q = FinderQuery(place: q.place, light: q.light, pets: v, water: q.water)),
            ),
            _Question<Water>(
              title: 'چند وقت یک‌بار می‌رسی آب بدی؟',
              hint: 'بر اساس قاعده‌ی آب‌دهی هر گیاه در منابع.',
              options: const {Water.often: 'چند روز', Water.weekly: 'هفته‌ای', Water.rare: 'دو هفته'},
              selected: q.water,
              onPick: (v) => setState(() => q = FinderQuery(place: q.place, light: q.light, pets: q.pets, water: v)),
            ),
            TextButton.icon(
              onPressed: () => openLux(context),
              icon: Icon(Icons.wb_sunny_outlined, color: g.tint),
              label: Text('نور اون‌جا رو نمی‌دونی؟ با لوکس‌متر بسنج', style: T.callout.copyWith(color: g.tint, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        Positioned(
          top: top + 12,
          left: 16,
          right: 16,
          child: Row(children: [
            GlassIconButton(icon: Icons.close_rounded, label: 'بستن', onTap: () => Navigator.of(context).pop()),
            const Spacer(),
            Glass(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => setState(() => q = const FinderQuery()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                    child: Text('از نو', style: T.callout.copyWith(fontWeight: FontWeight.w600, color: g.ink, height: 1.2)),
                  ),
                ),
              ),
            ),
          ]),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassBottomBar(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  count == 0 ? 'گیاهی با همه‌ی این شرایط نداریم؛ یکی رو عوض کن' : '${fa(count)} گیاه با شرایطت جوره',
                  style: T.footnote.copyWith(color: g.muted),
                ),
              ),
            ),
            TintedCapsule(
              text: count > 0 ? 'نمایش ${fa(count)} گیاه' : 'نمایش',
              onTap: count > 0
                  ? () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FinderResultsScreen(query: q)))
                  : null,
            ),
          ]),
        ),
      ]),
    );
  }
}

/// یک سؤال: بخش سفید + کنترل بخش‌بخش (segmented) به سبک iOS
class _Question<V> extends StatelessWidget {
  final String title, hint;
  final Map<V, String> options;
  final V selected;
  final ValueChanged<V> onPick;
  const _Question({super.key, required this.title, required this.hint, required this.options, required this.selected, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: g.card, borderRadius: sectionRadius),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: T.headline),
        Text(hint, style: T.footnote.copyWith(color: g.muted)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(color: g.fill, borderRadius: BorderRadius.circular(999)),
          child: Row(children: [
            for (final e in options.entries)
              Expanded(
                child: Semantics(
                  selected: e.key == selected,
                  button: true,
                  child: GestureDetector(
                    onTap: () => onPick(e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: e.key == selected ? g.card : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: e.key == selected ? const [BoxShadow(color: Color(0x1F000000), blurRadius: 6, offset: Offset(0, 2))] : null,
                      ),
                      child: Text(e.value,
                          style: T.callout.copyWith(fontWeight: e.key == selected ? FontWeight.w700 : FontWeight.w500, height: 1.2)),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

class FinderResultsScreen extends StatelessWidget {
  final FinderQuery query;
  const FinderResultsScreen({super.key, required this.query});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final top = MediaQuery.of(context).padding.top;
    // اول ساده‌ترها، بعد به ترتیب الفبا
    final results = App.I.plants.all.where(query.matches).toList()
      ..sort((a, b) {
        final d = (a.difficulty ?? 2).compareTo(b.difficulty ?? 2);
        return d != 0 ? d : a.nameFa.compareTo(b.nameFa);
      });

    return Scaffold(
      backgroundColor: g.ground,
      body: Stack(children: [
        CustomScrollView(slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, top + 72, 20, 14),
            sliver: SliverList.list(children: [
              Text('${fa(results.length)} گیاه برای تو', style: T.largeTitle),
              Text(query.summaryFa(), style: T.callout.copyWith(color: g.muted)),
            ]),
          ),
          if (results.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: 40),
                child: StateMessage(Icons.tune_rounded, 'گیاهی پیدا نشد', 'یکی از شرایط رو تغییر بده؛ مثلاً نور رو یک درجه بیشتر بگیر.'),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.74),
              delegate: SliverChildBuilderDelegate((c, i) => PlantCard(results[i]), childCount: results.length),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 130),
            sliver: SliverToBoxAdapter(
              child: Text(
                'سمیت از ASPCA؛ نور و آب‌دهی از منابع ترویجی دانشگاهی و باغ گل رضوان. قبل از خرید برچسب گلدان را هم ببین؛ نام‌های محلی گاهی به چند گونه گفته می‌شود.',
                style: T.caption.copyWith(color: g.muted),
              ),
            ),
          ),
        ]),
        Positioned(
          top: top + 12,
          right: 16,
          child: GlassIconButton(icon: Icons.arrow_back_rounded, label: 'بازگشت', onTap: () => Navigator.of(context).pop()),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassBottomBar(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('روی هر گیاه بزن تا راهنمای کاملش رو ببینی', style: T.footnote.copyWith(color: g.muted)),
              ),
            ),
            TintedCapsule(text: 'تغییر شرایط', icon: Icons.tune_rounded, onTap: () => Navigator.of(context).pop()),
          ]),
        ),
      ]),
    );
  }
}
