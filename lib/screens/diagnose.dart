import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/app.dart';
import '../data/db.dart';
import '../data/diseases.dart';
import '../data/plant.dart';
import '../health.dart';
import '../routes.dart';
import '../ui/leaf.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../ui/ph.dart';

enum _Step { intro, photo, areas, signs, conditions, results }

/// تشخیص بیماری و آفت: با عکس (Plant.id Health) یا با چند سؤال (کاملاً آفلاین)
class DiagnoseScreen extends StatefulWidget {
  final String? speciesId;
  final int? myPlantId;
  const DiagnoseScreen({super.key, this.speciesId, this.myPlantId});

  @override
  State<DiagnoseScreen> createState() => _DiagnoseScreenState();
}

class _DiagnoseScreenState extends State<DiagnoseScreen> {
  _Step step = _Step.intro;
  final Set<String> areas = {};
  final Set<String> picked = {};
  File? photo;
  HealthResult? health;
  String? photoError;
  String? photoErrorCode;
  bool loading = false;

  DiseaseRepository get repo => App.I.diseases;
  MyPlant? get mine => widget.myPlantId == null ? null : App.I.myPlant(widget.myPlantId!);
  Plant? get plant => App.I.plants.byId(mine?.speciesId ?? widget.speciesId);

  /// امتیاز اضافه‌ی نتیجه‌های عکس برای ترکیب با جواب سؤال‌ها
  Map<String, double> get photoBoost {
    final h = health;
    if (h == null) return const {};
    final m = <String, double>{};
    for (final s in h.suggestions) {
      final p = s.problem;
      if (p == null || s.probability < 0.1) continue;
      m[p.id] = ((m[p.id] ?? 0) + s.probability * 6).clamp(0, 6);
    }
    return m;
  }

  void _go(_Step s) => setState(() => step = s);

  void _back() {
    switch (step) {
      case _Step.intro:
        Navigator.of(context).pop();
      case _Step.photo:
        _go(_Step.intro);
      case _Step.areas:
        _go(health != null ? _Step.photo : _Step.intro);
      case _Step.signs:
        _go(_Step.areas);
      case _Step.conditions:
        _go(_Step.signs);
      case _Step.results:
        _go(_Step.conditions);
    }
  }

