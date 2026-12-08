import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../account.dart';
import '../community.dart';
import '../data/app.dart';
import '../data/db.dart';
import '../data/diseases.dart';
import '../data/faq.dart';
import '../routes.dart';
import '../ui/illus.dart';
import '../ui/leaf.dart';
import '../ui/ph.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';

// ─────────────────────────── تب جامعه ───────────────────────────

/// جامعه‌ی باغچه‌دارها: سؤال‌های مرتبط با گیاه‌های کاربر، بی‌جواب‌ها، سؤال‌های خودش و پرسش‌های پرتکرار
class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});
  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

enum _Tab { forYou, unanswered, mine, faq }

class _CommunityScreenState extends State<CommunityScreen> {
  _Tab tab = Community.I.available ? _Tab.forYou : _Tab.faq;
  List<CQuestion>? items;
  String? error;
  bool loading = false, more = true;
  int page = 1;
  List<CQuestion> checkins = const [];

  @override
  void initState() {
    super.initState();
    Account.I.addListener(_reload);
    Community.I.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    Account.I.removeListener(_reload);
    Community.I.removeListener(_reload);
    super.dispose();
  }

  bool get _online => Community.I.available && Community.I.signedIn;

  Future<void> _reload() async {
    if (tab == _Tab.faq || !_online) {
      if (mounted) setState(() => items = null);
      return;
    }
    page = 1;
    more = true;
    await _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (loading) return;
    setState(() {
      loading = true;
      if (reset) error = null;
    });
    try {
      final species = {for (final m in App.I.myPlants) m.speciesId}.toList();
      final f = switch (tab) { _Tab.unanswered => CFeed.unanswered, _Tab.mine => CFeed.mine, _ => CFeed.forYou };
      final r = await Community.I.feed(f, species: species, page: page);
      final mine = (tab == _Tab.mine) ? r : (reset ? await Community.I.feed(CFeed.mine) : null);
      if (!mounted) return;
      setState(() {
        items = reset ? r : [...?items, ...r];
        more = r.length == 20;
        page++;
        if (mine != null) checkins = mine.where((q) => q.checkinDue).toList();
      });
    } on AccountError catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _setTab(_Tab t) {
    if (t == tab) return;
    setState(() {
      tab = t;
      items = null;
    });
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final bottom = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: g.ground,
      body: RefreshIndicator(
        color: g.tint,
        onRefresh: _reload,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 400 && more && !loading && items != null && tab != _Tab.faq) _load();
            return false;
          },
          child: ListView(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 20, tabBarSpace(context) + 80),
            children: [
              const TwoWeight('جامعه‌ی', 'باغچه‌دارها', size: 28),
              const SizedBox(height: 4),
              Text('سؤالت رو با عکس بپرس؛ کسایی که همین گیاه رو دارن جواب می‌دن.', style: T.footnote.copyWith(color: g.muted)),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final (t, label) in [
                    (_Tab.forYou, 'برای تو'),
                    (_Tab.unanswered, 'بی‌جواب'),
                    (_Tab.mine, 'سؤال‌های من'),
                    (_Tab.faq, 'پرتکرار'),
                  ])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: _Chip(label, t == tab, () => _setTab(t)),
                    ),
                ]),
              ),
              const SizedBox(height: 14),
              ..._body(g),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: tabBarSpace(context) - bottom - 10),
        child: SizedBox(
          width: MediaQuery.of(context).size.width - 40,
          child: PrimaryButton('سؤال بپرس', () => openAskCommunity(context), icon: Ph.camera),
        ),
      ),
    );
  }

  List<Widget> _body(G g) {
    if (tab == _Tab.faq) return [const _FaqList()];
    if (!Community.I.available) {
      return [
        const SizedBox(height: 30),
        const StateMessage(Ph.users, 'پرسیدن از باغچه‌دارها به‌زودی روشن می‌شه',
            'تا اون موقع، جواب پرسش‌های پرتکرار و بررسی با چند سؤال در دسترسه.'),
        const SizedBox(height: 12),
        SecondaryButton('پرسش‌های پرتکرار', () => _setTab(_Tab.faq)),
      ];
    }
    if (!Community.I.signedIn) {
      return [
        const SizedBox(height: 30),
        const StateMessage(Ph.users, 'برای دیدن سؤال‌ها وارد شو', 'با شماره‌ت وارد شو؛ شماره‌ت به هیچ‌کس نشون داده نمی‌شه.'),
        const SizedBox(height: 12),
        PrimaryButton('ورود با شماره', () => openLogin(context), icon: Ph.signIn),
      ];
    }
    if (error != null && (items == null || items!.isEmpty)) {
      return [
        const SizedBox(height: 30),
        StateMessage(Ph.wifiSlash, 'سؤال‌ها نیومدن', error!),
        const SizedBox(height: 12),
        SecondaryButton('دوباره امتحان کن', _reload),
      ];
    }
    final list = items;
    if (list == null) return [for (var i = 0; i < 4; i++) const _Skeleton()];
    return [
      for (final q in checkins) Padding(padding: const EdgeInsets.only(bottom: 10), child: _CheckinCard(q, onDone: _reload)),
      if (tab == _Tab.forYou && App.I.myPlants.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: ShapeDecoration(color: g.mint, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18))),
          child: Row(children: [
            Icon(Ph.leaf, size: 18, color: g.tint),
            const SizedBox(width: 8),
            Expanded(
              child: Text('اول سؤال‌های گیاه‌هایی رو می‌بینی که خودت داری.',
                  style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 30),
          child: StateMessage(
            Ph.chatQuestion,
            switch (tab) { _Tab.mine => 'هنوز سؤالی نپرسیدی', _Tab.unanswered => 'سؤال بی‌جوابی نمونده', _ => 'هنوز سؤالی نیست' },
            switch (tab) {
              _Tab.mine => 'از گیاهت عکس بگیر و بپرس؛ اطلاعات گیاهت خودش ضمیمه می‌شه.',
              _Tab.unanswered => 'دستت درد نکنه! همه‌ی سؤال‌ها جواب گرفتن.',
              _ => 'اولین نفری باش که سؤال می‌پرسه.',
            },
          ),
        ),
      for (var i = 0; i < list.length; i++)
        StaggerIn(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: QuestionTile(list[i], onBack: _reload),
          ),
        ),
      if (loading && list.isNotEmpty) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator.adaptive())),
    ];
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  const _Chip(this.label, this.on, this.onTap);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Pressable(
      label: label,
      scale: 0.94,
      onTap: onTap,
      child: Semantics(
        selected: on,
        child: AnimatedContainer(
          duration: Motion.d(context, Motion.fast),
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: ShapeDecoration(color: on ? g.tint : g.card, shape: const StadiumBorder()),
          child: Text(label, style: T.footnote.copyWith(color: on ? Colors.white : g.ink, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();
  @override
  Widget build(BuildContext context) => Container(
        height: 88,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: ShapeDecoration(color: G.of(context).card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
      );
}

/// ردیف یک سؤال در فهرست
class QuestionTile extends StatelessWidget {
  final CQuestion q;
  final VoidCallback? onBack;
  const QuestionTile(this.q, {super.key, this.onBack});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final url = q.photoUrl(thumb: '120x120');
    final fresh = Community.I.hasNew(q);
    return Pressable(
      label: q.text,
      scale: 0.98,
      haptic: false,
      onTap: () async {
        await openQuestion(context, q.id);
        onBack?.call();
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRSuperellipse(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 64,
              height: 64,
              color: g.fill,
              child: url == null
                  ? Icon(Ph.chatQuestion, color: g.muted)
                  : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Icon(Ph.imageBroken, color: g.muted)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(q.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.callout.copyWith(fontWeight: FontWeight.w700, height: 1.6)),
              const SizedBox(height: 4),
              Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                if (q.speciesFa.isNotEmpty) Text(q.speciesFa, style: T.caption.copyWith(color: g.muted)),
                Text(_ago(q.created), style: T.caption.copyWith(color: g.muted)),
                if (q.solved)
                  Tag('حل شد', g.mint, g.tint)
                else if (q.answersCount == 0)
                  Tag('بی‌جواب', g.warnBg, g.warnFg)
                else
                  Tag('${fa(q.answersCount)} جواب', g.fill, g.muted),
                if (fresh) Tag('جواب تازه', g.dangerBg, g.dangerFg),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 2) return 'همین الان';
  if (d.inHours < 1) return '${fa(d.inMinutes)} دقیقه پیش';
  if (d.inDays < 1) return '${fa(d.inHours)} ساعت پیش';
  if (d.inDays == 1) return 'دیروز';
  if (d.inDays < 30) return '${fa(d.inDays)} روز پیش';
  return '${fa(d.inDays ~/ 30)} ماه پیش';
}

// ─────────────────────────── پرسیدن ───────────────────────────

/// نوشتن سؤال: عکس + یه خط؛ اطلاعات گیاه کاربر خودکار ضمیمه می‌شود (قابل خاموش کردن)
class AskCommunityScreen extends StatefulWidget {
  final int? myPlantId;
  final String? speciesId, diagnosis, text;
  final String? photoPath;
  const AskCommunityScreen({super.key, this.myPlantId, this.speciesId, this.diagnosis, this.text, this.photoPath});
  @override
  State<AskCommunityScreen> createState() => _AskCommunityScreenState();
}

class _AskCommunityScreenState extends State<AskCommunityScreen> {
  late final TextEditingController _text = TextEditingController(text: widget.text ?? '');
  late final TextEditingController _name = TextEditingController(text: Account.I.displayName);
  late int? plantId = widget.myPlantId;
  late String? speciesId = widget.speciesId;
  File? photo;
  bool attach = true, sending = false;
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.photoPath != null && File(widget.photoPath!).existsSync()) photo = File(widget.photoPath!);
    if (plantId == null && speciesId != null) {
      for (final m in App.I.myPlants) {
        if (m.speciesId == speciesId) {
          plantId = m.id;
          break;
        }
      }
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _name.dispose();
    super.dispose();
  }

  MyPlant? get _mine => plantId == null ? null : App.I.myPlant(plantId!);
  String? get _species => _mine?.speciesId ?? speciesId;

  Future<void> _pick() async {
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
              const Text('از بخش مشکل‌دار عکس بگیر', style: T.headline),
              const SizedBox(height: 4),
              Text('از نزدیک و توی نور روز؛ اگه آفت می‌بینی، زیر برگ رو هم بگیر.', style: T.footnote.copyWith(color: g.muted)),
              const SizedBox(height: 12),
              GroupedSection(color: g.ground, rows: [
                ListRow(title: 'دوربین', leading: const RowIcon(Ph.cameraFill, Color(0xFF0A84FF)), onTap: () => Navigator.pop(c, ImageSource.camera)),
                ListRow(title: 'گالری', leading: const RowIcon(Ph.imagesFill, Color(0xFF5E5CE6)), onTap: () => Navigator.pop(c, ImageSource.gallery)),
              ]),
            ]),
          ),
        ),
      ),
    );
    if (src == null) return;
    final x = await ImagePicker().pickImage(source: src, maxWidth: 1280, imageQuality: 82);
    if (x != null && mounted) setState(() => photo = File(x.path));
  }

  Future<void> _pickPlant() async {
    final g = G.of(context);
    final mine = App.I.myPlants;
    final r = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: g.card,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.7),
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
              const Text('درباره‌ی کدوم گیاهه؟', style: T.headline),
              const SizedBox(height: 12),
              GroupedSection(color: g.ground, rows: [
                for (final m in mine)
                  ListRow(
                    title: m.nickname,
                    subtitle: App.I.plants.byId(m.speciesId)?.nameFa,
                    leading: PlantBubble(m.speciesId, 36),
                    onTap: () => Navigator.pop(c, m.id),
                  ),
                ListRow(title: 'گیاهی که توی باغچه‌م نیست', leading: const RowIcon(Ph.question, Color(0xFF8E8E93)), onTap: () => Navigator.pop(c, -1)),
              ]),
            ]),
          ),
        ),
      ),
    );
    if (r == null || !mounted) return;
    setState(() {
      plantId = r < 0 ? null : r;
      if (r < 0) speciesId = null;
    });
  }

  Map<String, dynamic> get _context {
    final m = _mine;
    if (!attach || m == null) return widget.diagnosis == null || !attach ? const {} : {'diagnosis': widget.diagnosis};
    return plantContext(m, App.I.plants.byId(m.speciesId), diagnosis: widget.diagnosis);
  }

  Future<void> _continue() async {
    FocusScope.of(context).unfocus();
    final t = _text.text.trim();
    if (t.length < 10) {
      setState(() => error = 'یه کم بیشتر توضیح بده (حداقل ۱۰ حرف).');
      return;
    }
    if (Account.I.displayName.isEmpty && _name.text.trim().length < 2) {
      setState(() => error = 'یه اسم کوتاه برای نمایش بنویس.');
      return;
    }
    setState(() => error = null);
    final faq = faqsFor(t, App.I.diseases);
    List<CQuestion> solved = const [];
    try {
      solved = await Community.I.solvedFor(_species ?? '');
    } catch (_) {}
    if (!mounted) return;
    if (faq.isEmpty && solved.isEmpty) return _send();
    final go = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: G.of(context).card,
      builder: (c) => Directionality(textDirection: TextDirection.rtl, child: _SimilarSheet(faq: faq, solved: solved)),
    );
    if (go == true) await _send();
  }

  Future<void> _send() async {
    setState(() {
      sending = true;
      error = null;
    });
    try {
      if (Account.I.displayName.isEmpty) await Account.I.setDisplayName(_name.text);
      final sp = _species;
      final q = await Community.I.ask(
        text: _text.text,
        photo: photo,
        speciesId: sp ?? '',
        speciesFa: sp == null ? '' : (App.I.plants.byId(sp)?.nameFa ?? ''),
        context: _context,
      );
      if (!mounted) return;
      showToast(context, 'سؤالت رسید! وقتی جواب بیاد اینجا خبرت می‌کنم.');
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => QuestionScreen(id: q.id)));
    } on AccountError catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final m = _mine;
    final sp = _species;
    final p = App.I.plants.byId(sp);
    final ctx = _context;
    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(backgroundColor: g.ground, title: const Text('سؤال تازه', style: T.headline)),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
        // گیاه
        Pressable(
          label: 'انتخاب گیاه',
          scale: 0.98,
          onTap: App.I.myPlants.isEmpty ? null : _pickPlant,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20))),
            child: Row(children: [
              if (sp != null) PlantBubble(sp, 40) else const RowIcon(Ph.plant, Color(0xFF2D6A4F)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(m?.nickname ?? p?.nameFa ?? 'گیاهی انتخاب نشده', style: T.callout.copyWith(fontWeight: FontWeight.w700)),
                  if (p != null) LtrText(p.scientificName, style: T.caption.copyWith(color: g.muted)),
                ]),
              ),
              if (App.I.myPlants.isNotEmpty) Text('عوض کن', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        // عکس
        Row(children: [
          if (photo != null)
            Stack(children: [
              ClipRSuperellipse(
                borderRadius: BorderRadius.circular(20),
                child: Image.file(photo!, width: 108, height: 108, fit: BoxFit.cover, cacheWidth: 360),
              ),
              PositionedDirectional(
                top: 6,
                end: 6,
                child: Pressable(
                  label: 'حذف عکس',
                  onTap: () => setState(() => photo = null),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(color: Color(0x99000000), shape: BoxShape.circle),
                    child: const Icon(Ph.x, size: 15, color: Colors.white),
                  ),
                ),
              ),
            ]),
          if (photo != null) const SizedBox(width: 10),
          Pressable(
            label: photo == null ? 'افزودن عکس' : 'عوض کردن عکس',
            onTap: _pick,
            child: Container(
              width: 108,
              height: 108,
              decoration: ShapeDecoration(
                color: g.card,
                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: g.line, width: 1.5)),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Ph.camera, color: g.tint, size: 26),
                const SizedBox(height: 4),
                Text(photo == null ? 'عکس بگیر' : 'عکس دیگه', style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
          if (photo == null) ...[
            const SizedBox(width: 12),
            Expanded(child: Text('با عکس، جواب‌ها خیلی دقیق‌تر می‌شن.', style: T.footnote.copyWith(color: g.muted))),
          ],
        ]),
        const SizedBox(height: 12),
        // متن
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('سؤالت چیه؟', style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
            TextField(
              controller: _text,
              maxLength: 500,
              minLines: 3,
              maxLines: 8,
              textInputAction: TextInputAction.newline,
              style: T.body,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: 'مثلاً: نوک برگ‌هاش قهوه‌ای شده، از وقتی بخاری رو روشن کردیم.',
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        // اطلاعات ضمیمه
        if (m != null || widget.diagnosis != null)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('همراه سؤالت می‌فرستم', style: T.callout.copyWith(fontWeight: FontWeight.w700))),
                Switch.adaptive(value: attach, activeTrackColor: g.tint, onChanged: (v) => setState(() => attach = v)),
              ]),
              AnimatedSize(
                duration: Motion.d(context, Motion.medium),
                curve: Motion.out,
                child: attach
                    ? Padding(padding: const EdgeInsets.only(bottom: 6, left: 8), child: ContextList(ctx, dense: false))
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 8, left: 8),
                        child: Text('فقط عکس و متن فرستاده می‌شه؛ جواب‌ها ممکنه کلی‌تر باشن.', style: T.footnote.copyWith(color: g.muted)),
                      ),
              ),
            ]),
          ),
        if (Account.I.displayName.isEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('اسمت توی جامعه', style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
              TextField(
                controller: _name,
                maxLength: 30,
                style: T.body,
                decoration: const InputDecoration(border: InputBorder.none, isDense: true, hintText: 'مثلاً: سارا'),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 10),
        Text('سؤالت با اسمت نشون داده می‌شه، نه شماره‌ت. شماره، لینک و آیدی توی متن مجاز نیست.',
            style: T.caption.copyWith(color: g.muted)),
        if (error != null) ...[
          const SizedBox(height: 10),
          BannerBox(error!, Ph.warningCircle, BannerKind.danger),
        ],
        const SizedBox(height: 16),
        PrimaryButton('ادامه', sending ? null : _continue, loading: sending),
      ]),
    );
  }
}

