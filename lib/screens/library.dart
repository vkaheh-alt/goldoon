import 'package:flutter/material.dart';

import '../data/app.dart';
import '../data/plant.dart';
import '../routes.dart';
import '../ui/theme.dart';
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
    final g = G.of(context);
    final repo = App.I.plants;
    final results = repo.search(_q.text, tag);
    final browsing = _q.text.isEmpty && tag == null;

    return CustomScrollView(slivers: [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 12, 16, 0),
        sliver: SliverList.list(children: [
          const Text('دانشنامه', style: T.largeTitle),
          Text('راهنمای نگهداری ${fa(repo.all.length)} گیاه آپارتمانی', style: T.callout.copyWith(color: g.muted)),
          const SizedBox(height: 12),
          TextField(
            controller: _q,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'اسم فارسی، محلی یا علمی…',
              hintStyle: T.callout.copyWith(color: g.muted),
              prefixIcon: Icon(Ph.magnifyingGlass, color: g.muted),
              suffixIcon: _q.text.isEmpty
                  ? IconButton(
                      tooltip: 'جستجو با دوربین',
                      onPressed: () => openScan(context),
                      icon: Icon(Ph.camera, color: g.tint))
                  : IconButton(
                      tooltip: 'پاک کردن',
                      onPressed: () => setState(_q.clear),
                      icon: Icon(Ph.x, color: g.muted)),
              filled: true,
              fillColor: g.fill,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              _pill('همه', tag == null, () => setState(() => tag = null)),
              for (final e in _tags.entries) _pill(e.value, tag == e.key, () => setState(() => tag = tag == e.key ? null : e.key)),
            ]),
          ),
          const SizedBox(height: 14),
          if (browsing) ...[const FinderEntryCard(), const SizedBox(height: 14)],
          if (results.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: sectionRadius)),
              child: Column(children: [
                Text(_q.text.isNotEmpty ? '«${_q.text}» پیدا نشد' : 'گیاهی با این فیلتر نیست', style: T.headline, textAlign: TextAlign.center),
                Text('املای دیگه رو امتحان کن یا با دوربین بشناس', style: T.footnote.copyWith(color: g.muted)),
                const SizedBox(height: 10),
                SecondaryButton('اسکن با دوربین', () => openScan(context), icon: Ph.camera),
              ]),
            ),
        ]),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, tabBarSpace(context)),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.74,
          ),
          delegate: SliverChildBuilderDelegate((c, i) => PlantCard(results[i]), childCount: results.length),
        ),
      ),
    ]);
  }

  Widget _pill(String text, bool on, VoidCallback onTap) {
    final g = G.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Material(
        color: on ? g.tint : g.card,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(text,
                style: T.footnote.copyWith(
                    color: on ? (g.dark ? Colors.black : Colors.white) : g.ink, fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
          ),
        ),
      ),
    );
  }
}

/// کارت گیاه در شبکه (دانشنامه و نتیجه‌ی «گیاه مناسب من»)
class PlantCard extends StatelessWidget {
  final Plant p;
  const PlantCard(this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Material(
      color: g.card,
      borderRadius: sectionRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openSpecies(context, p.id),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: PlantPhoto(p.id, width: double.infinity, radius: BorderRadius.circular(20))),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(p.nameFa, style: T.bodyMedium.copyWith(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
              child: Wrap(spacing: 6, runSpacing: 4, children: plantTags(context, p)),
            ),
          ]),
        ),
      ),
    );
  }
}