  Future<void> _takePhoto(ImageSource source) async {
    if (source == ImageSource.camera) {
      final st = await Permission.camera.request();
      if (!st.isGranted) return;
    }
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1280, imageQuality: 85);
    if (x == null || !mounted) return;
    setState(() {
      photo = File(x.path);
      health = null;
      photoError = null;
      photoErrorCode = null;
      loading = true;
      step = _Step.photo;
    });
    try {
      final r = await HealthService.assess(photo!, repo);
      if (mounted) setState(() => health = r);
    } on HealthError catch (e) {
      if (mounted) {
        setState(() {
          photoError = e.message;
          photoErrorCode = e.code;
        });
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _photoSheet() async {
    final g = G.of(context);
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      backgroundColor: g.card,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('از بخش بیمار عکس بگیر', style: T.headline),
              const SizedBox(height: 4),
              Text('از نزدیک و توی نور روز عکس بگیر، طوری که لکه یا آفت واضح دیده بشه. زیر برگ رو هم فراموش نکن.',
                  style: T.footnote.copyWith(color: g.muted)),
              const SizedBox(height: 12),
              GroupedSection(color: g.ground, rows: [
                ListRow(
                    title: 'دوربین',
                    leading: const RowIcon(Ph.cameraFill, Color(0xFF0A84FF)),
                    onTap: () => Navigator.pop(c, ImageSource.camera)),
                ListRow(
                    title: 'گالری',
                    leading: const RowIcon(Ph.imagesFill, Color(0xFF5E5CE6)),
                    onTap: () => Navigator.pop(c, ImageSource.gallery)),
              ]),
            ]),
          ),
        ),
      ),
    );
    if (src != null) await _takePhoto(src);
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final (eyebrow, title) = switch (step) {
      _Step.intro => ('تشخیص بیماری', 'گیاهم مریضه؟'),
      _Step.photo => ('از روی عکس', 'نتیجه‌ی عکس'),
      _Step.areas => ('مرحله‌ی ۱ از ۴', 'کجای گیاه مشکل داره؟'),
      _Step.signs => ('مرحله‌ی ۲ از ۴', 'چی می‌بینی؟'),
      _Step.conditions => ('مرحله‌ی ۳ از ۴', 'شرایط نگهداری'),
      _Step.results => ('مرحله‌ی ۴ از ۴', 'تشخیص‌های احتمالی'),
    };
    final progress = switch (step) { _Step.areas => 1, _Step.signs => 2, _Step.conditions => 3, _Step.results => 4, _ => 0 };
    final top = MediaQuery.of(context).padding.top;

    return PopScope(
      canPop: step == _Step.intro,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: g.ground,
        body: Stack(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // سربرگ: بازگشت · نوار مراحل · خانه
            Padding(
              padding: EdgeInsets.fromLTRB(16, top + 10, 16, 0),
              child: Row(children: [
                FillIconButton(Ph.arrowRight, 'بازگشت', _back),
                const SizedBox(width: 12),
                Expanded(
                  child: progress == 0
                      ? const SizedBox()
                      : Semantics(
                          label: 'مرحله‌ی ${fa(progress)} از ۴',
                          child: Row(children: [
                            for (var k = 1; k <= 4; k++) ...[
                              if (k > 1) const SizedBox(width: 6),
                              Expanded(
                                child: AnimatedContainer(
                                  duration: Motion.d(context, Motion.medium),
                                  curve: Motion.out,
                                  height: 6,
                                  decoration: ShapeDecoration(color: k <= progress ? g.tint : g.line, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(3)), shadows: k == progress ? [BoxShadow(color: g.tint.withOpacity(0.5), blurRadius: 8)] : const []),
                                ),
                              ),
                            ],
                          ]),
                        ),
                ),
                const SizedBox(width: 12),
                FillIconButton(Ph.house, 'صفحه‌ی اصلی', () => Navigator.of(context).popUntil((r) => r.isFirst)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
              child: AnimatedSwitcher(
                duration: Motion.d(context, Motion.medium),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(position: Tween(begin: const Offset(0, 0.15), end: Offset.zero).animate(a), child: c),
                ),
                child: Column(
                  key: ValueKey(step),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(eyebrow, style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
                    Text(title, style: T.title1),
                  ],
                ),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: Motion.d(context, Motion.medium),
                child: KeyedSubtree(key: ValueKey(step), child: _body(context)),
              ),
            ),
          ]),
          if (_bottom() case final b?)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(16, 24, 16, 16 + MediaQuery.of(context).padding.bottom),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [g.ground.withOpacity(0), g.ground, g.ground],
                    stops: const [0, 0.35, 1],
                  ),
                ),
                child: b,
              ),
            ),
        ]),
      ),
    );
  }

  Widget? _bottom() {
    switch (step) {
      case _Step.areas:
        return PrimaryButton(areas.isEmpty ? 'یکی یا چندتا رو انتخاب کن' : 'ادامه', areas.isEmpty ? null : () => _go(_Step.signs));
      case _Step.signs:
        final n = picked.where((id) => repo.signs.any((s) => s.id == id)).length;
        return PrimaryButton(n == 0 ? 'دست‌کم یه نشانه رو انتخاب کن' : 'ادامه · ${fa(n)} نشانه', n == 0 ? null : () => _go(_Step.conditions));
      case _Step.conditions:
        return PrimaryButton('نشانم بده', () => _go(_Step.results), icon: Ph.magnifyingGlass);
      default:
        return null;
    }
  }

  EdgeInsets _pad(BuildContext c) => EdgeInsets.fromLTRB(16, 10, 16, 130 + MediaQuery.of(c).padding.bottom);

  Widget _body(BuildContext context) => switch (step) {
        _Step.intro => _intro(context),
        _Step.photo => _photo(context),
        _Step.areas => _areas(context),
        _Step.signs => _signs(context),
        _Step.conditions => _conditions(context),
        _Step.results => _results(context),
      };

  // ---------------------------------------------------------------- شروع
  Widget _intro(BuildContext context) {
    final g = G.of(context);
    final p = plant;
    final photoOk = HealthService.available;
    var i = 0;
    return ListView(padding: _pad(context), children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text('نگران نباش؛ با هم دلیلش رو پیدا می‌کنیم. می‌گم چی‌کار کنی، چه کود یا محلولی لازمه و چطور مصرفش کنی.',
            style: T.callout.copyWith(color: g.muted)),
      ),
      if (p != null) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
          child: Row(children: [
            LeafPhoto(p.id, width: 48, height: 48, big: 20, small: 8),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(mine?.nickname ?? p.nameFa, style: T.headline.copyWith(height: 1.3)),
                Text(mine == null ? 'از دانشنامه' : '${p.nameFa} · ${mine!.room}', style: T.caption.copyWith(color: g.muted)),
              ]),
            ),
          ]),
        ),
      ],
      const SizedBox(height: 18),
      Text('چطور بررسی کنیم؟', style: T.headline.copyWith(color: g.muted)),
      const SizedBox(height: 10),
      StaggerIn(
        index: i++,
        child: _ModeCard(
          icon: Ph.listChecks,
          title: 'با چند سؤال',
          body: 'کجای گیاه، چه نشانه‌ای، چه شرایطی. بدون اینترنت، حدود یک دقیقه.',
          tag: 'پیشنهادی',
          onTap: () => _go(_Step.areas),
        ),
      ),
      const SizedBox(height: 12),
      StaggerIn(
        index: i++,
        child: _ModeCard(
          icon: Ph.cameraFill,
          title: 'از روی عکس',
          body: photoOk
              ? 'از بخش بیمار عکس بگیر؛ بعد با چند سؤال دقیق‌ترش می‌کنم.'
              : 'این بخش هنوز روشن نشده؛ فعلاً با چند سؤال بررسی کن.',
          tag: photoOk ? null : 'غیرفعال',
          flip: true,
          muted: !photoOk,
          onTap: photoOk ? _photoSheet : () => openSettings(context).then((_) => setState(() {})),
        ),
      ),
      if (p != null && p.problems.isNotEmpty) ...[
        const SizedBox(height: 24),
        SectionTitle('مشکل‌های رایج ${p.nameFa}'),
        const SizedBox(height: 10),
        GroupedSection(dividerInset: 16, rows: [
          for (final pr in p.problems) ListRow(title: pr.symptom, subtitle: '${pr.cause} ← ${pr.fix}'),
        ]),
      ],
      const SizedBox(height: 18),
      GroupedSection(rows: [
        ListRow(
          title: 'همه‌ی آفت‌ها و بیماری‌ها',
          subtitle: '${fa(repo.problems.length)} مشکل رایج گیاهان آپارتمانی',
          leading: const RowIcon(Ph.bookOpenTextFill, Color(0xFF3CF58C)),
          onTap: () => openProblems(context),
        ),
      ]),
    ]);
  }

  // ---------------------------------------------------------------- نتیجه‌ی عکس
  Widget _photo(BuildContext context) {
    final g = G.of(context);
    final h = health;
    return ListView(padding: _pad(context), children: [
      if (photo != null)
        ClipRSuperellipse(borderRadius: BorderRadius.circular(24), child: Image.file(photo!, height: 220, fit: BoxFit.cover)),
      const SizedBox(height: 16),
      if (loading)
        Row(children: [
          const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
          const SizedBox(width: 12),
          Text('در حال بررسی عکس…', style: T.callout.copyWith(color: g.muted)),
        ]),
      if (photoError != null) ...[
        BannerBox(photoError!, Ph.warningCircle, BannerKind.danger, action: 'عکس دیگه', onAction: _photoSheet),
        if (photoErrorCode != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: SelectableText('کد خطا: $photoErrorCode', textDirection: TextDirection.ltr, style: T.caption.copyWith(color: g.muted)),
          ),
        const SizedBox(height: 12),
        Text('می‌تونی بدون عکس، با چند سؤال ادامه بدی.', style: T.footnote.copyWith(color: g.muted)),
        const SizedBox(height: 12),
        PrimaryButton('با چند سؤال ادامه بده', () => _go(_Step.areas)),
      ],
      if (h != null) ...[
        if (!h.isPlant)
          const BannerBox('توی عکس گیاهی پیدا نکردم. کمی نزدیک‌تر شو و توی نور بهتر دوباره عکس بگیر.', Ph.imageBroken,
              BannerKind.warning),
        if (h.isPlant && h.looksHealthy)
          BannerBox('خبر خوب: احتمالاً سالمه (${fa((h.healthyProbability * 100).round())}٪). اگه نشانه‌ای می‌بینی، با چند سؤال بررسیش کن.',
              Ph.checkCircle, BannerKind.neutral),
        if (h.suggestions.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionTitle('عکس به این‌ها شبیهه'),
          const SizedBox(height: 10),
          GroupedSection(dividerInset: 16, rows: [
            for (final s in h.suggestions)
              ListRow(
                title: s.problem?.nameFa ?? s.name,
                subtitle: s.problem == null ? 'در راهنمای فارسی بَرگا نیست' : s.problem!.kindFa,
                value: '${fa((s.probability * 100).round())}٪',
                onTap: s.problem == null ? null : () => openProblem(context, s.problem!.id),
              ),
          ]),
        ],
        const SizedBox(height: 16),
        Text('تشخیص از روی عکس قطعی نیست. با چند سؤال کوتاه نتیجه رو دقیق‌تر کن.', style: T.footnote.copyWith(color: g.muted)),
        const SizedBox(height: 12),
        PrimaryButton('چند سؤال برای اطمینان', () => _go(_Step.areas), icon: Ph.listChecks),
        const SizedBox(height: 8),
        SecondaryButton('عکس دیگه', _photoSheet),
      ],
    ]);
  }

  // ---------------------------------------------------------------- سؤال‌ها
  Widget _areas(BuildContext context) {
    final g = G.of(context);
    return ListView(padding: _pad(context), children: [
      Text('هر چند مورد که دیدی انتخاب کن.', style: T.callout.copyWith(color: g.muted)),
      const SizedBox(height: 12),
      _TileGrid([
        for (final a in repo.areas)
          _CheckTile(
            text: a.fa,
            icon: _areaIcon(a.id),
            selected: areas.contains(a.id),
            onTap: () => setState(() => areas.contains(a.id) ? areas.remove(a.id) : areas.add(a.id)),
          ),
      ]),
    ]);
  }

  static IconData _areaIcon(String id) => switch (id) {
        'leaf' => Ph.leaf,
        'bugs' => Ph.bug,
        'stem' => Ph.plantFill,
        'soil' => Ph.stack,
        _ => Ph.smileySad,
      };

  Widget _signs(BuildContext context) {
    final g = G.of(context);
    final children = <Widget>[
      Text('نشانه‌هایی که می‌بینی رو انتخاب کن.', style: T.callout.copyWith(color: g.muted)),
    ];
    for (final a in repo.areas.where((a) => areas.contains(a.id))) {
      children
        ..add(const SizedBox(height: 18))
        ..add(SectionTitle(a.fa))
        ..add(const SizedBox(height: 10))
        ..add(_TileGrid([
          for (final s in repo.signs.where((s) => s.area == a.id))
            _CheckTile(
              text: s.fa,
              selected: picked.contains(s.id),
              onTap: () => setState(() => picked.contains(s.id) ? picked.remove(s.id) : picked.add(s.id)),
            ),
        ]));
    }
    return ListView(padding: _pad(context), children: children);
  }

  Widget _conditions(BuildContext context) {
    final g = G.of(context);
    final m = mine;
    return ListView(padding: _pad(context), children: [
      Text('هر کدوم که درباره‌ی گیاهت درسته رو انتخاب کن (اختیاری).', style: T.callout.copyWith(color: g.muted)),
      if (m != null && m.lastLux != null && plant != null) ...[
        const SizedBox(height: 12),
        BannerBox(
            'آخرین نور ثبت‌شده: ${fa(m.lastLux!)} لوکس؛ این گیاه ${fa(plant!.luxTargetMin)} تا ${fa(plant!.luxTargetMax)} لوکس می‌خواد.',
            Ph.sun,
            BannerKind.neutral),
      ],
      const SizedBox(height: 12),
      _TileGrid([
        for (final c in repo.conditions)
          _CheckTile(
            text: c.fa,
            selected: picked.contains(c.id),
            onTap: () => setState(() => picked.contains(c.id) ? picked.remove(c.id) : picked.add(c.id)),
          ),
      ]),
    ]);
  }

  // ---------------------------------------------------------------- نتیجه
  Widget _results(BuildContext context) {
    final g = G.of(context);
    final matches = repo.diagnose(picked, photoBoost: photoBoost);
    return ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + MediaQuery.of(context).padding.bottom), children: [
      if (matches.isEmpty)
        const StateMessage(Ph.binoculars, 'هنوز دلیل روشنی پیدا نکردم',
            'نشانه‌های دیگه‌ای رو امتحان کن یا از گیاه‌پزشک بپرس.')
      else ...[
        Text('روی هر مورد بزن تا ببینی چطور مطمئن شوی و چه کار کنی.', style: T.callout.copyWith(color: g.muted)),
        const SizedBox(height: 12),
        for (final m in matches) ...[_MatchCard(m), const SizedBox(height: 10)],
      ],
      // وقتی مطمئن نیستیم، پرسیدن از کسایی که همین گیاه رو دارن
      if (matches.isEmpty || matches.first.score < 6) ...[
        const SizedBox(height: 4),
        _AskCard(
          onTap: () => openAskCommunity(
            context,
            myPlantId: widget.myPlantId,
            speciesId: plant?.id,
            diagnosis: matches.isEmpty ? 'دلیل روشنی پیدا نشد' : '${matches.first.problem.nameFa} (${matches.first.likelihoodFa})',
            text: [for (final s in [...repo.signs, ...repo.conditions]) if (picked.contains(s.id)) s.fa].join('، '),
            photoPath: photo?.path,
          ),
        ),
      ],
      const SizedBox(height: 12),
      GroupedSection(rows: [
        ListRow(
          title: 'از گیاه‌پزشک بپرس',
          subtitle: 'اگه مطمئن نیستی، با عکس بپرس',
          leading: const RowIcon(Ph.firstAidKit, Color(0xFFFF375F)),
          onTap: () => openDoctor(context, speciesId: plant?.id, myPlantId: widget.myPlantId),
        ),
        ListRow(
          title: 'از اول',
          leading: const RowIcon(Ph.arrowCounterClockwise, Color(0xFF8E8E93)),
          onTap: () => setState(() {
            areas.clear();
            picked.clear();
            health = null;
            photo = null;
            step = _Step.intro;
          }),
        ),
      ]),
      const SizedBox(height: 12),
      Text('این تشخیص راهنماست، نه حکم قطعی. اطلاعاتش از منابع ترویجی دانشگاه‌ها (UC IPM، UMN، CSU و…) جمع شده.',
          style: T.caption.copyWith(color: g.muted)),
    ]);
  }
}