/// «شاید جوابت اینجاست»: پرسش‌های پرتکرار مرتبط و سؤال‌های حل‌شده‌ی همین گیاه
class _SimilarSheet extends StatelessWidget {
  final List<Faq> faq;
  final List<CQuestion> solved;
  const _SimilarSheet({required this.faq, required this.solved});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 16), children: [
          const TwoWeight('شاید', 'جوابت اینجاست', size: 22),
          const SizedBox(height: 4),
          Text('این‌ها شبیه سؤال تو هستن و جوابشون آماده‌ست:', style: T.footnote.copyWith(color: g.muted)),
          const SizedBox(height: 12),
          for (final f in faq)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _MiniRow(
                icon: Ph.bookOpenText,
                title: f.q,
                sub: 'راهنمای منبع‌دار بَرگا',
                onTap: () => openFaq(context, f.id),
              ),
            ),
          for (final q in solved)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _MiniRow(
                icon: Ph.checkCircle,
                title: q.text,
                sub: 'حل شد · ${fa(q.answersCount)} جواب',
                onTap: () => openQuestion(context, q.id),
              ),
            ),
          const SizedBox(height: 8),
          PrimaryButton('جوابم اینجا نبود، بفرست', () => Navigator.pop(context, true), icon: Ph.send),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('برگشت به نوشتن', style: T.callout.copyWith(color: g.muted)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _MiniRow extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final VoidCallback onTap;
  const _MiniRow({required this.icon, required this.title, required this.sub, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Pressable(
      label: title,
      scale: 0.98,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: ShapeDecoration(color: g.ground, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18))),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: ShapeDecoration(color: g.mint, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(12))),
            child: Icon(icon, size: 19, color: g.tint),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.footnote.copyWith(fontWeight: FontWeight.w700, color: g.ink)),
              Text(sub, style: T.caption.copyWith(color: g.muted)),
            ]),
          ),
          ForwardChevron(color: g.muted, size: 18),
        ]),
      ),
    );
  }
}

