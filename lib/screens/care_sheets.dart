import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' show getDatabasesPath;

import '../data/app.dart';
import '../data/db.dart';
import '../data/plant.dart';
import '../data/season_tips.dart';
import '../data/watering.dart';
import '../ui/theme.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';

/// اتاق‌های پیش‌فرض (همان فهرست صفحه‌ی اضافه کردن)
const defaultRooms = ['پذیرایی', 'آشپزخانه', 'اتاق خواب', 'حمام', 'بالکن', 'محل کار'];

// ───────────── ورودی‌های مشترک ─────────────

/// دکمه‌ی «آب دادم» روی کارت‌هایی که نوبتشان است: اگر «اول خاک رو بپرس» روشن باشد برگه‌ی چک خاک،
/// وگرنه همان آب دادن فوری با «برگرداندن».
Future<void> waterTap(BuildContext context, MyPlant m) async {
  if (App.I.prefs.askSoil) return showSoilSheet(context, m);
  HapticFeedback.mediumImpact();
  final u = await App.I.water(m);
  if (!context.mounted) return;
  final now = App.I.myPlant(m.id) ?? m;
  showToast(context, 'آب دادی! نوبت بعد: ${fa(now.interval)} روز دیگه',
      action: 'برگرداندن', onAction: () => App.I.undo(u), bottom: 84);
}

/// برگه‌ی پایین با ظاهر یکسان (دستگیره، پس‌زمینه‌ی کارت، راست‌چین)
Future<T?> _sheet<T>(BuildContext context, Widget Function(BuildContext c, StateSetter set) build) {
  final g = G.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: g.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (c) => Directionality(
      textDirection: TextDirection.rtl,
      child: StatefulBuilder(
        builder: (c, set) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.of(c).viewInsets.bottom),
            child: SingleChildScrollView(child: build(c, set)),
          ),
        ),
      ),
    ),
  );
}

// ───────────── خاک رو لمس کن ─────────────

/// متن سؤال بر اساس نوع آبیاری گیاه (از داده)
({String q, String dry, String damp, String wet}) soilCopy(Plant? p) => switch (p?.waterClass) {
      'TOP_DRY' => (q: 'چند سانت بالای خاک خشک شده؟', dry: 'آره، خشکه — آب دادم', damp: 'کمی نمه', wet: 'خیسه'),
      'MOSTLY_DRY' => (q: 'بیشتر خاکش خشک شده؟', dry: 'آره، خشکه — آب دادم', damp: 'کمی نمه', wet: 'خیسه'),
      'MOIST' => (q: 'سطح خاک داره خشک می‌شه؟', dry: 'آره، سطحش خشکه — آب دادم', damp: 'هنوز نمه', wet: 'خیسه'),
      _ => (q: 'خاکش چطوره؟', dry: 'خشکه — آب دادم', damp: 'کمی نمه', wet: 'خیسه'),
    };

String soilHint(Plant? p) {
  const finger = 'انگشتت رو حدود ۵ سانت توی خاک فرو کن.';
  return p == null ? finger : '$finger ${p.waterRuleFa}';
}

/// پیام بعد از جواب؛ اگر فاصله عوض شده باشد صریح می‌گوید چه چیزی یاد گرفته شد.
String soilMessage(SoilResult r) {
  final change = r.changed ? 'فاصله‌ی آبیاری از ${fa(r.before)} به ${fa(r.after)} روز رسید.' : '';
  if (r.watered) {
    return r.changed ? 'آب دادی! خاکش زودتر خشک شد؛ $change' : 'آب دادی! نوبت بعد: ${fa(r.after)} روز دیگه';
  }
  final again = r.askAgainInDays == 1 ? 'فردا' : '${fa(r.askAgainInDays)} روز دیگه';
  return '$again دوباره می‌پرسم. $change'.trim();
}

Future<void> showSoilSheet(BuildContext context, MyPlant m) async {
  final soil = await _sheet<Soil>(
    context,
    (c, set) => SoilPanel(m: m, onConfirm: (v) => Navigator.pop(c, v), onLater: () => Navigator.pop(c)),
  );
  if (soil == null || !context.mounted) return;
  final (u, r) = await App.I.soilCheck(m, soil);
  if (!context.mounted) return;
  showToast(context, soilMessage(r), action: 'برگرداندن', onAction: () => App.I.undo(u), bottom: 84);
}

