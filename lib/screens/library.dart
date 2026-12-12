import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/plant.dart';
import '../routes.dart';
import '../ui/kit.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import 'home.dart';
import '../ui/ph.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _q = TextEditingController();
  String? tag;

  static const _tags = {'PET_SAFE': 'ایمن برای حیوانات', 'LOW_LIGHT': 'کم‌نور', 'BEGINNER': 'مناسب مبتدی'};

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = App.I.plants;
    final results = repo.search(_q.text, tag);
    final browsing = _q.text.isEmpty && tag == null;
    const cols = [
      ('PET_SAFE', 'امن برای پت', 'pilea-peperomioides', K.waterSubtle),
      ('LOW_LIGHT', 'کم‌نورپسند', 'zamioculcas-zamiifolia', K.muted),
      ('BEGINNER', 'برای تازه‌کارها', 'crassula-ovata', K.leafSubtle),
    ];

    return CustomScrollView(slivers: [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 20, 0),
        sliver: SliverList.list(children: [
          Text('راهنمای نگهداری ${fa(repo.all.length)} گیاه آپارتمانی', style: KT.sm.copyWith(color: K.mutedFg)),
          Text('دانشنامه', style: KT.title),
          const SizedBox(height: 12),
          KField(
            controller: _q,
            hint: 'اسم فارسی، محلی یا علمی…',
            onChanged: (_) => setState(() {}),
            suffix: _q.text.isEmpty
                ? IconButton(tooltip: 'جستجو با دوربین', onPressed: () => openScan(context), icon: const Icon(Ph.camera, color: K.leaf))
                : IconButton(tooltip: 'پاک کردن', onPressed: () => setState(_q.clear), icon: const Icon(Ph.x, color: K.mutedFg)),
          ),
          const SizedBox(height: 14),
          if (browsing) ...[
            SizedBox(
              height: 150,
              child: Row(children: [
                for (var i = 0; i < cols.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: KTap(
                      label: cols[i].$2,
                      onTap: () => setState(() => tag = cols[i].$1),
                      child: Container(
                        decoration: ShapeDecoration(color: cols[i].$4, shape: kShape(24)),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(children: [
                          Positioned(left: 4, right: 4, top: 40, bottom: -4, child: PlantFigure(cols[i].$3, shadow: false)),
                          PositionedDirectional(start: 12, top: 12, end: 8, child: Text(cols[i].$2, style: KT.xb)),
                        ]),
                      ),
                    ),
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 14),
            const FinderEntryCard(),
            const SizedBox(height: 18),
            KSection('همه از الف تا ی', meta: '${fa(repo.all.length)} گونه'),
            const SizedBox(height: 10),
          ] else ...[
            SizedBox(
              height: 38,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                KChip('همه', selected: tag == null, onTap: () => setState(() => tag = null)),
                for (final e in _tags.entries) ...[
                  const SizedBox(width: 8),
                  KChip(e.value, selected: tag == e.key, onTap: () => setState(() => tag = tag == e.key ? null : e.key)),
                ],
              ]),
            ),
            const SizedBox(height: 14),
          ],
          if (results.isEmpty)
            KEmpty(
              icon: Ph.magnifyingGlass,
              title: _q.text.isNotEmpty ? '«${_q.text}» پیدا نشد' : 'گیاهی با این فیلتر نیست',
              body: 'املای دیگه رو امتحان کن یا با دوربین بشناس',
              actions: [KButton('اسکن با دوربین', () => openScan(context), variant: KVariant.outline, size: KSize.lg, icon: Ph.camera)],
            ),
        ]),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, tabBarSpace(context)),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          delegate: SliverChildBuilderDelegate((c, i) => PlantCard(results[i]), childCount: results.length),
        ),
      ),
    ]);
  }
}

/// کارت گیاه در شبکه (دانشنامه و نتیجه‌ی «گیاه مناسب من»)
class PlantCard extends StatelessWidget {
  final Plant p;
  const PlantCard(this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (p.petToxicity) {
      'TOXIC' => ('سمی برای پت', Tone.clay),
      'NON_TOXIC' => ('امن برای پت', Tone.water),
      _ => (p.lightFa, Tone.sun),
    };
    return KTap(
      label: p.nameFa,
      onTap: () => openSpecies(context, p.id),
      scale: 0.98,
      child: Container(
        decoration: ShapeDecoration(color: K.card, shape: kShape(22, side: K.border)),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Container(
              width: double.infinity,
              color: K.paper,
              padding: const EdgeInsets.only(top: 8),
              child: PlantFigure(p.id, shadow: false, radius: BorderRadius.zero),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.nameFa, style: KT.sb, maxLines: 1, overflow: TextOverflow.ellipsis),
              LtrText(p.scientificName, style: KT.x.copyWith(color: K.mutedFg, fontStyle: FontStyle.italic, fontSize: 11)),
              const SizedBox(height: 6),
              KTag(label, tone: tone),
            ]),
          ),
        ]),
      ),
    );
  }
}