/// اطلاعات گیاه ضمیمه‌ی سؤال
class ContextList extends StatelessWidget {
  final Map<String, dynamic> ctx;
  final bool dense;
  const ContextList(this.ctx, {super.key, this.dense = true});

  static List<(IconData, String, String)> rows(Map<String, dynamic> c) => [
        if (c['room'] is String) (Ph.house, 'جا', c['room'] as String),
        if (c['lux'] is num)
          (
            Ph.sun,
            'نور',
            '${fa(c['lux'] as num)} لوکس${c['lux_days'] is num ? ' · ${(c['lux_days'] as num) == 0 ? 'امروز' : '${fa(c['lux_days'] as num)} روز پیش'}' : ''}'
                '${c['lux_need'] is String ? ' (نیازش ${_range(c['lux_need'] as String)})' : ''}'
          ),
        if (c['water_every'] is num)
          (
            Ph.drop,
            'آب',
            'هر ${fa(c['water_every'] as num)} روز${c['water_days'] is num ? ' · آخرین بار ${(c['water_days'] as num) == 0 ? 'امروز' : '${fa(c['water_days'] as num)} روز پیش'}' : ''}'
          ),
        if (c['diagnosis'] is String) (Ph.magnifyingGlass, 'بررسی بَرگا', c['diagnosis'] as String),
      ];