class _MatchCard extends StatelessWidget {
  final DxMatch m;
  const _MatchCard(this.m);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final p = m.problem;
    final strong = m.score >= 6;
    return Material(
      color: g.card,
      borderRadius: sectionRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openProblem(context, p.id),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(p.nameFa, style: T.headline)),
              ForwardChevron(color: g.muted.withOpacity(0.45)),
            ]),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              Tag(m.likelihoodFa, strong ? g.mint : g.fill, strong ? g.tint : g.muted),
              Tag(p.kindFa, g.fill, g.muted),
              if (m.fromPhoto) Tag('از عکس', g.waterBg, g.waterFg),
              if (p.urgency == 'high') Tag(p.urgencyFa, g.dangerBg, g.dangerFg),
              if (p.contagious) Tag('واگیر', g.warnBg, g.warnFg),
            ]),
            const SizedBox(height: 8),
            Text(p.summary, style: T.footnote.copyWith(color: g.muted), maxLines: 3, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ),
    );
  }
}


/// شبکه‌ی دوستونی کاشی‌ها
class _TileGrid extends StatelessWidget {
  final List<Widget> tiles;
  const _TileGrid(this.tiles);

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 10));
      rows.add(IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: tiles[i]),
          const SizedBox(width: 10),
          Expanded(child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox()),
        ]),
      ));
    }
    return Column(children: rows);
  }
}

