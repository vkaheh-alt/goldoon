import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app.dart';
import '../data/db.dart';
import '../data/diseases.dart';
import '../data/extras.dart';
import '../data/watering.dart';
import '../doctor.dart';
import '../routes.dart';
import '../ui/leaf.dart';
import '../ui/theme.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import 'check_all.dart';
import '../ui/ph.dart';
import '../ui/illus.dart';

// ───────────── دو هفته‌ی اول ─────────────

/// کارت «دو هفته‌ی اول» در صفحه‌ی گیاه (فقط وقتی کاربر گفته تازه خریده و ۱۴ روز نگذشته)
class NewPlantCard extends StatefulWidget {
  final MyPlant m;
  const NewPlantCard(this.m, {super.key});
  @override
  State<NewPlantCard> createState() => _NewPlantCardState();
}

class _NewPlantCardState extends State<NewPlantCard> {
  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final st = App.I.extras.newPlant(widget.m.id);
    if (st == null) return const SizedBox.shrink();
    final (day, done) = st;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(28))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Illus(Ill.seedling, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('روز ${fa(day)} از ${fa(newPlantDays)}', style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
              Text('دو هفته‌ی اول', style: T.headline.copyWith(fontWeight: FontWeight.w900)),
            ]),
          ),
          SizedBox(
            width: 46,
            height: 46,
            child: Stack(alignment: Alignment.center, children: [
              CircularProgressIndicator(value: done.length / newPlantTasks.length, strokeWidth: 4, backgroundColor: g.fill, color: G.leaf),
              Text('${fa(done.length)}/${fa(newPlantTasks.length)}', style: T.caption.copyWith(fontWeight: FontWeight.w800, fontSize: 11)),
            ]),
          ),
        ]),
        const SizedBox(height: 6),
        for (var i = 0; i < newPlantTasks.length; i++)
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              HapticFeedback.selectionClick();
              App.I.extras.toggleNewTask(widget.m.id, i);
              setState(() {});
            },
            child: Semantics(
              checked: done.contains(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  AnimatedContainer(
                    duration: Motion.d(context, Motion.medium),
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done.contains(i) ? g.tint : Colors.transparent,
                      border: Border.all(color: done.contains(i) ? g.tint : const Color(0xFFCFCFCA), width: 2),
                    ),
                    child: done.contains(i) ? const Icon(Ph.check, size: 16, color: Colors.white) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(newPlantTasks[i].title,
                          style: T.callout.copyWith(
                              fontWeight: FontWeight.w700,
                              color: done.contains(i) ? g.muted : g.ink,
                              decoration: done.contains(i) ? TextDecoration.lineThrough : null)),
                      Text(newPlantTasks[i].when, style: T.caption.copyWith(color: G.faint, fontSize: 11)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.all(12),
          decoration: ShapeDecoration(color: const Color(0xFFF6F7F2), shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(16))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('چند برگ پایینی زرد شد؟ طبیعیه', style: T.footnote.copyWith(fontWeight: FontWeight.w800)),
            Text('خیلی از گیاه‌ها بعد از جابه‌جایی چند برگ پایینی‌شون رو می‌ریزن. برگ زرد رو از نزدیک ساقه ببر.',
                style: T.footnote.copyWith(color: const Color(0xFF4D4D49), height: 1.7)),
          ]),
        ),
        Row(children: [
          Expanded(child: Text('منبع: دانشگاه ایالتی واشنگتن، RHS', style: T.caption.copyWith(color: G.faint, fontSize: 11))),
          TextButton(
            onPressed: () {
              App.I.extras.endNewPlant(widget.m.id);
              App.I.touch();
            },
            child: Text('بستن', style: T.footnote.copyWith(color: g.muted)),
          ),
        ]),
      ]),
    );
  }
}

// ───────────── حالت سفر ─────────────