  static String _range(String r) {
    final p = r.split('-');
    return p.length == 2 ? '${fa(int.tryParse(p[0]) ?? 0)} تا ${fa(int.tryParse(p[1]) ?? 0)}' : r;
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final r = rows(ctx);
    if (r.isEmpty) return Text('اطلاعاتی از این گیاه ثبت نشده.', style: T.footnote.copyWith(color: g.muted));
    return Column(children: [
      for (final (icon, label, value) in r)
        Padding(
          padding: EdgeInsets.symmetric(vertical: dense ? 3 : 5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 28,
              height: 28,
              decoration: ShapeDecoration(color: g.mint, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(9))),
              child: Icon(icon, size: 15, color: g.tint),
            ),
            const SizedBox(width: 10),
            SizedBox(width: 70, child: Padding(padding: const EdgeInsets.only(top: 4), child: Text(label, style: T.caption.copyWith(color: g.muted)))),
            Expanded(child: Padding(padding: const EdgeInsets.only(top: 3), child: Text(value, style: T.footnote.copyWith(fontWeight: FontWeight.w600, color: g.ink)))),
          ]),
        ),
    ]);
  }
}

// ─────────────────────────── یک سؤال و جواب‌ها ───────────────────────────

class QuestionScreen extends StatefulWidget {
  final String id;
  const QuestionScreen({super.key, required this.id});
  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  CQuestion? q;
  List<CAnswer> answers = const [];
  Map<String, String> votes = const {};
  String? error;
  bool loading = true, sending = false;
  final _reply = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => error = null);
    try {
      final qq = await Community.I.question(widget.id);
      final aa = await Community.I.answers(widget.id);
      final vv = await Community.I.myVotes([for (final a in aa) a.id]);
      if (qq.mine) await Community.I.markSeen(qq.id, qq.answersCount);
      if (!mounted) return;
      setState(() {
        q = qq;
        answers = _sorted(aa, qq);
        votes = vv;
      });
    } on AccountError catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  /// جواب حل‌کننده اول، بعد «مفید بود» بیشتر، بعد قدیمی‌تر
  List<CAnswer> _sorted(List<CAnswer> a, CQuestion qq) => [...a]..sort((x, y) {
      if (x.id == qq.solvedAnswer) return -1;
      if (y.id == qq.solvedAnswer) return 1;
      final h = y.helpful.compareTo(x.helpful);
      return h != 0 ? h : x.created.compareTo(y.created);
    });

  Future<void> _guard(Future<void> Function() f) async {
    try {
      await f();
    } on AccountError catch (e) {
      if (mounted) showToast(context, e.message);
    }
  }

  Future<void> _toggleVote(CAnswer a) => _guard(() async {
        final v = votes[a.id];
        if (v == null) {
          final id = await Community.I.vote(a.id);
          setState(() => votes = {...votes, a.id: id});
        } else {
          await Community.I.unvote(v);
          setState(() => votes = {...votes}..remove(a.id));
        }
        final aa = await Community.I.answers(widget.id);
        if (mounted && q != null) setState(() => answers = _sorted(aa, q!));
      });

  Future<void> _solve(CAnswer a) => _guard(() async {
        final nq = q!.solvedAnswer == a.id ? await Community.I.reopen(q!.id) : await Community.I.markSolved(q!.id, a.id);
        if (!mounted) return;
        setState(() {
          q = nq;
          answers = _sorted(answers, nq);
        });
        if (nq.solved) showToast(context, 'آخیش! خوشحالم حل شد. دو هفته دیگه ازت می‌پرسم گیاهت بهتر شد یا نه.');
      });

  Future<void> _send() async {
    final t = _reply.text.trim();
    if (t.length < 5) {
      showToast(context, 'جوابت یه کم کوتاهه.');
      return;
    }
    setState(() => sending = true);
    try {
      await Community.I.answer(widget.id, t);
      _reply.clear();
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      showToast(context, 'ممنون که کمک کردی!');
      await _load();
    } on AccountError catch (e) {
      if (mounted) showToast(context, e.message);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _report(String type, String id) async {
    final g = G.of(context);
    final reason = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: g.card,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('چه مشکلی داره؟', style: T.headline),
              const SizedBox(height: 4),
              Text('اگه چند نفر گزارش بدن، تا بررسی پنهان می‌شه.', style: T.footnote.copyWith(color: g.muted)),
              const SizedBox(height: 12),
              GroupedSection(color: g.ground, rows: [
                for (final (k, label) in [('spam', 'تبلیغ یا هرزنامه'), ('rude', 'بی‌احترامی'), ('wrong', 'توصیه‌ی خطرناک یا غلط'), ('other', 'چیز دیگه')])
                  ListRow(title: label, onTap: () => Navigator.pop(c, k)),
              ]),
            ]),
          ),
        ),
      ),
    );
    if (reason == null) return;
    await _guard(() async {
      await Community.I.report(type, id, reason);
      if (mounted) showToast(context, 'ممنون؛ گزارشت رسید.');
    });
  }

  Future<void> _deleteQuestion() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('سؤال پاک بشه؟'),
        content: const Text('سؤال و همه‌ی جواب‌هاش برای همیشه پاک می‌شن.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('نه')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('پاک کن')),
        ],
      ),
    );
    if (ok != true) return;
    await _guard(() async {
      await Community.I.deleteQuestion(widget.id);
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final qq = q;
    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(
        backgroundColor: g.ground,
        title: Text(qq?.speciesFa.isNotEmpty == true ? qq!.speciesFa : 'سؤال', style: T.headline),
        actions: [
          if (qq != null)
            PopupMenuButton<String>(
              icon: Icon(Ph.caretDown, color: g.ink),
              tooltip: 'بیشتر',
              onSelected: (v) => v == 'delete' ? _deleteQuestion() : _report('question', qq.id),
              itemBuilder: (_) => [
                if (qq.mine) const PopupMenuItem(value: 'delete', child: Text('پاک کردن سؤال')),
                if (!qq.mine) const PopupMenuItem(value: 'report', child: Text('گزارش سؤال')),
              ],
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator.adaptive())
          : (qq == null)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      StateMessage(Ph.wifiSlash, 'سؤال باز نشد', error ?? ''),
                      const SizedBox(height: 12),
                      SecondaryButton('دوباره امتحان کن', _load),
                    ]),
                  ),
                )
              : Column(children: [
                  Expanded(
                    child: RefreshIndicator(
                      color: g.tint,
                      onRefresh: _load,
                      child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 20), children: [
                        _QuestionCard(qq),
                        if (qq.checkinDue) ...[
                          const SizedBox(height: 10),
                          _CheckinCard(qq, onDone: _load),
                        ],
                        const SizedBox(height: 16),
                        Row(children: [
                          Expanded(
                            child: Text(answers.isEmpty ? 'هنوز جوابی نیومده' : '${fa(answers.length)} جواب',
                                style: T.headline),
                          ),
                          if (qq.mine && answers.isNotEmpty && !qq.solved)
                            Text('جوابی که کمکت کرد رو علامت بزن', style: T.caption.copyWith(color: g.muted)),
                        ]),
                        const SizedBox(height: 10),
                        if (answers.isEmpty)
                          Text(
                            qq.mine
                                ? 'سؤالت به کسایی که ${qq.speciesFa.isEmpty ? 'گیاه دارن' : qq.speciesFa + ' دارن'} نشون داده می‌شه. وقتی جواب بیاد، اینجا علامت «جواب تازه» می‌خوره.'
                                : 'اگه تجربه‌ای داری، اولین جواب رو تو بده.',
                            style: T.footnote.copyWith(color: g.muted, height: 1.9),
                          ),
                        for (var i = 0; i < answers.length; i++)
                          StaggerIn(
                            index: i,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _AnswerCard(
                                answers[i],
                                solved: answers[i].id == qq.solvedAnswer,
                                voted: votes.containsKey(answers[i].id),
                                canSolve: qq.mine && !answers[i].mine,
                                onVote: () => _toggleVote(answers[i]),
                                onSolve: () => _solve(answers[i]),
                                onReport: () => _report('answer', answers[i].id),
                                onDelete: () => _guard(() async {
                                  await Community.I.deleteAnswer(answers[i].id);
                                  await _load();
                                }),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                  _Composer(controller: _reply, sending: sending, onSend: _send, mine: qq.mine),
                ]),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final CQuestion q;
  const _QuestionCard(this.q);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final url = q.photoUrl(thumb: '');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (url != null) ...[
          Pressable(
            label: 'بزرگ کردن عکس',
            scale: 0.99,
            haptic: false,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _PhotoView(url))),
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.network(url, fit: BoxFit.cover,
                    loadingBuilder: (c, child, p) => p == null ? child : Container(color: g.fill),
                    errorBuilder: (_, __, ___) => Container(color: g.fill, child: Icon(Ph.imageBroken, color: g.muted))),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        _Author(q.authorName, q.authorRole, q.created),
        const SizedBox(height: 8),
        Text(q.text, style: T.body.copyWith(height: 1.8)),
        if (q.context.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: ShapeDecoration(color: g.ground, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(16))),
            child: ContextList(q.context),
          ),
        ],
        if (q.solved) ...[
          const SizedBox(height: 10),
          Row(children: [
            Icon(Ph.checkCircleFill, size: 18, color: g.tint),
            const SizedBox(width: 6),
            Text(q.outcome == 'better' ? 'حل شد · گیاهش بهتر شده' : 'حل شد', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
          ]),
        ],
      ]),
    );
  }
}