/// کاشی انتخابی: با انتخاب، حاشیه‌ی سبز درخشان و تیک می‌گیرد
class _CheckTile extends StatelessWidget {
  final String text;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  const _CheckTile({required this.text, required this.selected, required this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Semantics(
      selected: selected,
      child: Pressable(
        onTap: onTap,
        scale: 0.96,
        child: AnimatedContainer(
          duration: Motion.d(context, Motion.medium),
          curve: Motion.out,
          constraints: const BoxConstraints(minHeight: 104),
          padding: const EdgeInsets.all(14),
          decoration: ShapeDecoration(color: selected ? g.tint.withOpacity(0.08) : g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: selected ? g.tint : g.line, width: selected ? 1.5 : 1)), shadows: selected ? [BoxShadow(color: g.tint.withOpacity(0.3), blurRadius: 24, spreadRadius: -8)] : const []),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(children: [
              AnimatedContainer(
                duration: Motion.d(context, Motion.fast),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? g.tint : Colors.transparent,
                  border: Border.all(color: selected ? g.tint : const Color(0xFFD5D5D0), width: 1.5),
                ),
                child: selected ? Icon(Ph.check, size: 18, color: g.onTint) : null,
              ),
              const Spacer(),
              if (icon != null) Icon(icon, size: 22, color: selected ? g.tint : g.muted),
            ]),
            const SizedBox(height: 10),
            Text(text, style: T.footnote.copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: g.ink, height: 1.5)),
          ]),
        ),
      ),
    );
  }
}


