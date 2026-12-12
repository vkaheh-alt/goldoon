import 'dart:async';

import 'package:flutter/material.dart';

import '../data/app.dart';
import '../native.dart';
import '../ui/kit.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../util/lux_math.dart';

/// کالیبراسیون با یک لوکس‌متر دیگر (مثلاً اپ LUX Meter آیفون): هر دو گوشی را کنار هم، رو به یک نور بگیر.
class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key});
  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  final _ref = TextEditingController();
  StreamSubscription<double>? _sub;
  final List<double> window = [];
  String? error;

  @override
  void initState() {
    super.initState();
    final s = App.I.lightSensorAvailable ? NativeBridge.lightReadings() : NativeBridge.cameraReadings();
    _sub = s.listen((r) {
      if (!mounted) return;
      setState(() {
        window.add(r);
        if (window.length > 10) window.removeAt(0);
      });
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ref.dispose();
    super.dispose();
  }

  double? get raw => window.isEmpty ? null : window.reduce((a, b) => a + b) / window.length;

  void _save() {
    final reference = double.tryParse(toLatin(_ref.text));
    final r = raw;
    if (reference == null || r == null) {
      setState(() => error = 'عدد لوکس‌متر مرجع رو وارد کن');
      return;
    }
    final f = LuxMath.validCalibration(reference, r);
    if (f == null) {
      setState(() => error = 'اختلاف خیلی زیاده (ضریب باید بین ۰٫۲ تا ۵ باشه). دو گوشی رو دقیقاً کنار هم و رو به یک نور بگیر.');
      return;
    }
    App.I.prefs.calibration = f;
    App.I.touch();
    showToast(context, 'کالیبره شد · ضریب ${faFactor(f)}');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final r = raw;
    final stable = LuxMath.isStable(window);
    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(backgroundColor: g.ground, title: const Text('کالیبره کردن لوکس‌متر', style: T.headline), actions: kHomeActions(context)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        GroupedSection(dividerInset: 16, rows: [
          for (final (i, t) in [
            'یه لوکس‌متر مرجع کنار دستت باشه (دستگاه لوکس‌متر یا اپ لوکس‌متری که بهش اعتماد داری).',
            'هر دو رو کنار هم، دقیقاً رو به یک منبع نور بگیر.',
            'وقتی عدد این گوشی ثابت شد، عدد مرجع رو این‌جا بنویس.',
          ].indexed)
            ListRow(title: t, leading: CircleAvatar(radius: 13, backgroundColor: g.mint, child: Text(fa(i + 1), style: T.footnote.copyWith(color: g.tint)))),
        ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: sectionRadius)),
          child: Column(children: [
            Text('عدد خام این گوشی', style: T.footnote.copyWith(color: g.muted)),
            Text(r == null ? '…' : fa(r), style: T.largeTitle),
            Text(stable ? 'ثابت شد' : 'گوشی رو ثابت نگه دار…', style: T.footnote.copyWith(color: stable ? g.tint : g.muted)),
            Text('ضریب فعلی: ${faFactor(App.I.prefs.calibration)}', style: T.caption.copyWith(color: g.muted)),
          ]),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _ref,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'عدد لوکس‌متر مرجع',
            errorText: error,
            errorMaxLines: 3,
            filled: true,
            fillColor: g.card,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton('ذخیره‌ی ضریب', stable ? _save : null),
        TextButton(
          onPressed: () {
            App.I.prefs.calibration = 1.0;
            App.I.touch();
            setState(() {});
          },
          child: Text('برگرداندن به حالت کارخانه', style: T.callout.copyWith(color: g.muted)),
        ),
      ]),
    );
  }
}
