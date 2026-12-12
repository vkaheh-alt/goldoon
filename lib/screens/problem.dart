import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/diseases.dart';
import '../ui/kit.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../routes.dart';
import '../ui/ph.dart';

/// صفحه‌ی یک آفت/بیماری/مشکل: نشانه‌ها، راه اطمینان، قدم‌های درمان، محصولات با روش مصرف، پیشگیری، منابع
class ProblemScreen extends StatelessWidget {
  final String id;
  const ProblemScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final repo = App.I.diseases;
    final p = repo.byId(id);
    if (p == null) {
      return Scaffold(
        appBar: AppBar(actions: kHomeActions(context)),
        body: const Center(child: StateMessage(Ph.question, 'پیدا نشد', '')),
      );
    }
    final remedies = [for (final r in p.remedies) if (repo.remedies[r] case final x?) x];
    final hasPets = App.I.prefs.hasPets;

    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(backgroundColor: g.ground, title: Text(p.kindFa, style: T.headline), actions: kHomeActions(context)),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 4, 16, 32 + MediaQuery.of(context).padding.bottom), children: [
        Text(p.nameFa, style: T.title1.copyWith(fontWeight: FontWeight.w800)),
        LtrText(p.nameEn, style: T.callout.copyWith(color: g.muted)),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          Tag(p.kindFa, g.fill, g.muted),
          Tag(p.urgencyFa, p.urgency == 'high' ? g.dangerBg : (p.urgency == 'low' ? g.mint : g.warnBg),
              p.urgency == 'high' ? g.dangerFg : (p.urgency == 'low' ? g.tint : g.warnFg)),
          if (p.contagious) Tag('به گیاه‌های دیگه سرایت می‌کنه', g.warnBg, g.warnFg),
        ]),
        const SizedBox(height: 12),
        Text(p.summary, style: T.callout),
        if (p.note != null) ...[
          const SizedBox(height: 12),
          BannerBox(p.note!, Ph.info, BannerKind.neutral),
        ],
        const SizedBox(height: 22),
        const SectionTitle('نشانه‌ها'),
        const SizedBox(height: 10),
        _Card(child: _Bullets(p.signsFa)),
        const SizedBox(height: 22),
        const SectionTitle('چطور مطمئن شوم؟'),
        const SizedBox(height: 10),
        _Card(child: Text(p.confirm, style: T.callout)),
        const SizedBox(height: 22),
        const SectionTitle('همین حالا چه کار کنم؟'),
        const SizedBox(height: 10),
        _Card(child: _Numbered(p.steps)),
        if (remedies.isNotEmpty) ...[
          const SizedBox(height: 22),
          const SectionTitle('کود، محلول و روش‌ها'),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('به ترتیب: اول ساده‌ترین و کم‌خطرترین. روی هر کدوم بزن تا روش مصرفش رو ببینی.',
                style: T.footnote.copyWith(color: g.muted)),
          ),
          if (hasPets && remedies.any((r) => r.kind == 'product')) ...[
            const SizedBox(height: 10),
            const BannerBox('حیوون خونگی داری: بعد از هر سم‌پاشی، تا گیاه خشک نشده دور از دسترسش بذار و آب زیرگلدونی رو دور بریز.',
                Ph.pawPrintFill, BannerKind.warning),
          ],
          const SizedBox(height: 10),
          for (final r in remedies) ...[_RemedyCard(r), const SizedBox(height: 8)],
        ],
        const SizedBox(height: 22),
        const SectionTitle('پیشگیری'),
        const SizedBox(height: 10),
        _Card(child: _Bullets(p.prevention)),
        const SizedBox(height: 22),
        GroupedSection(rows: [
          ListRow(
            title: 'از گیاه‌پزشک بپرس',
            subtitle: 'سؤال یا عکس درباره‌ی ${p.nameFa}',
            leading: const RowIcon(Ph.firstAidKit, Color(0xFFFF375F)),
            onTap: () => openDoctor(context),
          ),
        ]),
        const SizedBox(height: 22),
        const SectionTitle('منابع'),
        const SizedBox(height: 10),
        GroupedSection(dividerInset: 16, rows: [
          for (final s in p.sources)
            ListRow(title: s.title, onTap: () => openUrl(s.url), trailing: Icon(Ph.arrowSquareOut, size: 18, color: g.muted)),
        ]),
        const SizedBox(height: 12),
        Text('این راهنما جای کارشناس رو نمی‌گیره. هر سم یا کودی رو فقط طبق برچسب خودش مصرف کن.',
            style: T.caption.copyWith(color: g.muted)),
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: ShapeDecoration(color: G.of(context).card, shape: RoundedSuperellipseBorder(borderRadius: sectionRadius, side: BorderSide(color: G.of(context).line))),
        child: child,
      );
}