class _Author extends StatelessWidget {
  final String name, role;
  final DateTime at;
  const _Author(this.name, this.role, this.at);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final badge = roleFa(role);
    return Row(children: [
      Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: g.mint, shape: BoxShape.circle),
        child: Text(name.isEmpty ? '؟' : name.characters.first, style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
      ),
      const SizedBox(width: 8),
      Flexible(child: Text(name, overflow: TextOverflow.ellipsis, style: T.footnote.copyWith(fontWeight: FontWeight.w800, color: g.ink))),
      if (badge.isNotEmpty) ...[
        const SizedBox(width: 6),
        Icon(Ph.sealCheck, size: 15, color: role == 'expert' ? const Color(0xFF8A5A00) : g.tint),
        const SizedBox(width: 2),
        Text(badge, style: T.caption.copyWith(color: role == 'expert' ? const Color(0xFF8A5A00) : g.tint, fontWeight: FontWeight.w700)),
      ],
      const SizedBox(width: 8),
      Text(_ago(at), style: T.caption.copyWith(color: g.muted)),
    ]);
  }
}

class _AnswerCard extends StatelessWidget {
  final CAnswer a;
  final bool solved, voted, canSolve;
  final VoidCallback onVote, onSolve, onReport, onDelete;
  const _AnswerCard(this.a,
      {required this.solved,
      required this.voted,
      required this.canSolve,
      required this.onVote,
      required this.onSolve,
      required this.onReport,
      required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: ShapeDecoration(
        color: g.card,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(22),
          side: solved ? BorderSide(color: G.leaf, width: 2) : BorderSide.none,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (solved)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Icon(Ph.checkCircleFill, size: 17, color: g.tint),
              const SizedBox(width: 6),
              Text('این جواب مشکل رو حل کرد', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
            ]),
          ),
        _Author(a.authorName, a.authorRole, a.created),
        const SizedBox(height: 8),
        SelectableText(a.text, style: T.callout.copyWith(height: 1.85, color: g.ink)),
        if (a.mentionsChemical) ...[
          const SizedBox(height: 8),
          Pressable(
            label: 'راهنمای درمان',
            scale: 0.98,
            haptic: false,
            onTap: () => openProblems(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: ShapeDecoration(color: g.dangerBg, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(14))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Ph.warningCircle, size: 16, color: g.dangerFg),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('هر سم، کود یا محلولی رو فقط طبق برچسب خودش مصرف کن؛ اگه حیوون خونگی داری، دور از دسترسش. راهنمای درمان ←',
                      style: T.caption.copyWith(color: g.dangerFg, height: 1.8)),
                ),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 6),
        Row(children: [
          Pressable(
            label: voted ? 'برداشتن «مفید بود»' : 'مفید بود',
            scale: 0.92,
            onTap: a.mine ? null : onVote,
            child: AnimatedContainer(
              duration: Motion.d(context, Motion.fast),
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: ShapeDecoration(color: voted ? g.mint : g.ground, shape: const StadiumBorder()),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Ph.thumbsUp, size: 16, color: voted ? g.tint : g.muted),
                const SizedBox(width: 6),
                Text(a.helpful > 0 ? 'مفید بود · ${fa(a.helpful)}' : 'مفید بود',
                    style: T.caption.copyWith(color: voted ? g.tint : g.muted, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
          const Spacer(),
          if (a.mine)
            IconButton(onPressed: onDelete, tooltip: 'پاک کردن جواب', icon: Icon(Ph.x, size: 18, color: g.muted))
          else
            IconButton(onPressed: onReport, tooltip: 'گزارش جواب', icon: Icon(Ph.flag, size: 18, color: g.muted)),
        ]),
        if (canSolve)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: SizedBox(
              width: double.infinity,
              child: Pressable(
                label: solved ? 'برداشتن علامت حل شد' : 'این جواب مشکلم رو حل کرد',
                scale: 0.97,
                onTap: onSolve,
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(color: solved ? g.ground : g.mint, shape: const StadiumBorder()),
                  child: Text(solved ? 'برداشتن علامت «حل شد»' : 'این جواب مشکلم رو حل کرد',
                      style: T.footnote.copyWith(color: solved ? g.muted : g.tint, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final bool sending, mine;
  final VoidCallback onSend;
  const _Composer({required this.controller, required this.sending, required this.onSend, required this.mine});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(color: g.card, boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, -4))]),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: ShapeDecoration(color: g.ground, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 5,
              maxLength: 1500,
              style: T.callout,
              decoration: InputDecoration(
                border: InputBorder.none,
                counterText: '',
                hintText: mine ? 'توضیح بیشتر یا جواب به سؤال‌ها…' : 'جوابت رو بنویس…',
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tactile(
          label: 'فرستادن جواب',
          width: 48,
          height: 48,
          radius: BorderRadius.circular(24),
          face: g.tint,
          onTap: sending ? null : onSend,
          child: sending
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Ph.send, color: Colors.white, size: 20),
        ),
      ]),
    );
  }
}

class _PhotoView extends StatelessWidget {
  final String url;
  const _PhotoView(this.url);
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: Center(child: InteractiveViewer(maxScale: 4, child: Image.network(url))),
      );
}

/// دو هفته بعد از «حل شد»: «بهتر شد؟»
class _CheckinCard extends StatefulWidget {
  final CQuestion q;
  final Future<void> Function() onDone;
  const _CheckinCard(this.q, {required this.onDone});
  @override
  State<_CheckinCard> createState() => _CheckinCardState();
}

class _CheckinCardState extends State<_CheckinCard> {
  bool busy = false;