/// بخش اصلی «خاک رو لمس کن» (در برگه و در چک پشت سر هم):
/// گیاه، تیتر، کلمه‌ی درشت رنگی، لغزنده‌ی سه‌قسمتی، پیش‌نمایش آنچه یاد گرفته می‌شود، دکمه‌ی تأیید.
class SoilPanel extends StatefulWidget {
  final MyPlant m;
  final ValueChanged<Soil> onConfirm;
  final VoidCallback? onLater;
  final String laterText;
  final bool showFigure;
  const SoilPanel({super.key, required this.m, required this.onConfirm, this.onLater, this.laterText = 'بعداً', this.showFigure = true});

  @override
  State<SoilPanel> createState() => _SoilPanelState();
}

class _SoilPanelState extends State<SoilPanel> {
  Soil? s;
  bool pouring = false;

  Future<void> _confirm() async {
    final v = s;
    if (v == null || pouring) return;
    if (v == Soil.dry) {
      HapticFeedback.mediumImpact();
      if (!Motion.reduced(context)) {
        setState(() => pouring = true);
        await Future<void>.delayed(const Duration(milliseconds: 950));
        if (!mounted) return;
      }
    } else {
      HapticFeedback.lightImpact();
    }
    widget.onConfirm(v);
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final m = widget.m;
    final plant = App.I.plants.byId(m.speciesId);
    final copy = soilCopy(plant);
    final wc = plant?.waterClass ?? 'CUSTOM';
    final cur = s;
    final word = switch (cur) { Soil.dry => 'خشکه', Soil.damp => copy.damp, Soil.wet => copy.wet, null => 'چطوره؟' };
    var after = '';
    var learn = 'لغزنده رو بکش یا روی یکی از سه حالت بزن.';
    if (cur != null) {
      final r = App.I.previewSoil(m, cur);
      final change = r.changed ? 'فاصله‌ی آبیاری از ${fa(r.before)} به ${fa(r.after)} روز می‌رسه.' : '';
      if (cur == Soil.dry) {
        after = 'نوبت بعد: ${fa(r.after)} روز';
        learn = r.changed
            ? 'زودتر از موعد خشک شده؛ $change حالا آب بده تا از ته گلدون بیرون بیاد.'
            : 'وقتشه. آب بده تا از ته گلدون بیرون بیاد؛ بعد آب زیرگلدونی رو خالی کن.';
      } else {
        final again = _daysFa(askAgainDays(wc, cur));
        after = '$again می‌پرسم';
        learn = 'هنوز زوده، آب نده. ${change.isEmpty ? '' : '$change '}$again دوباره می‌پرسم.';
      }
    }
    final cta = pouring ? 'آب خورد' : cur == Soil.dry ? 'آب دادم' : cur == null ? 'یه حالت رو انتخاب کن' : 'باشه، بعداً بپرس';
    final ctaColor = cur == Soil.dry ? G.water : g.tint;
    final base = T.thin.copyWith(fontSize: 24, color: g.ink, height: 1.4);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      if (widget.showFigure)
        SizedBox(
          height: 150,
          child: Stack(alignment: Alignment.bottomCenter, clipBehavior: Clip.none, children: [
            AnimatedScale(
              scale: pouring ? 1.05 : 1,
              duration: Motion.d(context, Motion.slow),
              curve: Motion.spring,
              child: SizedBox(width: 130, height: 150, child: PlantFigure(m.speciesId, file: m.photoPath, radius: BorderRadius.circular(24))),
            ),
            Positioned(top: -6, child: DropsRain(active: pouring, width: 120, height: 130)),
          ]),
        ),
      if (widget.showFigure) const SizedBox(height: 12),
      Text.rich(
        TextSpan(style: base, children: [
          const TextSpan(text: 'خاک '),
          TextSpan(text: m.nickname, style: base.copyWith(fontWeight: FontWeight.w800)),
          const TextSpan(text: ' رو لمس کن'),
        ]),
      ),
      const SizedBox(height: 2),
      Text('${copy.q} ${soilHint(plant)}', style: T.footnote.copyWith(color: g.muted, height: 1.8)),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: () => showHowToCheck(context),
          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(44, 40)),
          child: Text('چطوری چک کنم؟', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
        ),
      ),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: AnimatedSwitcher(
            duration: Motion.d(context, Motion.medium),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a), child: c),
            ),
            layoutBuilder: (cur, prev) => Stack(alignment: AlignmentDirectional.centerStart, children: [...prev, if (cur != null) cur]),
            child: Text(pouring ? 'آب خورد' : word,
                key: ValueKey('$word$pouring'),
                style: T.number.copyWith(fontSize: 46, height: 1.2, color: pouring ? G.water : SoilSlider.colorOf(cur))),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(after, style: T.footnote.copyWith(color: g.muted, fontWeight: FontWeight.w700)),
        ),
      ]),
      const SizedBox(height: 10),
      SoilSlider(
        value: cur,
        labels: [copy.wet, copy.damp, 'خشکه'],
        onChanged: pouring ? (_) {} : (v) => setState(() => s = v),
      ),
      const SizedBox(height: 10),
      AnimatedSize(
        duration: Motion.d(context, Motion.medium),
        curve: Motion.out,
        alignment: Alignment.topCenter,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: const Color(0xFFF6F7F2), borderRadius: BorderRadius.circular(16)),
          child: Text(learn, style: T.footnote.copyWith(color: const Color(0xFF4D4D49), height: 1.8)),
        ),
      ),
      const SizedBox(height: 14),
      Tactile(
        onTap: cur == null ? null : _confirm,
        width: double.infinity,
        face: ctaColor,
        haptic: TapFeel.light,
        label: cta,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (cur == Soil.dry) ...[const Icon(Icons.water_drop_rounded, size: 20, color: Colors.white), const SizedBox(width: 8)],
          Text(cta, style: T.headline.copyWith(color: cur == null ? g.muted : Colors.white, fontWeight: FontWeight.w700, height: 1.2)),
        ]),
      ),
      if (widget.onLater != null)
        TextButton(onPressed: pouring ? null : widget.onLater, child: Text(widget.laterText, style: T.callout.copyWith(color: g.muted))),
    ]);
  }
}

