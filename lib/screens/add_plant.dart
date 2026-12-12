import 'package:flutter/material.dart';

import '../config.dart';
import '../data/app.dart';
import '../data/db.dart';
import '../routes.dart';
import '../ui/kit.dart';
import '../ui/visuals.dart';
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
    final p = App.I.plants.byId(widget.speciesId);
    Widget label(String t) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t, style: KT.sm));
    return KPage(
      title: 'جزئیات گیاه',
      footer: [KButton('اضافه به باغچه', _name.text.trim().isEmpty ? null : _save, loading: saving, icon: Ph.plus)],
      children: [
        KCard(
          color: K.leafSubtle,
          border: null,
          padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
          child: Row(children: [
            PopOutPlant(widget.speciesId, size: 56, tile: K.card),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p?.nameFa ?? '', style: KT.pb),
                if (p != null) LtrText(p.scientificName, style: KT.x.copyWith(color: K.leaf, fontStyle: FontStyle.italic)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        KField(label: 'یه اسم خودمونی', controller: _name, onChanged: (_) => setState(() {}), maxLength: 30),
        const SizedBox(height: 20),
        label('کجای خونه‌ست؟'),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final r in _rooms) KChip(r, selected: room == r, onTap: () => setState(() => room = r))]),
        const SizedBox(height: 20),
        label('هر چند روز یه بار خاکش رو چک کنیم؟'),
        KCard(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            KIconButton(Ph.minus, 'یک روز کمتر', days > 1 ? () => setState(() => days--) : null, variant: KVariant.secondary),
            Expanded(child: Text('${fa(days)} روز', style: KT.h2, textAlign: TextAlign.center)),
            KIconButton(Ph.plus, 'یک روز بیشتر', days < 60 ? () => setState(() => days++) : null, variant: KVariant.secondary),
          ]),
        ),
        if (p != null) ...[
          const SizedBox(height: 8),
          Text(
            p.waterClass == 'CUSTOM' ? 'پیشنهاد طبق منبع؛ با فصل عوض می‌شه.' : 'پیشنهاد بر اساس قاعده‌ی «${p.waterShortFa}». قبل از آب دادن خاک رو لمس کن.',
            style: KT.x.copyWith(color: K.mutedFg),
          ),
        ],
        const SizedBox(height: 16),
        KCard(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('تازه خریدیش؟', style: KT.sb),
                Text('دو هفته‌ی اول، قدم‌به‌قدم کمکت می‌کنم جا بیفته', style: KT.x.copyWith(color: K.mutedFg)),
              ]),
            ),
            Switch(value: justBought, onChanged: (v) => setState(() => justBought = v)),
          ]),
        ),
      ],
    );
  }
}