  Future<void> _set(String o) async {
    setState(() => busy = true);
    try {
      await Community.I.setOutcome(widget.q.id, o);
      if (!mounted) return;
      showToast(
          context,
          switch (o) {
            'better' => 'آخیش! جواب درست برای بقیه هم پررنگ‌تر می‌شه.',
            'same' => 'ممنون که گفتی؛ سؤالت دوباره برای بقیه باز شد.',
            _ => 'نگران نباش؛ سؤالت دوباره باز شد تا بقیه هم کمک کنن.',
          });
      await widget.onDone();
    } on AccountError catch (e) {
      if (mounted) showToast(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(color: g.tint, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${widget.q.speciesFa.isEmpty ? 'گیاهت' : widget.q.speciesFa} چطوره؟',
            style: T.headline.copyWith(color: Colors.white)),
        const SizedBox(height: 4),
        Text('دو هفته از «حل شد» گذشته؛ بهتر شد؟ جوابت به بقیه کمک می‌کنه جواب درست رو پیدا کنن.',
            style: T.footnote.copyWith(color: Colors.white70, height: 1.8)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (k, label) in [('better', 'آره، بهتر شد'), ('same', 'فرقی نکرده'), ('worse', 'بدتر شده')])
            Pressable(
              label: label,
              scale: 0.94,
              onTap: busy ? null : () => _set(k),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: const ShapeDecoration(color: Colors.white, shape: StadiumBorder()),
                child: Text(label, style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
              ),
            ),
        ]),
      ]),
    );
  }
}

