import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/db.dart';
import '../data/extras.dart';
import '../data/plant.dart';
import '../routes.dart';
import '../ui/leaf.dart';
import '../ui/theme.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import 'my_plant.dart';
import '../ui/ph.dart';
import '../ui/illus.dart';

/// انتخاب جا: جاهایی که نورشان سنجیده شده، یا تخمین (که در نتیجه «تخمینی» گفته می‌شود)
class PlacePicker extends StatelessWidget {
  final Place? value;
  final ValueChanged<Place> onChanged;
  final bool sunny;
  const PlacePicker({super.key, required this.value, required this.onChanged, this.sunny = true});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final measured = measuredPlaces(App.I.myPlants);
    Widget tile(Place p, String sub) {
      final on = value?.name == p.name && value?.lux == p.lux;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Semantics(
          selected: on,
          child: Pressable(
            onTap: () => onChanged(p),
            scale: 0.97,
            label: p.name,
            child: AnimatedContainer(
              duration: Motion.d(context, Motion.medium),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: ShapeDecoration(color: on ? const Color(0xFFEAF6EF) : g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: on ? G.leaf : Colors.transparent, width: 2))),
              child: Row(children: [
                Icon(p.estimated && p.measuredAt == null ? Ph.sunHorizon : Ph.sunFill,
                    color: on ? g.tint : g.warnFg, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name, style: T.callout.copyWith(fontWeight: FontWeight.w700)),
                    Text(sub, style: T.caption.copyWith(color: g.muted)),
                  ]),
                ),
                if (on) Icon(Ph.checkCircleFill, color: g.tint),
              ]),
            ),
          ),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (measured.isNotEmpty) ...[
        Text('جاهایی که سنجیدی', style: T.overline.copyWith(color: g.muted)),
        const SizedBox(height: 6),
        for (final p in measured)
          tile(p, '${fa(p.lux.round())} لوکس · ${relativeDayFa(p.measuredAt ?? 0)}${p.estimated ? ' · با دوربین' : ''}'),
        const SizedBox(height: 8),
        Text('یا تخمینی', style: T.overline.copyWith(color: g.muted)),
        const SizedBox(height: 6),
      ],
      for (final p in estimatePlaces)
        if (sunny || p.lux < 10000) tile(p, 'بدون سنجش · تخمینی'),
      const SizedBox(height: 4),
      TextButton.icon(
        onPressed: () => openLux(context),
        icon: Icon(Ph.sunDim, size: 18, color: g.tint),
        label: Text('همین الان نور جای جدید رو بسنج', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
      ),
    ]);
  }
}

// ───────────── مشاور خرید ─────────────

/// مشاور خرید: برای چی؟ ← کجا؟ ← حیوان و فرصت رسیدگی ← سه پیشنهاد با دلیل
class AdvisorScreen extends StatefulWidget {
  const AdvisorScreen({super.key});
  @override
  State<AdvisorScreen> createState() => _AdvisorScreenState();
}

class _AdvisorScreenState extends State<AdvisorScreen> {
  int step = 0;
  Purpose? purpose;
  Place? place;
  bool? pets;
  bool? weekly;
  bool showAll = false;

  @override
  void initState() {
    super.initState();
    pets = App.I.prefs.hasPets ? true : null;
  }

  Place get _effectivePlace => switch (purpose) {
        // هدیه: جای گیرنده را نمی‌دانیم؛ نور کم تا متوسط فرض می‌شود
        Purpose.gift => estimatePlaces.first,
        Purpose.sunny => place ?? estimatePlaces.last,
        _ => place ?? estimatePlaces[1],
      };