class TripScreen extends StatefulWidget {
  const TripScreen({super.key});
  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> {
  int days = 7;
  late final TextEditingController _msg = TextEditingController();
  bool edited = false;

  int get _leave => startOfDay(nowMs()) + dayMs; // از فردا

  @override
  void initState() {
    super.initState();
    _refreshMsg();
  }

  /// پیام همسایه با هر تغییر تعداد روز از نو ساخته می‌شود، مگر کاربر خودش ویرایشش کرده باشد
  void _refreshMsg() {
    if (edited) return;
    _msg.text = neighborMessage(leaveAt: _leave, days: days, items: tripPlan(App.I.myPlants, leaveAt: _leave, days: days));
  }

  void _setDays(int d) => setState(() {
        days = d;
        _refreshMsg();
      });

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  Future<void> _start(List<TripItem> plan) async {
    final app = App.I;
    // یادآورها تا روز برگشت ساکت: نوبت هر گیاه به روز برگشت می‌رود؛ روز برگشت «چک چند گیاه» باز می‌شود
    final back = _leave + days * dayMs;
    for (final m in app.myPlants) {
      if (m.snoozedUntil < back) await app.db.update(m.copyWith(snoozedUntil: back));
    }
    app.extras.setTrip(_leave, days);
    await app.reloadFromDisk();
    await app.scheduleReminders();
    if (_msg.text.trim().isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: _msg.text.trim()));
      await openUrl('sms:?body=${Uri.encodeComponent(_msg.text.trim())}');
    }
    if (!mounted) return;
    showToast(context, 'سفر بخیر! تا ${shortDateFa(back)} یادآوری نمی‌فرستیم.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final app = App.I;
    final plan = tripPlan(app.myPlants, leaveAt: _leave, days: days);
    final mid = plan.where((t) => t.action == TripAction.midTrip).toList();
    final before = plan.where((t) => t.action == TripAction.waterBefore).toList();
    final fine = plan.where((t) => t.action == TripAction.fine).toList();
    final summer = !isWinterMonth(DateTime.now().month);

    Widget row(TripItem t, String sub) => ListRow(
          title: t.plant.nickname,
          subtitle: sub,
          leading: PlantFigure(t.plant.speciesId, file: t.plant.photoPath, width: 44, height: 48, radius: BorderRadius.circular(14), shadow: false),
        );

    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(backgroundColor: g.ground, title: Text('حالت سفر', style: T.headline.copyWith(fontWeight: FontWeight.w800))),
      body: ListView(padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).padding.bottom), children: [
        Row(children: [
          const Expanded(child: TwoWeight('نیستی؟', 'چند روز', boldFirst: true, size: 28)),
          Illus(Ill.luggage, size: 72, float: true),
        ]),
        Text('برای هر گیاه می‌گم قبل از رفتن چی کار کنی.', style: T.callout.copyWith(color: g.muted)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(26))),
          child: Column(children: [
            Row(children: [
              _round(Ph.minus, days > 1 ? () => _setDays(days - 1) : null),
              Expanded(
                child: Column(children: [
                  Text(fa(days), style: T.number.copyWith(fontSize: 46, height: 1.15)),
                  Text('روز', style: T.caption.copyWith(color: g.muted)),
                ]),
              ),
              _round(Ph.plus, days < 60 ? () => _setDays(days + 1) : null),
            ]),
            const SizedBox(height: 8),
            Text('می‌رم ${shortDateFa(_leave)} · برمی‌گردم ${shortDateFa(_leave + days * dayMs)}',
                style: T.footnote.copyWith(color: g.muted)),
          ]),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _stat('${fa(fine.length + before.length)}', 'گیاه مشکلی ندارن', g.tint)),
          const SizedBox(width: 10),
          Expanded(child: _stat(fa(mid.length), 'وسط سفر آب لازم دارن', mid.isEmpty ? g.muted : G.water)),
        ]),
        if (summer || days > 30) ...[
          const SizedBox(height: 10),
          BannerBox(
            days > 30
                ? 'سفر طولانیه؛ برای همه‌ی گیاه‌ها بهتره یکی بهشون سر بزنه.'
                : 'تابستون خاک گلدون‌ها زودتر خشک می‌شه؛ گلدون‌ها رو از پنجره‌ی آفتابی دور کن (RHS).',
            Ph.sunFill,
            BannerKind.warning,
          ),
        ] else ...[
          const SizedBox(height: 10),
          BannerBox('زمستون اگه خونه خنک بمونه، خیلی از گیاه‌ها یکی دو هفته بی‌آب دووم میارن (RHS).', Ph.snowflake,
              BannerKind.neutral),
        ],
        if (app.myPlants.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 30),
            child: StateMessage(Ph.plant, 'هنوز گیاهی نداری', 'اول گیاه‌هات رو اضافه کن.'),
          ),
        if (mid.isNotEmpty) ...[
          const SizedBox(height: 18),
          const SectionTitle('وسط سفر آب لازم دارن'),
          const SizedBox(height: 6),
          GroupedSection(dividerInset: 72, rows: [
            for (final t in mid) row(t, '${shortDateFa(t.waterOn ?? _leave)} نوبتشه · همسایه یا فتیله'),
          ]),
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _wickHelp(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Text('فتیله چطوری کار می‌کنه؟', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
        if (before.isNotEmpty) ...[
          const SizedBox(height: 14),
          const SectionTitle('قبل رفتن آب بده'),
          const SizedBox(height: 6),
          GroupedSection(dividerInset: 72, rows: [for (final t in before) row(t, 'نوبتش نزدیکه؛ یه آب کامل بده')]),
        ],
        if (fine.isNotEmpty) ...[
          const SizedBox(height: 14),
          const SectionTitle('مشکلی ندارن'),
          const SizedBox(height: 6),
          GroupedSection(dividerInset: 72, rows: [for (final t in fine) row(t, 'نوبت بعد: ${shortDateFa(t.plant.nextWaterAt)}')]),
        ],
        if (mid.isNotEmpty) ...[
          const SizedBox(height: 18),
          const SectionTitle('پیام برای همسایه'),
          const SizedBox(height: 6),
          TextField(
            controller: _msg,
            maxLines: 5,
            minLines: 3,
            onChanged: (_) => edited = true,
            style: T.callout,
            decoration: InputDecoration(
              filled: true,
              fillColor: g.card,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
            ),
          ),
        ],
        const SizedBox(height: 18),
        PrimaryButton(mid.isNotEmpty ? 'روشن کن و پیام رو بفرست' : 'حالت سفر رو روشن کن', app.myPlants.isEmpty ? null : () => _start(plan),
            icon: Ph.suitcaseRolling),
        const SizedBox(height: 6),
        Text('تا روز برگشت یادآوری نمی‌فرستیم؛ روز برگشت، چک خاک گیاه‌ها رو پیشنهاد می‌دیم.',
            textAlign: TextAlign.center, style: T.caption.copyWith(color: g.muted)),
      ]),
    );
  }

  Widget _round(IconData icon, VoidCallback? onTap) {
    final g = G.of(context);
    return Pressable(
      onTap: onTap,
      scale: 0.9,
      label: icon == Ph.plus ? 'یک روز بیشتر' : 'یک روز کمتر',
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(color: onTap == null ? g.fill : g.ink, shape: BoxShape.circle),
        child: Icon(icon, color: onTap == null ? g.muted : Colors.white),
      ),
    );
  }

  Widget _stat(String n, String label, Color c) {
    final g = G.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AnimatedSwitcher(
          duration: Motion.d(context, Motion.fast),
          child: Text(n, key: ValueKey(n), style: T.number.copyWith(fontSize: 30, color: c, height: 1.2)),
        ),
        Text(label, style: T.caption.copyWith(color: g.muted)),
      ]),
    );
  }

  void _wickHelp(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('آبیاری با فتیله', style: T.title2),
              const SizedBox(height: 8),
              for (final s in const [
                'یه ظرف آب رو بالاتر یا کنار گلدون بذار.',
                'یه سر نخ یا فتیله‌ی پنبه‌ای رو توی آب بذار و سر دیگه‌ش رو چند سانت توی خاک گلدون فرو کن.',
                'آب کم‌کم از فتیله به خاک می‌رسه. چند روز قبل از سفر امتحانش کن.',
                'گلدون‌ها رو از پنجره‌ی آفتابی دور کن تا خاک دیرتر خشک بشه.',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Padding(padding: EdgeInsets.only(top: 8), child: Icon(Ph.circleFill, size: 7, color: G.leaf)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s, style: T.callout)),
                  ]),
                ),
              Text('منبع: RHS، دانشگاه ایالتی واشنگتن', style: T.caption.copyWith(color: G.faint)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// برگشت از سفر: یادآورها دوباره روشن و چک خاک گیاه‌هایی که نوبتشان است
Future<void> endTrip(BuildContext context) async {
  final app = App.I;
  for (final m in app.myPlants) {
    if (m.snoozedUntil > 0) await app.db.update(m.copyWith(snoozedUntil: 0));
  }
  app.extras.clearTrip();
  await app.reloadFromDisk();
  await app.scheduleReminders();
  if (!context.mounted) return;
  if (app.myPlants.any((m) => m.isDueToday)) {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CheckAllScreen()));
  } else {
    showToast(context, 'خوش برگشتی! امروز گیاهی نوبتش نیست.');
  }
}