String _daysFa(int d) => d == 1 ? 'فردا' : '${fa(d)} روز دیگه';

Future<void> showHowToCheck(BuildContext context) {
  final g = G.of(context);
  return _sheet<void>(
    context,
    (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      const Text('چطوری بفهمم آب می‌خواد؟', style: T.title2),
      const SizedBox(height: 10),
      for (final s in const [
        'انگشتت رو حدود ۵ سانت توی خاک فرو کن. اگه اون‌جا خشک بود، احتمالاً آب می‌خواد.',
        'گلدون رو بلند کن: گلدونی که خاکش خشکه به‌طور محسوسی سبک‌تره.',
        'پژمردگی همیشه یعنی تشنگی نیست؛ آب زیاد هم گیاه رو پژمرده می‌کنه. اول خاک رو چک کن.',
        'کاکتوس و ساکولنت خیلی کمتر آب می‌خوان.',
        'بعد از آب دادن، آب ته زیرگلدونی رو خالی کن.',
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 9), child: Icon(Icons.circle, size: 7, color: g.tint)),
            const SizedBox(width: 10),
            Expanded(child: Text(s, style: T.callout)),
          ]),
        ),
      const SizedBox(height: 4),
      InkWell(
        onTap: () => openUrl('https://extension.umd.edu/resource/watering-indoor-plants'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('منبع: University of Maryland Extension', style: T.footnote.copyWith(color: g.tint)),
        ),
      ),
    ]),
  );
}

class SoilChoice extends StatelessWidget {
  final String title, sub;
  final VoidCallback onTap;
  const SoilChoice(this.title, this.sub, this.onTap, {super.key});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Tactile(
      onTap: onTap,
      height: 76,
      radius: BorderRadius.circular(22),
      width: double.infinity,
      face: const Color(0xFFF1F1EE),
      glow: false,
      label: title,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.headline.copyWith(height: 1.3, fontWeight: FontWeight.w800)),
          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.caption.copyWith(color: g.muted)),
        ]),
      ),
    );
  }
}

// ───────────── کی آب دادی؟ ─────────────