  // هدیه مرحله‌ی «جا» را ندارد؛ برگشت هم باید همان مسیر رفت را برگردد
  void _back() {
    if (step == 0) return Navigator.of(context).pop();
    setState(() => step = (step == 2 && purpose == Purpose.gift) ? 0 : step - 1);
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return PopScope(
      canPop: step == 0,
      onPopInvokedWithResult: (did, _) {
        if (!did) _back();
      },
      child: Scaffold(
        backgroundColor: g.ground,
        appBar: AppBar(
          backgroundColor: g.ground,
          leading: IconButton(tooltip: 'بازگشت', onPressed: _back, icon: const Icon(Ph.arrowRight)),
          title: Text('مشاور خرید', style: T.headline.copyWith(fontWeight: FontWeight.w800)),
          actions: [
            if (App.I.extras.wishlist.isNotEmpty)
              IconButton(
                tooltip: 'فهرست خرید',
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WishlistScreen())),
                icon: const Icon(Ph.bookmarkSimpleFill),
              ),
          ],
        ),
        body: AnimatedSwitcher(
          duration: Motion.d(context, Motion.medium),
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(position: Tween(begin: const Offset(-0.06, 0), end: Offset.zero).animate(a), child: c),
          ),
          child: KeyedSubtree(key: ValueKey(step), child: [_purpose, _place, _habits, _results][step]()),
        ),
      ),
    );
  }

  Widget _frame({required Widget body, required String cta, required VoidCallback? onNext}) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Column(children: [
      Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(22, 4, 22, 16), child: body)),
      Padding(padding: EdgeInsets.fromLTRB(22, 4, 22, 14 + bottom), child: PrimaryButton(cta, onNext)),
    ]);
  }

  Widget _purpose() {
    final g = G.of(context);
    final opts = [
      (Purpose.home, Ill.house, 'خونه‌ی خودم', 'با نور همون اتاق'),
      (Purpose.gift, Ill.gift, 'هدیه', 'کم‌دردسر و بی‌خطر برای هر کسی'),
      (Purpose.office, Ill.office, 'محل کار', 'آخر هفته‌ها بی‌آب'),
      (Purpose.sunny, Ill.sun, 'کنار پنجره‌ی آفتابی', 'آفتاب مستقیم'),
    ];
    return _frame(
      cta: 'ادامه',
      onNext: purpose == null ? null : () => setState(() => step = purpose == Purpose.gift ? 2 : 1),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: Illus(Ill.pottedPlant, size: 120, float: true)),
        const SizedBox(height: 10),
        const TwoWeight('رو برای چی می‌خوای؟', 'گیاه', boldFirst: true, size: 28),
        Text('با ۳ سؤال کوتاه، گیاه‌هایی رو نشونت می‌دم که اون‌جا زنده می‌مونن.', style: T.callout.copyWith(color: g.muted)),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.15,
          children: [
            for (final (k, icon, title, sub) in opts)
              Semantics(
                selected: purpose == k,
                child: Pressable(
                  onTap: () => setState(() => purpose = k),
                  scale: 0.96,
                  label: title,
                  child: AnimatedContainer(
                    duration: Motion.d(context, Motion.medium),
                    padding: const EdgeInsets.all(14),
                    decoration: ShapeDecoration(color: purpose == k ? g.tint : g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Illus(icon, size: 44),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: T.callout.copyWith(fontWeight: FontWeight.w800, color: purpose == k ? Colors.white : g.ink)),
                        Text(sub, style: T.caption.copyWith(fontSize: 11, color: purpose == k ? Colors.white : g.muted)),
                      ]),
                    ]),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => openFinder(context),
          child: Text('خودم می‌گردم (فیلترها)', style: T.callout.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }

  Widget _place() {
    final g = G.of(context);
    return _frame(
      cta: 'ادامه',
      onNext: place == null ? null : () => setState(() => step = 2),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TwoWeight('می‌ذاریش؟', 'کجا', boldFirst: true, size: 28),
        Text('نور مهم‌ترین چیزه. اگه قبلاً نور جایی رو سنجیدی، همونو انتخاب کن.', style: T.callout.copyWith(color: g.muted)),
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: App.I,
          builder: (_, __) => PlacePicker(value: place, sunny: purpose == Purpose.sunny || purpose == Purpose.home, onChanged: (p) => setState(() => place = p)),
        ),
      ]),
    );
  }

  Widget _habits() {
    final g = G.of(context);
    Widget yesNo(String q, bool? v, ValueChanged<bool> set, {String yes = 'آره', String no = 'نه'}) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
          child: Row(children: [
            Expanded(child: Text(q, style: T.callout.copyWith(fontWeight: FontWeight.w700))),
            for (final (label, val) in [(yes, true), (no, false)]) ...[
              const SizedBox(width: 6),
              Pressable(
                onTap: () => set(val),
                scale: 0.92,
                label: label,
                child: AnimatedContainer(
                  duration: Motion.d(context, Motion.medium),
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(color: v == val ? g.ink : g.fill, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(21))),
                  child: Text(label, style: T.footnote.copyWith(fontWeight: FontWeight.w700, color: v == val ? Colors.white : g.ink)),
                ),
              ),
            ],
          ]),
        );
    final gift = purpose == Purpose.gift;
    return _frame(
      cta: 'ببین چی پیشنهاد می‌کنم',
      onNext: (gift || pets != null) && (purpose == Purpose.office || weekly != null) ? () => setState(() => step = 3) : null,
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TwoWeight('کوتاه دیگه', 'دو سؤال', boldFirst: true, size: 28),
        const SizedBox(height: 16),
        if (!gift) yesNo('گربه یا سگ داری؟', pets, (v) => setState(() => pets = v)),
        if (gift)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: ShapeDecoration(color: g.mint, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18))),
            child: Text('برای هدیه، چون جای گیرنده رو نمی‌دونیم، فقط گیاه‌های بی‌خطر برای حیوون و سازگار با نور کم تا متوسط رو پیشنهاد می‌کنم.',
                style: T.footnote.copyWith(color: const Color(0xFF1B4332), height: 1.8)),
          ),
        if (purpose != Purpose.office)
          yesNo('چقدر بهش سر می‌زنی؟', weekly, (v) => setState(() => weekly = v), yes: 'هفته‌ای یه بار', no: 'هر روز'),
        if (purpose == Purpose.office)
          Text('محل کار: آخر هفته‌ها کسی نیست؛ پس گیاه‌هایی که حداقل یک هفته بی‌آب دووم میارن.',
              style: T.footnote.copyWith(color: g.muted, height: 1.8)),
      ]),
    );
  }

  Widget _results() {
    final g = G.of(context);
    final app = App.I;
    final pl = _effectivePlace;
    final q = AdvisorInput(purpose: purpose ?? Purpose.home, place: pl, pets: pets ?? false, weekly: weekly ?? false);
    var list = advise(app.plants.all, q);
    var relaxed = false;
    if (list.isEmpty) {
      list = advise(app.plants.all, q, relaxed: true);
      relaxed = true;
    }
    final shown = showAll ? list.take(12).toList() : list.take(3).toList();
    final placeName = purpose == Purpose.gift ? 'هدیه' : pl.name;
    return ListView(padding: EdgeInsets.fromLTRB(22, 4, 22, 24 + MediaQuery.of(context).padding.bottom), children: [
      TwoWeight('پیشنهاد برای $placeName', fa(shown.length), boldFirst: true, size: 26),
      const SizedBox(height: 10),
      Wrap(spacing: 6, runSpacing: 6, children: [
        _editChip('نور ${fa(pl.lux.round())} لوکس${pl.estimated && pl.measuredAt == null ? ' (تخمینی)' : ''}', () => setState(() => step = purpose == Purpose.gift ? 0 : 1)),
        if (pets == true || purpose == Purpose.gift) _editChip('بی‌خطر برای حیوون', () => setState(() => step = 2)),
        if (weekly == true || purpose == Purpose.office) _editChip('هفته‌ای یه بار سر می‌زنم', () => setState(() => step = 2)),
      ]),
      if (relaxed) ...[
        const SizedBox(height: 10),
        BannerBox('با همه‌ی شرط‌ها گیاهی جور نشد؛ برای همین گیاه‌هایی با نور «سخت» یا آبیاری کوتاه‌تر رو هم آوردم.', Ph.info, BannerKind.warning),
      ],
      const SizedBox(height: 14),
      if (list.isEmpty)
        const StateMessage(Ph.plant, 'گیاهی پیدا نکردم', 'جای پرنورتری رو امتحان کن یا نور رو بسنج.')
      else
        for (var i = 0; i < shown.length; i++)
          StaggerIn(index: i, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: _SuggestionCard(shown[i], best: i == 0, place: pl))),
      if (list.length > 3 && !showAll)
        TextButton(
          onPressed: () => setState(() => showAll = true),
          child: Text('چرا فقط ۳ تا؟ بقیه رو ببین (${fa(list.length - 3)})', style: T.callout.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
        ),
    ]);
  }

  Widget _editChip(String text, VoidCallback onTap) {
    final g = G.of(context);
    return Pressable(
      onTap: onTap,
      scale: 0.94,
      label: 'تغییر: $text',
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(17))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(text, style: T.caption.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          Icon(Ph.pencilSimpleFill, size: 13, color: g.muted),
        ]),
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final Suggestion s;
  final bool best;
  final Place place;
  const _SuggestionCard(this.s, {required this.best, required this.place});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final p = s.plant;
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final saved = App.I.extras.wishlist.contains(p.id);
        return Pressable(
          onTap: () => openSpecies(context, p.id),
          scale: 0.98,
          haptic: false,
          label: p.nameFa,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(26))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 92, height: best ? 130 : 100, child: PlantFigure(p.id, radius: BorderRadius.circular(18))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (best) Text('بهترین انتخاب', style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
                  Text(p.nameFa, style: T.headline.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  for (final r in s.reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Padding(padding: const EdgeInsets.only(top: 5), child: Icon(Ph.check, size: 14, color: g.tint)),
                        const SizedBox(width: 4),
                        Expanded(child: Text(r, style: T.caption.copyWith(color: g.muted, height: 1.6))),
                      ]),
                    ),
                  if (s.caveat != null)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: ShapeDecoration(color: g.warnBg, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(12))),
                      child: Text('یه شرط: ${s.caveat}', style: T.caption.copyWith(color: g.warnFg, height: 1.6)),
                    ),
                  const SizedBox(height: 8),
                  Row(children: [
                    RowCapsule('زنده می‌مونه؟', () => openSurvive(context, p.id)),
                    const Spacer(),
                    IconButton(
                      tooltip: saved ? 'حذف از فهرست خرید' : 'ذخیره در فهرست خرید',
                      onPressed: () {
                        App.I.extras.toggleWish(p.id);
                        App.I.touch();
                      },
                      icon: Icon(saved ? Ph.bookmarkSimpleFill : Ph.bookmarkSimple, color: g.tint),
                    ),
                  ]),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}