// ───────────── قلمه ─────────────

class PropagateScreen extends StatelessWidget {
  final String speciesId;
  final String? parentName;
  const PropagateScreen({super.key, required this.speciesId, this.parentName});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final app = App.I;
    final p = app.plants.byId(speciesId);
    if (p == null || p.propagationFa == null) return Scaffold(appBar: AppBar());
    final stem = isStemCutting(p);
    final offSeason = summerOnly(p) && !isSummerMonth(DateTime.now().month);
    final name = parentName ?? p.nameFa;
    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(backgroundColor: g.ground, title: Text(stem ? 'قلمه‌ی ساقه' : 'تکثیر', style: T.headline.copyWith(fontWeight: FontWeight.w800))),
      body: ListView(padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).padding.bottom), children: [
        Row(children: [
          SizedBox(width: 80, height: 96, child: PlantFigure(p.id, radius: BorderRadius.circular(18))),
          const SizedBox(width: 14),
          Expanded(child: TwoWeight('رو تکثیر کن', name, boldFirst: true, size: 26)),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
          child: Row(children: [
            Icon(Ph.scissors, color: g.tint),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('روش‌های منبع‌دار', style: T.caption.copyWith(color: g.muted)),
                Text(p.propagationFa!, style: T.callout.copyWith(fontWeight: FontWeight.w700)),
              ]),
            ),
          ]),
        ),
        if (offSeason) ...[
          const SizedBox(height: 10),
          BannerBox('منبع قلمه‌ی ${p.nameFa} رو برای تابستون می‌گه؛ می‌تونم یادت بندازم.', Ph.sunFill, BannerKind.warning),
        ],
        const SizedBox(height: 16),
        if (stem) ...[
          for (var i = 0; i < stemCuttingSteps.length; i++)
            StaggerIn(
              index: i,
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20))),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: g.mint, shape: BoxShape.circle),
                    child: Text(fa(i + 1), style: T.footnote.copyWith(fontWeight: FontWeight.w900, color: g.tint)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(stemCuttingSteps[i].$1, style: T.callout.copyWith(fontWeight: FontWeight.w800)),
                      Text(stemCuttingSteps[i].$2, style: T.footnote.copyWith(color: g.muted, height: 1.7)),
                    ]),
                  ),
                ]),
              ),
            ),
          Text('منبع: دانشگاه ایالتی آیووا · روش برای این گیاه: NC State Extension', style: T.caption.copyWith(color: G.faint)),
        ] else
          Text('برای ${p.propagationFa} راهنمای قدم‌به‌قدم هنوز اضافه نشده؛ از منبع‌های صفحه‌ی گیاه کمک بگیر.',
              style: T.footnote.copyWith(color: g.muted, height: 1.8)),
        const SizedBox(height: 18),
        PrimaryButton('قلمه زدم؛ پیگیری کن', () {
          app.extras.addCutting(p.id, name);
          app.touch();
          showToast(context, 'هر هفته یه بار می‌پرسم ریشه داده یا نه');
          Navigator.of(context).pop();
        }, icon: Ph.leafFill),
        if (offSeason) ...[
          const SizedBox(height: 8),
          SecondaryButton('تابستون یادم بنداز', () {
            final l = [...app.extras.propReminders];
            if (!l.contains(p.id)) l.add(p.id);
            app.extras.propReminders = l;
            showToast(context, 'تابستون توی صفحه‌ی امروز یادت می‌ندازم');
            Navigator.of(context).pop();
          }, icon: Ph.alarm),
        ],
      ]),
    );
  }
}

