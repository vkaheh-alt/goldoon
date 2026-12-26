import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/plant.dart';
import '../data/zones.dart';
import '../routes.dart';
import '../ui/art.dart';
import '../ui/kit.dart';
import '../ui/profile_button.dart';
import '../ui/theme.dart';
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

  /// پیشنهاد «شاید منظورت»: گیاه‌هایی که با چند حرف اول جستجو جور درمیان
  List<Plant> _suggest(PlantRepository repo) {
    final q = _q.text.trim();
    if (q.length < 3) return const [];
    return repo.search(q.substring(0, 3), null).take(3).toList();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = App.I.plants;
    final zone = App.I.prefs.zone;
    if (tag == 'MY_ZONE' && zone == null) tag = null;
    // «حیاط شهر من»: گیاه‌هایی که زمستان زون کاربر را بیرون تحمل می‌کنند
    final results = tag == 'MY_ZONE'
        ? repo.search(_q.text, null).where((p) => p.fitFor(zone) == ZoneFit.outdoor).toList()
        : repo.search(_q.text, tag);
    final browsing = _q.text.isEmpty && tag == null;
    const cols = [
      (null, 'همه', 'monstera-deliciosa', K.cream),
      ('PET_SAFE', 'امن برای پت', 'pilea-peperomioides', K.waterSubtle),
      ('LOW_LIGHT', 'کم‌نورپسند', 'zamioculcas-zamiifolia', K.muted),
      ('BEGINNER', 'برای تازه‌کارها', 'crassula-ovata', K.leafSubtle),
      ('MY_ZONE', 'حیاط شهر من', 'rosa-damascena', K.sunSubtle),
    ];

    return CustomScrollView(slivers: [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 20, 0),
        sliver: SliverList.list(children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('راهنمای نگهداری ${fa(repo.all.length)} گیاه', style: KT.sm.copyWith(color: K.mutedFg)),
                Text('دانشنامه', style: KT.title),
              ]),
            ),
            const ProfileButton(),
          ]),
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
          if (_q.text.isEmpty) ...[
            // کارت‌های مجموعه همیشه کارت می‌مانند؛ انتخاب‌شده با قاب سبز و تیک مشخص می‌شود
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: cols.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final on = tag == cols[i].$1;
                  return SizedBox(
                    width: 124,
                    child: KTap(
                      label: cols[i].$2,
                      // «همه» فیلتر را برمی‌دارد؛ بقیه با زدن دوباره خاموش می‌شوند
                      onTap: () async {
                        // بدون زون، اول شهر را بپرس
                        if (cols[i].$1 == 'MY_ZONE' && zone == null) {
                          await openZone(context);
                          if (!mounted || App.I.prefs.zone == null) return;
                        }
                        setState(() => tag = (cols[i].$1 == null || on) ? null : cols[i].$1);
                      },
                      child: AnimatedContainer(
                        duration: Motion.medium,
                        curve: Curves.easeOutCubic,
                        decoration: ShapeDecoration(
                          color: cols[i].$4,
                          shape: kShape(24, side: on ? K.primary : null, width: 2),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(children: [
                          Positioned(left: 4, right: 4, top: 40, bottom: -4, child: PlantFigure(cols[i].$3, shadow: false)),
                          PositionedDirectional(start: 12, top: 12, end: 8, child: Text(cols[i].$2, style: KT.xb)),
                          PositionedDirectional(
                            end: 8,
                            bottom: 8,
                            child: AnimatedScale(
                              duration: Motion.medium,
                              curve: Curves.easeOutBack,
                              scale: on ? 1 : 0,
                              child: const Icon(Ph.checkCircleFill, size: 22, color: K.primary),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            if (browsing) ...[
              const FinderEntryCard(),
              const SizedBox(height: 18),
            ],
            KSection(
              browsing
                  ? 'همه از الف تا ی'
                  : tag == 'MY_ZONE'
                      ? 'کل سال توی حیاط ${App.I.prefs.zoneWhereFa} (زون ${Zones.label(zone!)})'
                      : cols.firstWhere((c) => c.$1 == tag, orElse: () => (tag, _tags[tag] ?? '', '', K.muted)).$2,
              meta: '${fa(results.length)} گونه',
            ),
            const SizedBox(height: 10),
          ],
          if (results.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              child: ArtState(
                fill: false,
                artHeight: 210,
                art: 'empty_search',
                title: _q.text.isNotEmpty ? 'چیزی پیدا نکردیم' : 'گیاهی با این فیلتر نیست',
                body: _q.text.isNotEmpty
                    ? 'برای «${_q.text}» گیاهی توی دانشنامه نیست. یه املای دیگه امتحان کن یا با دوربین شناساییش کن.'
                    : 'یه فیلتر دیگه رو امتحان کن.',
                extra: [
                  if (_suggest(repo).isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text('شاید منظورت این بود', style: KT.xm.copyWith(color: K.mutedFg)),
                    const SizedBox(height: 8),
                    Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                      for (final p in _suggest(repo))
                        KTap(
                          label: p.nameFa,
                          onTap: () => setState(() {
                            _q.text = p.nameFa;
                            tag = null;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: const ShapeDecoration(color: Colors.white, shape: StadiumBorder(side: BorderSide(color: K.border))),
                            child: Text(p.nameFa, style: KT.sb),
                          ),
                        ),
                    ]),
                  ],
                ],
                actions: [PillButton('شناسایی با دوربین', () => openScan(context), icon: Ph.scan)],
              ),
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