/// فهرست خرید (گیاه‌هایی که از مشاور یا «زنده می‌مونه؟» ذخیره شده‌اند)
class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final ids = App.I.extras.wishlist;
        return Scaffold(
          backgroundColor: g.ground,
          appBar: AppBar(backgroundColor: g.ground, title: Text('فهرست خرید', style: T.headline.copyWith(fontWeight: FontWeight.w800))),
          body: ids.isEmpty
              ? const Center(child: StateMessage(Ph.bookmarkSimple, 'فهرست خالیه', 'از مشاور خرید، گیاه‌های دلخواهت رو ذخیره کن.'))
              : ListView(padding: const EdgeInsets.all(20), children: [
                  GroupedSection(dividerInset: 76, rows: [
                    for (final id in ids)
                      if (App.I.plants.byId(id) case final Plant p)
                        ListRow(
                          title: p.nameFa,
                          subtitle: '${p.lightFa} · ${p.waterShortFa}',
                          leading: PlantFigure(p.id, width: 46, height: 50, radius: BorderRadius.circular(14), shadow: false),
                          onTap: () => openSpecies(context, p.id),
                          trailing: IconButton(
                            tooltip: 'حذف',
                            onPressed: () {
                              App.I.extras.toggleWish(p.id);
                              App.I.touch();
                            },
                            icon: Icon(Ph.x, color: g.muted),
                          ),
                        ),
                  ]),
                ]),
        );
      },
    );
  }
}