/// بخش «قلمه‌ها» در گیاه‌های من: هر هفته یه بار می‌پرسد ریشه داده یا نه
class CuttingsSection extends StatelessWidget {
  const CuttingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final list = App.I.extras.cuttings;
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 8),
      Row(children: [Illus(Ill.scissors, size: 30), const SizedBox(width: 8), const Expanded(child: SectionTitle('قلمه‌ها'))]),
      const SizedBox(height: 8),
      for (final c in list) _CuttingCard(c),
    ]);
  }
}

class _CuttingCard extends StatelessWidget {
  final Cutting c;
  const _CuttingCard(this.c);

  Future<void> _answer(BuildContext context, int a) async {
    final app = App.I;
    final p = app.plants.byId(c.speciesId);
    switch (a) {
      case 0: // ریشه داد ← کاشت و اضافه به گیاه‌های من
        app.extras.removeCutting(c.id);
        if (p != null) {
          final base = MyPlant(
            speciesId: p.id,
            nickname: 'بچه‌ی ${c.parentName}',
            room: 'پذیرایی',
            createdAt: nowMs(),
            waterEveryDays: p.suggestedInterval(),
            lastWateredAt: nowMs(),
          );
          await app.addPlant(app.withPersonalDays(base, factor: 1.0));
        }
        if (context.mounted) showToast(context, 'عالیه! «بچه‌ی ${c.parentName}» به گیاه‌های من اضافه شد');
      case 1:
        app.extras.answeredCutting(c.id);
        if (context.mounted) showToast(context, 'طبیعیه؛ هفته‌ی بعد می‌پرسم. خاکش رو نم نگه دار، ولی خیس نه.');
      default:
        app.extras.removeCutting(c.id);
        if (context.mounted) showToast(context, 'پیش میاد. اگه گیاه اصلی سالمه، می‌تونی یه قلمه‌ی دیگه بزنی.');
    }
    app.touch();
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final weeks = (c.days / 7).floor();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          SizedBox(width: 48, height: 52, child: PlantFigure(c.speciesId, radius: BorderRadius.circular(14), shadow: false)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('قلمه‌ی ${c.parentName}', style: T.callout.copyWith(fontWeight: FontWeight.w800)),
              Text('${fa(c.days)} روز پیش زدی · معمولاً ۳ تا ۶ هفته طول می‌کشه', style: T.caption.copyWith(color: g.muted)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        // پیشرفت تا هفته‌ی ۶
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: (c.days / 42).clamp(0, 1).toDouble(), minHeight: 8, backgroundColor: g.fill, color: G.leaf),
        ),
        const SizedBox(height: 4),
        Row(children: [
          Text('کاشت', style: T.caption.copyWith(color: G.faint, fontSize: 10)),
          const Spacer(),
          Text('هفته‌ی ${fa(weeks)}', style: T.caption.copyWith(color: g.tint, fontSize: 10, fontWeight: FontWeight.w800)),
          const Spacer(),
          Text('هفته‌ی ۶', style: T.caption.copyWith(color: G.faint, fontSize: 10)),
        ]),
        if (c.askDue) ...[
          const SizedBox(height: 10),
          Text('ریشه داده؟', style: T.headline.copyWith(fontWeight: FontWeight.w800)),
          Text('آروم از خاک درش بیار و نگاه کن. ریشه که حدود ۲ سانت شده باشه، وقت کاشتنه.',
              style: T.footnote.copyWith(color: g.muted, height: 1.7)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            RowCapsule('آره، ریشه داده', () => _answer(context, 0)),
            RowCapsule('هنوز نه', () => _answer(context, 1)),
            RowCapsule('سیاه شد یا پوسید', () => _answer(context, 2)),
          ]),
        ],
      ]),
    );
  }
}