/// روز انتخابی (۰ = امروز). آینده و قبل از اضافه شدن گیاه قابل انتخاب نیست.
Future<int?> pickPastDay(BuildContext context, {required int earliest, required String title, required String cta, int initial = 0}) {
  final g = G.of(context);
  final maxBack = ((startOfDay(nowMs()) - startOfDay(earliest)) / dayMs).round().clamp(0, 365);
  var day = initial.clamp(0, maxBack);
  String label(int d) => switch (d) { 0 => 'امروز', 1 => 'دیروز', 2 => 'پریروز', _ => '${fa(d)} روز پیش' };
  return _sheet<int>(
    context,
    (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(title, style: T.title2),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var d = 0; d <= maxBack && d <= 4; d++)
          ChoiceChip(
            label: Text(label(d)),
            selected: day == d,
            onSelected: (_) => set(() => day = d),
            materialTapTargetSize: MaterialTapTargetSize.padded,
          ),
      ]),
      if (maxBack > 4) ...[
        const SizedBox(height: 14),
        Row(children: [
          Text('یا', style: T.callout.copyWith(color: g.muted)),
          const Spacer(),
          IconButton.filledTonal(
              tooltip: 'یک روز جلوتر', onPressed: day > 0 ? () => set(() => day--) : null, icon: const Icon(Icons.remove_rounded)),
          SizedBox(width: 110, child: Text(label(day), style: T.headline, textAlign: TextAlign.center)),
          IconButton.filledTonal(
              tooltip: 'یک روز عقب‌تر', onPressed: day < maxBack ? () => set(() => day++) : null, icon: const Icon(Icons.add_rounded)),
        ]),
      ],
      const SizedBox(height: 4),
      Text(shortDateFa(startOfDay(nowMs()) - day * dayMs), style: T.footnote.copyWith(color: g.muted), textAlign: TextAlign.center),
      const SizedBox(height: 14),
      PrimaryButton('$cta · ${label(day)}', () => Navigator.pop(c, day)),
    ]),
  );
}

/// زمان یک روز گذشته: امروز = همین الان؛ روزهای قبل = ظهرِ آن روز
int pastDayToMs(int day) => day == 0 ? nowMs() : startOfDay(nowMs()) - day * dayMs + 12 * 60 * 60 * 1000;

Future<void> showWhenSheet(BuildContext context, MyPlant m) async {
  final day = await pickPastDay(context, earliest: m.createdAt, title: 'کی آب دادی؟', cta: 'ثبت');
  if (day == null || !context.mounted) return;
  HapticFeedback.mediumImpact();
  final u = await App.I.water(m, at: pastDayToMs(day));
  if (!context.mounted) return;
  final now = App.I.myPlant(m.id) ?? m;
  showToast(context, 'ثبت شد. نوبت بعد: ${relativeDayFa(now.nextWaterAt)}',
      action: 'برگرداندن', onAction: () => App.I.undo(u), bottom: 84);
}

// ───────────── ردیف تاریخچه ─────────────

String logTitle(CareLog l) => switch (l.type) {
      'WATER' => 'آب داده شد',
      'LUX' => 'نور سنجیده شد: ${fa(l.value ?? 0)} لوکس',
      'SNOOZE' => 'به فردا موکول شد',
      'STILL_WET' => 'خاک هنوز خیس بود',
      'SOIL' => switch ((l.value ?? 0).round()) { 0 => 'خاک چک شد: خشک', 1 => 'خاک چک شد: کمی نم', _ => 'خاک چک شد: خیس' },
      _ => l.type,
    };

Future<void> showLogSheet(BuildContext context, MyPlant m, CareLog l) async {
  final g = G.of(context);
  final action = await _sheet<String>(
    context,
    (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(logTitle(l), style: T.title2),
      Text('${relativeDayFa(l.at)} · ${shortDateFa(l.at)}', style: T.callout.copyWith(color: g.muted)),
      const SizedBox(height: 16),
      if (l.type == 'WATER') ...[
        SecondaryButton('روزش رو عوض کن', () => Navigator.pop(c, 'move'), icon: Icons.event_rounded),
        const SizedBox(height: 12),
      ],
      Tactile(
        onTap: () => Navigator.pop(c, 'delete'),
        height: 54,
        lip: 4,
        radius: BorderRadius.circular(18),
        width: double.infinity,
        face: G.light.dangerBg,
        glow: false,
        label: 'حذف این ثبت',
        child: Text('حذف این ثبت', style: T.headline.copyWith(color: g.dangerFg, height: 1.2, fontWeight: FontWeight.w800)),
      ),
    ]),
  );
  if (action == null || !context.mounted) return;
  if (action == 'delete') {
    await App.I.deleteLog(m, l);
    if (context.mounted) showToast(context, 'ثبت حذف شد', bottom: 84);
  } else if (action == 'move') {
    final back = ((startOfDay(nowMs()) - startOfDay(l.at)) / dayMs).round();
    final day = await pickPastDay(context, earliest: m.createdAt, title: 'کی آب دادی؟', cta: 'ذخیره', initial: back);
    if (day == null || !context.mounted) return;
    await App.I.moveWaterLog(m, l, pastDayToMs(day));
    if (context.mounted) showToast(context, 'روز آب‌دهی عوض شد', bottom: 84);
  }
}