// ───────────── تو خونه‌م زنده می‌مونه؟ ─────────────

class SurviveScreen extends StatefulWidget {
  final String speciesId;
  const SurviveScreen({super.key, required this.speciesId});
  @override
  State<SurviveScreen> createState() => _SurviveScreenState();
}

class _SurviveScreenState extends State<SurviveScreen> {
  Place? place;

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final p = App.I.plants.byId(widget.speciesId);
    if (p == null) return Scaffold(appBar: AppBar());
    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(
        backgroundColor: g.ground,
        leading: IconButton(
          tooltip: 'بازگشت',
          onPressed: () => place == null ? Navigator.of(context).pop() : setState(() => place = null),
          icon: const Icon(Ph.arrowRight),
        ),
        title: Text('زنده می‌مونه؟', style: T.headline.copyWith(fontWeight: FontWeight.w800)),
      ),
      body: AnimatedSwitcher(
        duration: Motion.d(context, Motion.medium),
        child: place == null ? _pick(p) : _result(p, place!),
      ),
    );
  }

  Widget _pick(Plant p) {
    final g = G.of(context);
    return ListView(key: const ValueKey('pick'), padding: const EdgeInsets.fromLTRB(22, 0, 22, 24), children: [
      Row(children: [
        SizedBox(width: 90, height: 110, child: PlantFigure(p.id, radius: BorderRadius.circular(18))),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.nameFa, style: T.title2.copyWith(fontWeight: FontWeight.w900)),
            LtrText(p.scientificName, style: T.footnote.copyWith(color: G.faint, fontStyle: FontStyle.italic)),
          ]),
        ),
      ]),
      const SizedBox(height: 18),
      const TwoWeight('کجا می‌ذاریش؟', 'توی خونه‌ت', boldFirst: true, size: 26),
      Text('با نوری که قبلاً سنجیدی مقایسه می‌کنم.', style: T.callout.copyWith(color: g.muted)),
      const SizedBox(height: 14),
      ListenableBuilder(listenable: App.I, builder: (_, __) => PlacePicker(value: place, onChanged: (v) => setState(() => place = v))),
    ]);
  }

  Widget _result(Plant p, Place pl) {
    final g = G.of(context);
    final app = App.I;
    final v = lightVerdict(p, pl.lux);
    final pets = app.prefs.hasPets;
    final toxic = pets && p.petToxicity == 'TOXIC';
    final unknown = pets && p.petToxicity == 'UNKNOWN';
    final problems = (v == LightVerdict.good ? 0 : 1) + (toxic ? 1 : 0);
    final (head, sub, color) = switch (v) {
      LightVerdict.good => (problems == 0 ? 'مناسبه' : 'مناسب، با یه شرط', 'اینجا خوب رشد می‌کنه', g.tint),
      LightVerdict.hard => (problems > 1 ? 'سخت، با دو مشکل' : 'سخت', 'اینجا دووم میاره، ولی خوب رشد نمی‌کنه', g.warnFg),
      LightVerdict.tooBright => ('نور زیاده', 'آفتاب مستقیم برگ‌هاش رو می‌سوزونه', g.warnFg),
      LightVerdict.no => ('اینجا نه', 'نورش برای این گیاه خیلی کمه', g.dangerFg),
    };
    final better = [
      for (final o in measuredPlaces(app.myPlants))
        if (o.name != pl.name && lightVerdict(p, o.lux) == LightVerdict.good) o,
    ];
    final alternatives = v == LightVerdict.good
        ? const <Suggestion>[]
        : advise(app.plants.all, AdvisorInput(purpose: Purpose.home, place: pl, pets: pets, weekly: false)).take(3).toList();
    final art = switch (v) { LightVerdict.good => Ill.sunflower, LightVerdict.hard => Ill.sunCloud, _ => Ill.moon };

    return ListView(key: ValueKey(pl.name), padding: EdgeInsets.fromLTRB(22, 0, 22, 24 + MediaQuery.of(context).padding.bottom), children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(30))),
        child: Row(children: [
          Illus(art, size: 86),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p.nameFa} در ${pl.name}', style: T.caption.copyWith(color: g.muted)),
              Text(head, style: T.title2.copyWith(fontWeight: FontWeight.w900, color: color)),
              Text(sub, style: T.footnote.copyWith(color: g.muted)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(Ph.sunFill, color: g.warnFg, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text('نور', style: T.callout.copyWith(fontWeight: FontWeight.w800))),
            Tag(verdictFa(v), v == LightVerdict.good ? g.mint : g.warnBg, v == LightVerdict.good ? const Color(0xFF1B4332) : g.warnFg),
          ]),
          const SizedBox(height: 6),
          Center(child: LuxGauge(lux: pl.lux, target: p.target, width: 240)),
          Text('تو: ${fa(pl.lux.round())} لوکس${pl.estimated && pl.measuredAt == null ? ' (تخمینی)' : ''} · مناسب: ${fa(p.luxTargetMin)} تا ${fa(p.luxTargetMax)}',
              textAlign: TextAlign.center, style: T.footnote.copyWith(color: g.muted)),
        ]),
      ),
      if (toxic || unknown) ...[
        const SizedBox(height: 10),
        BannerBox(
          toxic ? 'برای سگ و گربه سمیه (ASPCA). جایی بذار که دستش نرسه.' : 'سمی بودنش برای حیوون معلوم نیست؛ احتیاط کن.',
          Ph.pawPrintFill,
          toxic ? BannerKind.danger : BannerKind.warning,
        ),
      ],
      if (better.isNotEmpty) ...[
        const SizedBox(height: 10),
        BannerBox('${better.first.name} مناسبه؛ ${fa(better.first.lux.round())} لوکس سنجیدی که توی بازه‌ی مناسبشه.', Ph.mapPinFill,
            BannerKind.neutral),
      ],
      const SizedBox(height: 16),
      PrimaryButton('خریدم؛ بذارش توی ${better.isNotEmpty && v != LightVerdict.good ? better.first.name : pl.name}', () async {
        final room = better.isNotEmpty && v != LightVerdict.good ? better.first.name : pl.name;
        final base = MyPlant(
          speciesId: p.id,
          nickname: p.nameFa,
          room: room,
          createdAt: nowMs(),
          waterEveryDays: p.suggestedInterval(),
          lastWateredAt: nowMs(),
        );
        final id = await app.addPlant(app.withPersonalDays(base, factor: 1.0));
        app.extras.startNewPlant(id);
        if (!context.mounted) return;
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => MyPlantScreen(id: id)));
      }, icon: Ph.plus),
      const SizedBox(height: 8),
      SecondaryButton(app.extras.wishlist.contains(p.id) ? 'توی فهرست خریده' : 'ذخیره برای بعد', () {
        if (!app.extras.wishlist.contains(p.id)) app.extras.toggleWish(p.id);
        setState(() {});
        showToast(context, '${p.nameFa} به فهرست خرید اضافه شد');
      }, icon: Ph.bookmarkSimple),
      if (alternatives.isNotEmpty) ...[
        const SizedBox(height: 20),
        SectionTitle('گیاه مناسب ${pl.name}؟'),
        const SizedBox(height: 8),
        GroupedSection(dividerInset: 76, rows: [
          for (final a in alternatives)
            ListRow(
              title: a.plant.nameFa,
              subtitle: a.reasons.first,
              leading: PlantFigure(a.plant.id, width: 46, height: 50, radius: BorderRadius.circular(14), shadow: false),
              onTap: () => openSpecies(context, a.plant.id),
            ),
        ]),
      ],
    ]);
  }
}
