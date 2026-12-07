import 'package:flutter/material.dart';

import '../config.dart';
import '../data/app.dart';
import '../data/db.dart';
import '../routes.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import 'my_plant.dart';
import '../ui/ph.dart';

class AddPlantScreen extends StatefulWidget {
  final String speciesId;
  const AddPlantScreen({super.key, required this.speciesId});
  @override
  State<AddPlantScreen> createState() => _AddPlantScreenState();
}

class _AddPlantScreenState extends State<AddPlantScreen> {
  static const _rooms = ['پذیرایی', 'آشپزخانه', 'اتاق خواب', 'حمام', 'بالکن', 'محل کار'];
  late final TextEditingController _name;
  String room = _rooms.first;
  late int days;
  bool saving = false;
  bool justBought = false;

  @override
  void initState() {
    super.initState();
    final p = App.I.plants.byId(widget.speciesId);
    _name = TextEditingController(text: p?.nameFa ?? '');
    days = p?.suggestedInterval() ?? 7;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = App.I;
    // freeMaxPlants = 0 یعنی بدون سقف (فعلاً برای جذب کاربر نامحدود است)
    if (freeMaxPlants > 0 && !app.prefs.subscribed && app.myPlants.length >= freeMaxPlants) {
      await openPaywall(context, 'plants');
      return;
    }
    final name = _name.text.trim();
    if (name.isEmpty) return;
    setState(() => saving = true);
    final base = MyPlant(
      speciesId: widget.speciesId,
      nickname: name,
      room: room,
      createdAt: nowMs(),
      waterEveryDays: days,
      lastWateredAt: nowMs(),
    );
    // اگر کاربر فاصله‌ی پیشنهادی را عوض کرده باشد، همان نسبت برای فصل‌های دیگر هم حفظ می‌شود
    final suggested = app.plants.byId(widget.speciesId)?.suggestedInterval() ?? days;
    final id = await app.addPlant(app.withPersonalDays(base, factor: suggested <= 0 ? 1.0 : days / suggested));
    if (justBought) app.extras.startNewPlant(id);
    if (!mounted) return;
    showToast(context, '$name با موفقیت به باغچه‌ت اضافه شد');
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => MyPlantScreen(id: id)));
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final p = App.I.plants.byId(widget.speciesId);
    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(backgroundColor: g.ground, title: const Text('افزودن به گیاه‌های من', style: T.headline)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        Center(child: PlantBubble(widget.speciesId, 96)),
        const SizedBox(height: 8),
        Text(p?.nameFa ?? '', style: T.title2, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        Text('اسمش رو چی بذاریم؟', style: T.footnote.copyWith(color: g.muted)),
        const SizedBox(height: 6),
        TextField(
          controller: _name,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            filled: true,
            fillColor: g.card,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 18),
        Text('کجاست؟', style: T.footnote.copyWith(color: g.muted)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final r in _rooms)
            ChoiceChip(
              label: Text(r),
              selected: room == r,
              onSelected: (_) => setState(() => room = r),
              shape: const StadiumBorder(),
              showCheckmark: false,
            ),
        ]),
        const SizedBox(height: 18),
        Text('هر چند روز خاکش رو چک کنیم؟', style: T.footnote.copyWith(color: g.muted)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: sectionRadius)),
          child: Row(children: [
            IconButton.filledTonal(onPressed: days > 1 ? () => setState(() => days--) : null, icon: const Icon(Ph.minus)),
            Expanded(child: Text('${fa(days)} روز', style: T.title2, textAlign: TextAlign.center)),
            IconButton.filledTonal(onPressed: days < 60 ? () => setState(() => days++) : null, icon: const Icon(Ph.plus)),
          ]),
        ),
        const SizedBox(height: 6),
        if (p != null)
          Text(
            p.waterClass == 'CUSTOM'
                ? 'پیشنهاد طبق منبع؛ با فصل عوض می‌شه.'
                : 'پیشنهاد اپ بر اساس قاعده‌ی «${p.waterShortFa}». قبل از آب دادن خاک رو لمس کن.',
            style: T.footnote.copyWith(color: g.muted),
          ),
        const SizedBox(height: 14),
        Container(
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: sectionRadius)),
          child: SwitchListTile(
            value: justBought,
            onChanged: (v) => setState(() => justBought = v),
            title: const Text('تازه خریدیش؟', style: T.bodyMedium),
            subtitle: Text('دو هفته‌ی اول، قدم‌به‌قدم کمکت می‌کنیم جا بیفته', style: T.footnote.copyWith(color: g.muted)),
            shape: RoundedSuperellipseBorder(borderRadius: sectionRadius),
          ),
        ),
        const SizedBox(height: 24),
        PrimaryButton('ذخیره', _name.text.trim().isEmpty ? null : _save, loading: saving),
      ]),
    );
  }
}