// ───────────── «چشه؟» با متن آزاد ─────────────

class AskScreen extends StatefulWidget {
  final int? myPlantId;
  const AskScreen({super.key, this.myPlantId});
  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> {
  final _text = TextEditingController();
  final removed = <String>{};
  bool asked = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _add(String s) {
    final t = _text.text.trim();
    _text.text = t.isEmpty ? s : '$t، $s';
    _text.selection = TextSelection.collapsed(offset: _text.text.length);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final app = App.I;
    final m = widget.myPlantId == null ? null : app.myPlant(widget.myPlantId!);
    final p = m == null ? null : app.plants.byId(m.speciesId);
    final text = _text.text.trim();
    final found = signsFromText(text)..removeAll(removed);
    final matches = asked ? app.diseases.diagnose(found).take(3).toList() : const <DxMatch>[];
    final eaten = mentionsEating(text);
    String signFa(String id) {
      for (final s in [...app.diseases.signs, ...app.diseases.conditions]) {
        if (s.id == id) return s.fa;
      }
      return id;
    }

    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(backgroundColor: g.ground, title: Text('گیاهم چشه؟', style: T.headline.copyWith(fontWeight: FontWeight.w800))),
      body: ListView(padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).padding.bottom), children: [
        Row(children: [
          Illus(asked && matches.isNotEmpty ? Ill.magnifier : Ill.stethoscope, size: 70),
          const SizedBox(width: 12),
          const Expanded(child: TwoWeight('بنویس', 'چی شده؟', boldFirst: true, size: 26)),
        ]),
        Text('همون‌طور که به یه دوست می‌گی. هر چی دقیق‌تر، بهتر.', style: T.callout.copyWith(color: g.muted)),
        if (m != null) ...[
          const SizedBox(height: 10),
          Row(children: [
            PlantFigure(m.speciesId, file: m.photoPath, width: 36, height: 40, radius: BorderRadius.circular(10), shadow: false),
            const SizedBox(width: 8),
            Text('${m.nickname} · ${m.room}', style: T.footnote.copyWith(fontWeight: FontWeight.w700)),
          ]),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _text,
          minLines: 3,
          maxLines: 6,
          onChanged: (_) => setState(() => asked = false),
          style: T.callout,
          decoration: InputDecoration(
            hintText: 'مثلاً: نوک برگاش قهوه‌ای و خشک شده، از وقتی بخاری رو روشن کردیم',
            hintStyle: T.callout.copyWith(color: G.faint),
            filled: true,
            fillColor: g.card,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final h in const ['+ کجای گیاه؟ (برگ، ساقه، خاک)', '+ از کی شروع شد؟', '+ چیزی عوض شده؟ (جا، آب، بخاری)'])
            ActionChip(
              label: Text(h, style: T.caption),
              backgroundColor: g.card,
              side: BorderSide.none,
              shape: const StadiumBorder(),
              onPressed: () => _add(h.substring(2).split(' (').first),
            ),
        ]),
        if (eaten) ...[
          const SizedBox(height: 12),
          BannerBox(
            p == null
                ? 'اگه حیوون یا بچه گیاهی رو خورده، همین الان با دامپزشک یا پزشک تماس بگیر.'
                : '${p.nameFa}: ${p.toxicityFa}. اگه حیوون یا بچه خورده، همین الان با دامپزشک یا پزشک تماس بگیر.',
            Ph.warning,
            BannerKind.danger,
          ),
        ],
        const SizedBox(height: 14),
        PrimaryButton('بگو چشه', text.length < 4 ? null : () {
          FocusScope.of(context).unfocus();
          setState(() => asked = true);
        }, icon: Ph.magnifyingGlass),
        if (asked) ...[
          const SizedBox(height: 18),
          if (found.isNotEmpty) ...[
            Text('از حرفت فهمیدم', style: T.overline.copyWith(color: g.muted)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final s in found)
                InputChip(
                  label: Text(signFa(s), style: T.caption),
                  backgroundColor: g.card,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  deleteIconColor: g.muted,
                  onDeleted: () => setState(() => removed.add(s)),
                ),
            ]),
            const SizedBox(height: 14),
          ],
          if (matches.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('از متنت مطمئن نشدم', style: T.headline.copyWith(fontWeight: FontWeight.w800)),
                Text('چند سؤال کوتاه جواب بده یا عکس بگیر تا دقیق‌تر بگم.', style: T.footnote.copyWith(color: g.muted)),
                const SizedBox(height: 10),
                SecondaryButton('تشخیص با چند سؤال', () => openDiagnose(context, myPlantId: widget.myPlantId), icon: Ph.listChecks),
              ]),
            )
          else ...[
            Text(matches.first.likelihoodFa == 'خیلی محتمل' ? 'به احتمال زیاد' : 'احتمالاً',
                style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w800)),
            Text(matches.first.problem.nameFa, style: T.title2.copyWith(fontWeight: FontWeight.w900)),
            Text(matches.first.problem.summary, style: T.callout.copyWith(color: g.muted, height: 1.8)),
            const SizedBox(height: 12),
            Text('احتمال‌ها · روی هر کدوم بزن تا درمانش رو ببینی', style: T.overline.copyWith(color: g.muted)),
            const SizedBox(height: 6),
            GroupedSection(dividerInset: 16, rows: [
              for (final x in matches)
                ListRow(title: x.problem.nameFa, value: x.likelihoodFa, valueColor: g.tint, onTap: () => openProblem(context, x.problem.id)),
            ]),
            const SizedBox(height: 10),
            Text('این یه حدسه، نه تشخیص قطعی. درمان‌ها از منابع داخل اپ میان.', style: T.caption.copyWith(color: G.faint)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: SecondaryButton('چند سؤال دقیق‌تر', () => openDiagnose(context, myPlantId: widget.myPlantId))),
              if (DoctorService.available) ...[
                const SizedBox(width: 8),
                Expanded(child: SecondaryButton('از گیاه‌پزشک بپرس', () => openDoctor(context, myPlantId: widget.myPlantId))),
              ],
            ]),
          ],
        ],
      ]),
    );
  }
}