// ───────────── ویرایش گیاه ─────────────

Future<String?> _savePhoto(int plantId, XFile x) async {
  final dir = Directory(p.join(await getDatabasesPath(), 'photos'));
  if (!dir.existsSync()) dir.createSync(recursive: true);
  final dest = p.join(dir.path, 'plant_${plantId}_${nowMs()}${p.extension(x.path).isEmpty ? '.jpg' : p.extension(x.path)}');
  await File(x.path).copy(dest);
  return dest;
}

/// true برمی‌گرداند اگر گیاه حذف شد (تا صفحه‌ی گیاه بسته شود)
Future<bool> showEditPlantSheet(BuildContext context, MyPlant m) async {
  final g = G.of(context);
  final app = App.I;
  final name = TextEditingController(text: m.nickname);
  var room = m.room;
  final rooms = {...defaultRooms, ...app.myPlants.map((e) => e.room)}.toList();
  final learnable = app.canLearn(m);
  var auto = m.autoWater && learnable;
  var manual = m.interval;
  String? photo = m.photoPath;
  var removePhoto = false;

  final r = await _sheet<String>(
    context,
    (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      const Text('ویرایش گیاه', style: T.title2),
      const SizedBox(height: 14),
      Row(children: [
        Pressable(
          label: 'عوض کردن عکس',
          onTap: () async {
            final src = await showModalBottomSheet<ImageSource>(
              context: c,
              backgroundColor: g.card,
              builder: (cc) => Directionality(
                textDirection: TextDirection.rtl,
                child: SafeArea(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    ListTile(leading: const Icon(Icons.photo_camera_rounded), title: const Text('دوربین'),
                        onTap: () => Navigator.pop(cc, ImageSource.camera)),
                    ListTile(leading: const Icon(Icons.photo_library_rounded), title: const Text('گالری'),
                        onTap: () => Navigator.pop(cc, ImageSource.gallery)),
                  ]),
                ),
              ),
            );
            if (src == null) return;
            final x = await ImagePicker().pickImage(source: src, maxWidth: 1600, imageQuality: 85);
            if (x == null) return;
            final saved = await _savePhoto(m.id, x);
            set(() {
              photo = saved;
              removePhoto = false;
            });
          },
          child: SizedBox(
            width: 72,
            height: 72,
            child: Stack(fit: StackFit.expand, children: [
              PlantPhoto(m.speciesId, file: removePhoto ? null : photo, radius: leafRadiusSmall),
              Container(
                decoration: BoxDecoration(borderRadius: leafRadiusSmall, color: const Color(0x66000000)),
                child: const Icon(Icons.photo_camera_rounded, color: Colors.white),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: name,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'اسم',
              filled: true,
              fillColor: g.ground,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: g.line)),
            ),
          ),
        ),
      ]),
      if (photo != null && !removePhoto)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => set(() => removePhoto = true),
            child: Text('برگشت به عکس دانشنامه', style: T.footnote.copyWith(color: g.muted)),
          ),
        ),
      const SizedBox(height: 16),
      Text('اتاق', style: T.footnote.copyWith(color: g.muted)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final r in rooms)
          ChoiceChip(label: Text(r), selected: room == r, onSelected: (_) => set(() => room = r)),
        ActionChip(
          avatar: const Icon(Icons.add_rounded, size: 18),
          label: const Text('جدید'),
          onPressed: () async {
            final t = TextEditingController();
            final v = await showDialog<String>(
              context: c,
              builder: (cc) => AlertDialog(
                backgroundColor: g.card,
                title: const Text('اتاق جدید', style: T.headline),
                content: TextField(controller: t, autofocus: true, decoration: const InputDecoration(hintText: 'مثلاً اتاق کار')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(cc), child: const Text('انصراف')),
                  FilledButton(onPressed: () => Navigator.pop(cc, t.text.trim()), child: const Text('اضافه')),
                ],
              ),
            );
            if (v != null && v.isNotEmpty) {
              set(() {
                if (!rooms.contains(v)) rooms.add(v);
                room = v;
              });
            }
          },
        ),
      ]),
      const SizedBox(height: 16),
      Divider(color: g.line, height: 1),
      const SizedBox(height: 6),
      if (learnable)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: auto,
          onChanged: (v) => set(() => auto = v),
          title: const Text('فاصله‌ی آبیاری خودکار', style: T.bodyMedium),
          subtitle: Text(
            auto ? 'از جواب‌های «خاک رو لمس کن» یاد می‌گیره و با فصل عوض می‌شه' : 'دستی — همیشه هر ${fa(manual)} روز',
            style: T.footnote.copyWith(color: g.muted),
          ),
        )
      else
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('این گیاه روش آبیاری خاص خودش رو داره؛ فاصله رو دستی تنظیم کن.', style: T.footnote.copyWith(color: g.muted)),
        ),
      if (!auto)
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton.filledTonal(
              tooltip: 'کمتر', onPressed: manual > 1 ? () => set(() => manual--) : null, icon: const Icon(Icons.remove_rounded)),
          SizedBox(width: 130, child: Text('هر ${fa(manual)} روز', style: T.title2, textAlign: TextAlign.center)),
          IconButton.filledTonal(
              tooltip: 'بیشتر', onPressed: manual < 90 ? () => set(() => manual++) : null, icon: const Icon(Icons.add_rounded)),
        ]),
      const SizedBox(height: 18),
      Row(children: [
        Tactile(
          onTap: () => Navigator.pop(c, 'delete'),
          height: 56,
          lip: 4,
          radius: BorderRadius.circular(28),
          face: G.light.dangerBg,
          glow: false,
          label: 'حذف گیاه',
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text('حذف گیاه', style: T.headline.copyWith(color: g.dangerFg, height: 1.2, fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: PrimaryButton('ذخیره', () => Navigator.pop(c, 'save'))),
      ]),
    ]),
  );

  if (r == 'save') {
    final n = name.text.trim();
    var next = m.copyWith(
      nickname: n.isEmpty ? m.nickname : n,
      room: room,
      photoPath: removePhoto ? null : photo,
      clearPhoto: removePhoto,
    );
    await app.updatePlant(next);
    if (auto != m.autoWater || (!auto && manual != m.interval)) {
      next = app.myPlant(m.id) ?? next;
      await app.setWatering(next, auto: auto, manualDays: manual);
    }
    if (context.mounted) showToast(context, 'ذخیره شد', bottom: 84);
    return false;
  }
  if (r == 'delete' && context.mounted) {
    final ok = await confirmDialog(context, 'حذف ${m.nickname}؟', 'یادآورها و تاریخچه‌ی این گیاه پاک می‌شه.', 'حذف', destructive: true);
    if (!ok) return false;
    final u = await app.deletePlantUndoable(m.id);
    if (context.mounted && u != null) {
      showToast(context, '${m.nickname} حذف شد', action: 'برگرداندن', onAction: () => app.undo(u), bottom: 84);
    }
    return true;
  }
  return false;
}