/// کارت انتخاب روش تشخیص (برگ‌شکل، با آیکون برجسته)
class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title, body;
  final String? tag;
  final bool flip, muted;
  final VoidCallback onTap;
  const _ModeCard({required this.icon, required this.title, required this.body, required this.onTap, this.tag, this.flip = false, this.muted = false});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final r = leafRadius(40, 16, flip: flip);
    return Pressable(
      onTap: onTap,
      scale: 0.97,
      label: title,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: r, side: BorderSide(color: muted ? g.line : g.tint.withOpacity(0.45))), shadows: muted ? const [] : [BoxShadow(color: g.tint.withOpacity(0.18), blurRadius: 30, spreadRadius: -12)]),
        child: Row(children: [
          Container(
            width: 58,
            height: 58,
            decoration: ShapeDecoration(color: muted ? g.fill : g.tint, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20))),
            child: Icon(icon, size: 28, color: muted ? g.muted : g.onTint),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(title, style: T.headline.copyWith(fontSize: 18, fontWeight: FontWeight.w800, color: muted ? g.muted : g.ink)),
                if (tag != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: ShapeDecoration(color: muted ? g.fill : g.mint, shape: StadiumBorder()),
                    child: Text(tag!, style: T.caption.copyWith(color: muted ? g.muted : g.tint, fontWeight: FontWeight.w800)),
                  ),
                ],
              ]),
              const SizedBox(height: 2),
              Text(body, style: T.footnote.copyWith(color: g.muted)),
            ]),
          ),
          const SizedBox(width: 6),
          ForwardChevron(color: g.muted),
        ]),
      ),
    );
  }
}

/// «از باغچه‌دارها بپرس» زیر نتیجه‌ی نامطمئن
class _AskCard extends StatelessWidget {
  final VoidCallback onTap;
  const _AskCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: ShapeDecoration(color: g.tint, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(26))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: ShapeDecoration(color: const Color(0x1FFFFFFF), shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(14))),
            child: const Icon(Ph.users, color: Color(0xFF95D5B2), size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('از باغچه‌دارها بپرس', style: T.headline.copyWith(color: Colors.white)),
              Text('کسایی که همین گیاه رو نگه داشتن کمکت می‌کنن', style: T.caption.copyWith(color: Colors.white70)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Text('عکس و اطلاعات گیاهت خودش ضمیمه می‌شه؛ لازم نیست از اول توضیح بدی.',
            style: T.footnote.copyWith(color: Colors.white70, height: 1.8)),
        const SizedBox(height: 12),
        Pressable(
          label: 'بپرس',
          scale: 0.97,
          onTap: onTap,
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: const ShapeDecoration(color: Colors.white, shape: StadiumBorder()),
            child: Text('بپرس', style: T.callout.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
          ),
        ),
      ]),
    );
  }
}