// ─────────────────────────── پرسش‌های پرتکرار ───────────────────────────

class _FaqList extends StatelessWidget {
  const _FaqList();
  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('جوابشون از راهنمای منبع‌دار بَرگا میاد (منابع ترویجی دانشگاه‌ها).', style: T.footnote.copyWith(color: g.muted)),
      const SizedBox(height: 10),
      for (var i = 0; i < faqs.length; i++)
        StaggerIn(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Pressable(
              label: faqs[i].q,
              scale: 0.98,
              haptic: false,
              onTap: () => openFaq(context, faqs[i].id),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20))),
                child: Row(children: [
                  Icon(Ph.chatQuestion, size: 20, color: g.tint),
                  const SizedBox(width: 10),
                  Expanded(child: Text(faqs[i].q, style: T.callout.copyWith(fontWeight: FontWeight.w700, height: 1.6))),
                  ForwardChevron(color: g.muted, size: 18),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }
}

class FaqScreen extends StatelessWidget {
  final String id;
  const FaqScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final f = faqs.where((x) => x.id == id).firstOrNull;
    final repo = App.I.diseases;
    final probs = [for (final p in f?.problems ?? const <String>[]) if (repo.byId(p) case final x?) x];
    final sources = <String, DxSource>{for (final p in probs) for (final s in p.sources) s.url: s};
    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(backgroundColor: g.ground, title: const Text('پرسش‌های پرتکرار', style: T.headline)),
      body: f == null
          ? const Center(child: StateMessage(Ph.question, 'پیدا نشد', ''))
          : ListView(padding: EdgeInsets.fromLTRB(20, 4, 20, 32 + MediaQuery.of(context).padding.bottom), children: [
              Text(f.q, style: T.title2),
              const SizedBox(height: 6),
              Text(
                probs.length > 1
                    ? 'معمولاً یکی از این ${fa(probs.length)} تاست. نشانه‌ها رو با گیاهت مقایسه کن:'
                    : 'دلیل رایجش اینه:',
                style: T.callout.copyWith(color: g.muted),
              ),
              const SizedBox(height: 12),
              for (final p in probs) Padding(padding: const EdgeInsets.only(bottom: 10), child: _FaqProblem(p)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Illus(Ill.magnifier, size: 44),
                    const SizedBox(width: 10),
                    Expanded(child: Text('هنوز مطمئن نیستی؟', style: T.headline.copyWith(color: g.ink))),
                  ]),
                  const SizedBox(height: 10),
                  SecondaryButton('با چند سؤال بررسیش کن', () => openDiagnose(context)),
                  const SizedBox(height: 8),
                  PrimaryButton('از باغچه‌دارها بپرس', () => openAskCommunity(context), icon: Ph.users),
                ]),
              ),
              const SizedBox(height: 16),
              const SectionTitle('منابع'),
              GroupedSection(rows: [
                for (final s in sources.values)
                  ListRow(title: s.title, onTap: () => openUrl(s.url), trailing: Icon(Ph.arrowSquareOut, size: 18, color: g.muted)),
              ]),
              const SizedBox(height: 10),
              Text('این راهنما جای کارشناس رو نمی‌گیره. هر سم یا کودی رو فقط طبق برچسب خودش مصرف کن.', style: T.caption.copyWith(color: g.muted)),
            ]),
    );
  }
}

class _FaqProblem extends StatelessWidget {
  final Problem p;
  const _FaqProblem(this.p);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(p.nameFa, style: T.headline)),
          Tag(p.kindFa, g.fill, g.muted),
        ]),
        const SizedBox(height: 6),
        Text(p.summary, style: T.footnote.copyWith(color: g.ink, height: 1.9)),
        if (p.signsFa.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('نشانه‌ها', style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
          for (final s in p.signsFa.take(3)) _Bullet(s),
        ],
        if (p.steps.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('چی‌کار کنم؟', style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
          for (final s in p.steps.take(3)) _Bullet(s),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: () => openProblem(context, p.id),
            child: Text('راهنمای کامل', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
          ),
        ),
      ]),
    );
  }
}

class _Bullet extends StatelessWidget {
  final String text;
  const _Bullet(this.text);
  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Container(width: 5, height: 5, decoration: BoxDecoration(color: G.leaf, shape: BoxShape.circle)),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: T.footnote.copyWith(color: g.ink, height: 1.8))),
      ]),
    );
  }
}