const leafRadiusSmall = BorderRadius.only(
  topRight: Radius.circular(26),
  bottomLeft: Radius.circular(26),
  topLeft: Radius.circular(8),
  bottomRight: Radius.circular(8),
);

// ───────────── نکته‌ی فصل ─────────────

Future<void> showTipSheet(BuildContext context, SeasonTip t, List<MyPlant> plants) async {
  final g = G.of(context);
  final done = await _sheet<bool>(
    context,
    (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(t.badge, style: T.footnote.copyWith(color: g.warnFg, fontWeight: FontWeight.w800)),
      Text(t.title, style: T.title2),
      const SizedBox(height: 8),
      Text(t.body, style: T.callout.copyWith(color: g.ink)),
      const SizedBox(height: 12),
      for (var i = 0; i < t.steps.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 22, child: Text(fa(i + 1), style: T.headline.copyWith(color: g.tint, fontWeight: FontWeight.w900))),
            const SizedBox(width: 6),
            Expanded(child: Text(t.steps[i], style: T.callout)),
          ]),
        ),
      if (plants.isNotEmpty)
        Text('برای: ${plants.map((e) => e.nickname).join('، ')}', style: T.footnote.copyWith(color: g.muted)),
      const SizedBox(height: 6),
      for (final s in t.sources)
        InkWell(
          onTap: () => openUrl(s.url),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text('منبع: ${s.title}', style: T.footnote.copyWith(color: g.tint)),
          ),
        ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: PrimaryButton('انجامش دادم', () => Navigator.pop(c, true))),
        const SizedBox(width: 10),
        SizedBox(width: 110, child: SecondaryButton('بعداً', () => Navigator.pop(c, false))),
      ]),
    ]),
  );
  if (done == true) {
    App.I.prefs.markTipDone(t.doneKey(DateTime.now()));
    App.I.touch();
  }
}