class _Bullets extends StatelessWidget {
  final List<String> items;
  final Color? color;
  const _Bullets(this.items, {this.color});
  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final t in items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 10, left: 10),
              child: Container(width: 6, height: 6, decoration: BoxDecoration(color: color ?? g.tint, shape: BoxShape.circle)),
            ),
            Expanded(child: Text(t, style: T.callout.copyWith(color: color))),
          ]),
        ),
    ]);
  }
}

class _Numbered extends StatelessWidget {
  final List<String> items;
  const _Numbered(this.items);
  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < items.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 24,
              height: 24,
              margin: const EdgeInsets.only(left: 10, top: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: g.mint, shape: BoxShape.circle),
              child: Text(fa(i + 1), style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
            ),
            Expanded(child: Text(items[i], style: T.callout)),
          ]),
        ),
    ]);
  }
}

class _RemedyCard extends StatelessWidget {
  final Remedy r;
  const _RemedyCard(this.r);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final (icon, color) = switch (r.kind) {
      'product' => (Ph.sprayBottle, const Color(0xFFFF9F0A)),
      'fertilizer' => (Ph.flask, const Color(0xFF34C759)),
      _ => (Ph.wrench, const Color(0xFF0A84FF)),
    };
    return Material(
      color: g.card,
      borderRadius: sectionRadius,
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: RowIcon(icon, color),
          title: Text(r.nameFa, style: T.bodyMedium),
          subtitle: Text(r.kindFa, style: T.footnote.copyWith(color: g.muted)),
          children: [
            Text(r.what, style: T.callout.copyWith(color: g.muted)),
            if (r.dose != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: ShapeDecoration(color: g.mint, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(14))),
                child: Row(children: [
                  Icon(Ph.ruler, size: 18, color: g.tint),
                  const SizedBox(width: 8),
                  Expanded(child: Text('مقدار: ${r.dose}', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700))),
                ]),
              ),
            ],
            const SizedBox(height: 12),
            Text('روش مصرف', style: T.headline.copyWith(fontSize: 15)),
            const SizedBox(height: 4),
            _Numbered(r.how),
            if (r.cautions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: ShapeDecoration(color: g.warnBg, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(14))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('احتیاط', style: T.footnote.copyWith(color: g.warnFg, fontWeight: FontWeight.w800)),
                  _Bullets(r.cautions, color: g.warnFg),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// فهرست همه‌ی مشکل‌ها، دسته‌بندی‌شده
class ProblemsScreen extends StatelessWidget {
  const ProblemsScreen({super.key});

  static const _order = ['pest', 'fungal', 'bacterial', 'nutrient', 'care'];
  static const _titles = {
    'pest': 'آفت‌ها',
    'fungal': 'بیماری‌های قارچی',
    'bacterial': 'بیماری‌های باکتریایی',
    'nutrient': 'کمبود مواد غذایی',
    'care': 'مشکل‌های نگهداری',
  };

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final all = App.I.diseases.problems;
    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(backgroundColor: g.ground, title: const Text('آفت‌ها و بیماری‌ها', style: T.headline), actions: kHomeActions(context)),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 4, 16, 32 + MediaQuery.of(context).padding.bottom), children: [
        for (final k in _order)
          if (all.where((p) => p.kind == k).isNotEmpty) ...[
            const SizedBox(height: 14),
            SectionTitle(_titles[k]!),
            const SizedBox(height: 10),
            GroupedSection(dividerInset: 16, rows: [
              for (final p in all.where((p) => p.kind == k))
                ListRow(title: p.nameFa, subtitle: p.nameEn, onTap: () => openProblem(context, p.id)),
            ]),
          ],
      ]),
    );
  }
}
