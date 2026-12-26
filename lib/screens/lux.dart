import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:permission_handler/permission_handler.dart';

import '../data/app.dart';
import '../data/plant.dart';
import '../native.dart';
import '../routes.dart';
import '../ui/feature_intro.dart';
import '../ui/intros.dart';
import '../ui/kit.dart';
import '../ui/theme.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../util/lux_math.dart';
import '../ui/ph.dart';
import '../ui/illus.dart';

/// برای چه چیزی نور را می‌سنجیم
class LuxSubject {
  final String title;
  final LuxTarget? target;
  final int? myPlantId;
  final String? speciesId;
  const LuxSubject(this.title, this.target, {this.myPlantId, this.speciesId});
}

const _presets = [
  LuxSubject('گیاه کم‌نور', LuxTarget(500, 2500)),
  LuxSubject('گیاه نور متوسط', LuxTarget(2500, 10000)),
  LuxSubject('گیاه پرنور', LuxTarget(10000, 20000)),
];

class LuxScreen extends StatefulWidget {
  final bool fromTab, active;
  final int? plantId;
  final String? speciesId;
  const LuxScreen({super.key, required this.fromTab, required this.active, this.plantId, this.speciesId});

  @override
  State<LuxScreen> createState() => _LuxScreenState();
}

class _LuxScreenState extends State<LuxScreen> {
  StreamSubscription<double>? _sub;
  late LuxSubject subject;
  bool useCamera = false, cameraDenied = false, held = false;
  double? value, minV, maxV;
  double raw = 0, sum = 0;
  int count = 0;
  final List<double> window = [];

  bool get sensor => App.I.lightSensorAvailable;
  bool get stable => LuxMath.isStable(window);
  bool get capped => !useCamera && App.I.lightSensorMax >= 1 && App.I.lightSensorMax <= 60000 && raw >= App.I.lightSensorMax * 0.98;

  @override
  void initState() {
    super.initState();
    subject = _initialSubject();
    useCamera = !sensor;
    if (widget.active) {
      _start();
      _intro();
    }
  }

  /// آشنایی با نورسنج، فقط بار اولی که باز می‌شود
  void _intro() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) FeatureIntro.once(context, 'lux', luxIntro());
      });

  LuxSubject _initialSubject() {
    final app = App.I;
    if (widget.plantId != null) {
      final m = app.myPlant(widget.plantId!);
      final p = app.plants.byId(m?.speciesId);
      if (m != null) return LuxSubject(m.nickname, p?.target, myPlantId: m.id, speciesId: m.speciesId);
    }
    if (widget.speciesId != null) {
      final p = app.plants.byId(widget.speciesId);
      if (p != null) return LuxSubject(p.nameFa, p.target, speciesId: p.id);
    }
    return const LuxSubject('بدون هدف', null);
  }

  @override
  void didUpdateWidget(covariant LuxScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      _start();
      _intro();
    }
    if (!widget.active && old.active) _stop();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  Future<void> _start() async {
    await _sub?.cancel();
    _resetSession();
    Stream<double> stream;
    if (useCamera) {
      final st = await Permission.camera.request();
      if (!st.isGranted) {
        if (mounted) setState(() => cameraDenied = true);
        return;
      }
      cameraDenied = false;
      stream = NativeBridge.cameraReadings();
    } else {
      stream = NativeBridge.lightReadings();
    }
    _sub = stream.listen(_onRaw, onError: (_) {
      if (mounted) setState(() => value = null);
    });
  }

  Future<void> _stop() async {
    await _sub?.cancel();
    _sub = null;
  }

  void _resetSession() {
    window.clear();
    value = null;
    minV = maxV = null;
    sum = 0;
    count = 0;
    held = false;
  }

  void _onRaw(double r) {
    if (!mounted || held) return;
    final v = r * App.I.prefs.calibration;
    setState(() {
      raw = r;
      window.add(v);
      if (window.length > 10) window.removeAt(0);
      value = v;
      if (stable) {
        minV = minV == null ? v : math.min(minV!, v);
        maxV = maxV == null ? v : math.max(maxV!, v);
        sum += v;
        count++;
      }
    });
  }

  double? get avg => count == 0 ? null : sum / count;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final t = subject.target;
    final v = value;
    final status = (v != null && t != null) ? LuxMath.status(v, t) : null;
    final canSave = subject.myPlantId != null && (avg ?? v) != null;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _N.bottom,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_N.top, _N.mid, _N.bottom], stops: [0, 0.55, 1]),
          ),
          child: Stack(children: [
            // درخشش گرم پشت صفحه‌ی نور
            Positioned(
              top: top - 10,
              left: -60,
              right: -60,
              height: 420,
              child: const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(colors: [Color(0x38E8B04A), Color(0x00E8B04A)]),
                  ),
                ),
              ),
            ),
            if (cameraDenied)
              _CameraDenied(onRetry: _start)
            else
              ListView(
                padding: EdgeInsets.fromLTRB(16, top + 8, 16, widget.fromTab ? tabBarSpace(context) : 120 + MediaQuery.of(context).padding.bottom),
                children: [
                  Row(children: [
                    if (!widget.fromTab) ...[
                      _GlassCircle(icon: Ph.arrowRight, label: 'بازگشت', onTap: () => Navigator.of(context).pop()),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text('نورسنج', style: T.title1.copyWith(fontSize: 26, color: _N.fg, fontWeight: FontWeight.w800)),
                    ),
                    Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: _N.glass(18),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        _LiveDot(active: v != null && !held),
                        const SizedBox(width: 6),
                        Text('${held ? 'ثابت' : 'زنده'} · ${useCamera ? 'دوربین' : 'سنسور'}',
                            style: T.caption.copyWith(fontWeight: FontWeight.w700, color: _N.fg)),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    _GlassCircle(icon: Ph.question, label: 'راهنما', onTap: _guide),
                    if (!widget.fromTab) ...[const SizedBox(width: 8), const KHomeButton(glass: true)],
                  ]),
                  const SizedBox(height: 12),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Pressable(
                      onTap: widget.plantId != null ? null : _pickSubject,
                      scale: 0.96,
                      label: 'هدف سنجش: ${subject.title}',
                      child: Container(
                        padding: EdgeInsetsDirectional.fromSTEB(subject.speciesId != null ? 5 : 14, 5, 10, 5),
                        decoration: _N.glass(22),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (subject.speciesId != null) ...[PlantBubble(subject.speciesId, 32), const SizedBox(width: 8)],
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 220),
                            child: Text(t == null ? subject.title : '${subject.title} · ${fa(t.min)}–${fa(t.max)}',
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: T.footnote.copyWith(fontWeight: FontWeight.w700, color: _N.fg)),
                          ),
                          if (widget.plantId == null) Icon(Ph.caretDown, color: _N.mute, size: 20),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _gaugeCard(v, status),
                  const SizedBox(height: 4),
                  _statsCard(),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: _NightButton(held ? 'ادامه‌ی اندازه‌گیری' : 'ثابت کن', () => setState(() => held = !held),
                          icon: held ? Ph.playFill : Ph.pauseFill, filled: false),
                    ),
                    if (widget.fromTab && subject.myPlantId != null) ...[
                      const SizedBox(width: 10),
                      Expanded(child: _NightButton('ذخیره', canSave ? _save : null, icon: Ph.check)),
                    ],
                  ]),
                  ..._fits(v),
                  const SizedBox(height: 12),
                  _scaleCard(v),
                  const SizedBox(height: 16),
                  Center(
                    child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                      Text(useCamera ? 'تخمین با دوربین · ' : 'سنسور نور گوشی · ', style: T.footnote.copyWith(color: _N.mute)),
                      GestureDetector(
                        onTap: () => openCalibration(context),
                        child: Text('کالیبره کن', style: T.footnote.copyWith(color: _N.leaf, fontWeight: FontWeight.w700)),
                      ),
                      if (sensor) ...[
                        Text(' · ', style: T.footnote.copyWith(color: _N.mute)),
                        GestureDetector(
                          onTap: () {
                            setState(() => useCamera = !useCamera);
                            _start();
                          },
                          child: Text(useCamera ? 'برگشت به سنسور' : 'با دوربین بسنج',
                              style: T.footnote.copyWith(color: _N.leaf, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ]),
                  ),
                  if (useCamera) ...[
                    const SizedBox(height: 8),
                    Text('عدد دوربین تخمینیه. برای دقت بیشتر، یک بار با لوکس‌متر دیگه کالیبره کن.',
                        textAlign: TextAlign.center, style: T.footnote.copyWith(color: _N.mute)),
                  ],
                ],
              ),
            if (!widget.fromTab && !cameraDenied)
              Positioned(
                left: 16,
                right: 16,
                bottom: 16 + MediaQuery.of(context).padding.bottom,
                child: _NightButton(
                  subject.myPlantId != null ? 'ذخیره برای ${subject.title}' : 'برای ذخیره، گیاه رو انتخاب کن',
                  canSave ? _save : null,
                  icon: Ph.check,
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _gaugeCard(double? v, LuxStatus? status) {
    final text = v == null
        ? '…'
        : capped
            ? '${fa(v)}+'
            : useCamera
                ? '≈${fa(v)}'
                : fa(v);
    final (label, color, icon) = v == null
        ? ('در حال خواندن…', _N.mute, null)
        : held
            ? ('ثابت شد', _N.fg, Ph.pauseFill)
            : !stable
                ? ('گوشی رو ثابت نگه دار…', _N.mute, null)
                : capped
                    ? ('بیشتر از سقف سنسور', _N.mute, null)
                    : switch (status) {
                        LuxStatus.dark => ('خیلی تاریکه؛ مناسب هیچ گیاهی نیست', _N.clay, Ph.warning),
                        LuxStatus.good => (subject.speciesId != null ? 'عالیه برای ${subject.title}' : 'مناسبه، همین‌جا بمونه', _N.leaf, Ph.check),
                        LuxStatus.low => ('برای ${subject.title} کمه', _N.clay, Ph.arrowDown),
                        LuxStatus.high => ('برای ${subject.title} زیاده', _N.sun, Ph.arrowUp),
                        null => (LuxMath.categoryFa(v), _N.leaf, null),
                      };
    final arc = switch (status) {
      LuxStatus.good => _N.leaf,
      LuxStatus.low || LuxStatus.dark => _N.clay,
      LuxStatus.high => _N.sun,
      null => _N.leaf,
    };
    final solidChip = v != null && stable && !held && !capped && status != null;
    return Semantics(
      label: v == null ? 'در حال خواندن نور' : '$text لوکس. $label',
      child: ExcludeSemantics(
        child: Column(children: [
          LayoutBuilder(builder: (c, box) {
            final w = math.min(340.0, box.maxWidth);
            return SizedBox(
              width: w,
              height: w * 0.62,
              child: Stack(alignment: Alignment.bottomCenter, children: [
                Positioned.fill(child: NightLuxDial(lux: v, target: subject.target, color: arc, bandLabel: subject.target == null ? null : 'محدودهٔ ${subject.title}')),
                Positioned(
                  bottom: 6,
                  child: Column(children: [
                    FittedBox(
                      child: Text(text, style: T.number.copyWith(fontFamily: 'Vazirmatn', fontSize: 52, color: _N.fg, height: 1.1)),
                    ),
                    Text('لوکس', style: T.footnote.copyWith(color: _N.mute)),
                  ]),
                ),
              ]),
            );
          }),
          const SizedBox(height: 12),
          AnimatedContainer(
            duration: Motion.d(context, Motion.medium),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: ShapeDecoration(
              color: solidChip ? color : Colors.white.withOpacity(0.08),
              shape: const StadiumBorder(),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 16, color: solidChip ? _N.bottom : color), const SizedBox(width: 6)],
              Flexible(
                child: Text(label, style: T.footnote.copyWith(color: solidChip ? _N.bottom : color, fontWeight: FontWeight.w800, height: 1.3)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _statsCard() {
    Widget stat(String label, double? v) => Expanded(
          child: Column(children: [
            Text(v == null ? '—' : fa(v), style: T.headline.copyWith(color: _N.fg, fontWeight: FontWeight.w800)),
            Text(label, style: T.caption.copyWith(color: _N.mute)),
          ]),
        );
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: _N.glass(24),
      child: Row(children: [stat('کمترین', minV), stat('میانگین', avg), stat('بیشترین', maxV)]),
    );
  }

  /// راهنمای مقیاس: چهار ناحیه‌ی نور و جایی که عدد فعلی افتاده
  Widget _scaleCard(double? v) {
    const zones = [
      ('مستقیم', '۲۰٬۰۰۰ لوکس به بالا', 'آفتاب مستقیم لب پنجره', 20000.0, double.infinity, Color(0xFFE0A43A)),
      ('روشن، غیرمستقیم', '۱۰٬۰۰۰ تا ۲۰٬۰۰۰', 'نزدیک پنجره، بدون آفتاب مستقیم', 10000.0, 20000.0, Color(0xFFD9B46A)),
      ('متوسط', '۲٬۵۰۰ تا ۱۰٬۰۰۰', 'وسط اتاق روشن', 2500.0, 10000.0, Color(0xFF9CC4A6)),
      ('کم', 'کمتر از ۲٬۵۰۰', 'گوشه‌ی اتاق، راهرو', 0.0, 2500.0, Color(0xFF8FB09B)),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: _N.glass(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('مقیاس نور', style: T.headline.copyWith(color: _N.fg, fontWeight: FontWeight.w800)),
        Text('اعداد تقریبی برای نور روز، روی محل برگ‌ها', style: T.caption.copyWith(color: _N.mute)),
        const SizedBox(height: 8),
        for (final z in zones)
          Builder(builder: (context) {
            final here = v != null && v >= z.$4 && v < z.$5;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: ShapeDecoration(
                color: here ? z.$6.withOpacity(0.14) : Colors.transparent,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: here ? z.$6 : Colors.white.withOpacity(0.08)),
                ),
              ),
              child: Row(children: [
                Container(width: 5, height: 36, decoration: ShapeDecoration(color: z.$6, shape: const StadiumBorder())),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(z.$1, style: T.callout.copyWith(color: _N.fg, fontWeight: FontWeight.w700, height: 1.4)),
                    Text(z.$3, style: T.caption.copyWith(color: _N.mute)),
                  ]),
                ),
                Text(z.$2, style: T.caption.copyWith(color: z.$6, fontWeight: FontWeight.w700)),
                if (here) ...[
                  const SizedBox(width: 8),
                  Icon(Ph.mapPinFill, size: 16, color: z.$6),
                ],
              ]),
            );
          }),
      ]),
    );
  }

  /// «برای این نور»: گیاه‌های خود کاربر با داده‌ی واقعی نیازشان (فقط وقتی عدد پایدار است)
  List<Widget> _fits(double? v) {
    final app = App.I;
    if (v == null || !stable) return const [];
    final mine = <(String, String, String?, Plant)>[];
    final seen = <String>{};
    for (final m in app.myPlants) {
      final p = app.plants.byId(m.speciesId);
      if (p == null || !seen.add(p.id)) continue;
      mine.add((m.nickname, p.id, m.photoPath, p));
      if (mine.length >= 5) break;
    }
    if (mine.isEmpty) return const [];
    return [
      const SizedBox(height: 18),
      Text('گیاه‌هات برای این نور', style: T.headline.copyWith(color: _N.fg, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      for (final (name, id, file, p) in mine)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 14, 12),
            decoration: _N.glass(20),
            child: Row(children: [
              PopOutPlant(id, file: file, size: 46, tile: Colors.white.withOpacity(0.08)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.callout.copyWith(color: _N.fg, fontWeight: FontWeight.w700)),
                  Text('${fa(p.luxTargetMin)}–${fa(p.luxTargetMax)} لوکس', style: T.caption.copyWith(color: _N.mute, fontSize: 11)),
                ]),
              ),
              _verdict(v, p),
            ]),
          ),
        ),
    ];
  }

  Widget _verdict(double v, Plant p) {
    final (text, c) = v > p.luxTargetMax
        ? ('زیاده', _N.sun)
        : v >= p.luxTargetMin
            ? ('مناسب', _N.leaf)
            : v >= p.luxMin
                ? ('سخت', _N.sun)
                : ('کمه', _N.clay);
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: ShapeDecoration(color: c.withOpacity(0.18), shape: const StadiumBorder()),
      child: Text(text, style: T.caption.copyWith(color: c, fontWeight: FontWeight.w800, fontSize: 11)),
    );
  }

  Future<void> _save() async {
    final id = subject.myPlantId;
    final v = avg ?? value;
    if (id == null || v == null) return;
    await App.I.saveLux(id, v, useCamera);
    if (!mounted) return;
    showToast(context, 'نور ${fa(v)} لوکس برای ${subject.title} ذخیره شد');
    Navigator.of(context).maybePop();
  }

  void _pickSubject() {
    final app = App.I;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.75),
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
              Text('نور رو برای چی بسنجیم؟', style: T.headline),
              if (app.myPlants.isNotEmpty) Text('باغچه‌ی من', style: T.footnote.copyWith(color: LuxPalette.muted)),
              for (final m in app.myPlants)
                _subjectRow(c, m.nickname, app.plants.byId(m.speciesId), m.speciesId, () {
                  final p = app.plants.byId(m.speciesId);
                  return LuxSubject(m.nickname, p?.target, myPlantId: m.id, speciesId: m.speciesId);
                }),
              const SizedBox(height: 8),
              Text('دسته‌های کلی', style: T.footnote.copyWith(color: LuxPalette.muted)),
              for (final s in _presets)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.title, style: T.bodyMedium),
                  subtitle: Text('≈ ${fa(s.target!.min)}–${fa(s.target!.max)} لوکس', style: T.footnote.copyWith(color: LuxPalette.muted)),
                  onTap: () => _select(c, s),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('بدون هدف', style: T.bodyMedium),
                subtitle: Text('فقط عدد لوکس', style: T.footnote.copyWith(color: LuxPalette.muted)),
                onTap: () => _select(c, const LuxSubject('بدون هدف', null)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _subjectRow(BuildContext c, String title, Plant? plant, String speciesId, LuxSubject Function() make) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: PlantBubble(speciesId, 44),
        title: Text(title, style: T.bodyMedium),
        subtitle: plant == null
            ? null
            : Text('${fa(plant.luxTargetMin)}–${fa(plant.luxTargetMax)} لوکس', style: T.footnote.copyWith(color: LuxPalette.muted)),
        onTap: () => _select(c, make()),
      );

  void _select(BuildContext sheet, LuxSubject s) {
    Navigator.of(sheet).pop();
    setState(() {
      subject = s;
      _resetSession();
    });
  }

  void _guide() {
    final tips = [
      'گوشی رو دقیقاً جای گلدان بذار، صفحه رو به سمت پنجره یا منبع نور.',
      'چند ثانیه ثابت نگه دار تا عدد پایدار بشه.',
      'نور در طول روز عوض می‌شه؛ صبح، ظهر و عصر بسنج.',
      useCamera
          ? 'برای نور محیطی، روی لنز دوربین پشت یک برگه‌ی کاغذ سفید ساده (نه براق) بذار.'
          : 'سنسور معمولاً بالای صفحه کنار دوربین جلوست؛ با دست نپوشونش.',
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('برای عدد دقیق‌تر', style: T.headline),
              const SizedBox(height: 10),
              for (var i = 0; i < tips.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(fa(i + 1), style: T.headline.copyWith(color: LuxPalette.goodFg)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(tips[i], style: T.callout)),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _CameraDenied extends StatelessWidget {
  final VoidCallback onRetry;
  const _CameraDenied({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Illus(Ill.camera, size: 110, float: true),
          const SizedBox(height: 12),
          Text('این گوشی سنسور نور نداره', style: T.title2.copyWith(color: _N.fg), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text('برای اندازه‌گیری نور با دوربین، اجازه‌ی دسترسی به دوربین لازمه. عکسی ذخیره نمی‌شه.',
              style: T.callout.copyWith(color: _N.mute), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          _NightButton('اجازه دادن', onRetry),
          TextButton(
            onPressed: openAppSettings,
            child: Text('باز کردن تنظیمات', style: T.callout.copyWith(color: _N.leaf, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
    );
  }
}


/// نقطه‌ی «زنده» که آرام چشمک می‌زند (با کاهش حرکت ثابت)
class _LiveDot extends StatefulWidget {
  final bool active;
  const _LiveDot({required this.active});
  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_LiveDot old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.active && !Motion.reduced(context)) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 1.0, end: 0.3).animate(_c),
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(shape: BoxShape.circle, color: widget.active ? LuxPalette.green : LuxPalette.muted),
        ),
      );
}


/// پالت شب نورسنج (طراحی بَرگا)
class _N {
  static const top = Color(0xFF173A2B);
  static const mid = Color(0xFF0E2715);
  static const bottom = Color(0xFF071F0D);
  static const fg = Color(0xFFF4F1EA);
  static const mute = Color(0xA6F4F1EA);
  static const leaf = Color(0xFF88D295);
  static const sun = Color(0xFFE8B04A);
  static const clay = Color(0xFFE07A5F);
  static ShapeDecoration glass(double r) => ShapeDecoration(
        color: Colors.white.withOpacity(0.07),
        shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(r), side: BorderSide(color: Colors.white.withOpacity(0.10))),
      );
}

class _GlassCircle extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _GlassCircle({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
        label: label,
        scale: 0.9,
        onTap: onTap,
        child: Container(width: 40, height: 40, decoration: _N.glass(20), child: Icon(icon, size: 20, color: _N.fg)),
      );
}

/// دکمه‌ی روی زمینه‌ی تیره: پر (کاغذی) یا شیشه‌ای
class _NightButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool filled;
  const _NightButton(this.text, this.onTap, {this.icon, this.filled = true});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final fg = filled ? _N.bottom : _N.fg;
    return Pressable(
      label: text,
      scale: 0.97,
      onTap: onTap,
      child: AnimatedOpacity(
        duration: Motion.d(context, Motion.fast),
        opacity: enabled ? 1 : 0.45,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: filled ? ShapeDecoration(color: _N.fg, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(26))) : _N.glass(26),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
            Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.callout.copyWith(color: fg, fontWeight: FontWeight.w800, height: 1.2))),
          ]),
        ),
      ),
    );
  }
}

/// صفحه‌ی نیم‌دایره‌ی شب: چهار ناحیه‌ی نور، درجه‌بندی، کمان مقدار که از راست پر می‌شود،
/// و بازه‌ی ایدئال گیاه (از داده‌ی واقعی گونه) به‌شکل کمان نازک بیرونی.
class NightLuxDial extends StatelessWidget {
  final double? lux;
  final LuxTarget? target;
  final Color color;
  final String? bandLabel;
  const NightLuxDial({super.key, required this.lux, this.target, required this.color, this.bandLabel});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: lux == null ? 0.0 : LuxGauge.pos(lux!)),
      duration: Motion.d(context, const Duration(milliseconds: 700)),
      curve: const Cubic(0.2, 0.9, 0.3, 1.05),
      builder: (_, v, __) => CustomPaint(
        painter: _NightDialPainter(
          value: lux == null ? null : v,
          from: target == null ? null : LuxGauge.pos(target!.min.toDouble()),
          to: target == null ? null : LuxGauge.pos(target!.max.toDouble()),
          color: color,
          bandLabel: bandLabel,
        ),
      ),
    );
  }
}

class _NightDialPainter extends CustomPainter {
  final double? value, from, to;
  final Color color;
  final String? bandLabel;
  _NightDialPainter({required this.value, required this.from, required this.to, required this.color, this.bandLabel});

  // زاویه‌ی کسر f روی نیم‌دایره‌ی بالا؛ ۰ = راست (راست‌به‌چپ)
  double _a(double f) => 2 * math.pi - math.pi * f;

  @override
  void paint(Canvas canvas, Size s) {
    const stroke = 16.0;
    final r = math.min(s.width / 2 - 26, s.height - 30);
    final c = Offset(s.width / 2, r + 28);
    final rect = Rect.fromCircle(center: c, radius: r);
    final zones = [
      (0.0, LuxGauge.pos(2500), const Color(0x733E5A4C)),
      (LuxGauge.pos(2500), LuxGauge.pos(10000), const Color(0x735B7A62)),
      (LuxGauge.pos(10000), LuxGauge.pos(20000), const Color(0x73B98F3E)),
      (LuxGauge.pos(20000), 1.0, const Color(0x73E0A43A)),
    ];
    for (final z in zones) {
      canvas.drawArc(rect, _a(z.$2) + 0.012, math.pi * (z.$2 - z.$1) - 0.024, false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..color = z.$3);
    }
    // درجه‌ها
    for (var i = 0; i <= 40; i++) {
      final a = _a(i / 40);
      final major = i % 10 == 0;
      final r1 = r - stroke / 2 - 6, r2 = r1 - (major ? 9 : 4);
      canvas.drawLine(c + Offset(math.cos(a) * r1, math.sin(a) * r1), c + Offset(math.cos(a) * r2, math.sin(a) * r2),
          Paint()
            ..color = Colors.white.withOpacity(major ? 0.5 : 0.22)
            ..strokeWidth = major ? 1.6 : 1
            ..strokeCap = StrokeCap.round);
    }
    // بازه‌ی ایدئال گیاه
    if (from != null && to != null) {
      final rb = r + stroke / 2 + 7;
      final rb2 = Rect.fromCircle(center: c, radius: rb);
      canvas.drawArc(rb2, _a(to!), math.pi * (to! - from!), false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF88D295));
      for (final f in [from!, to!]) {
        canvas.drawCircle(c + Offset(math.cos(_a(f)) * rb, math.sin(_a(f)) * rb), 4, Paint()..color = const Color(0xFF88D295));
      }
      if (bandLabel != null) {
        final mid = _a((from! + to!) / 2);
        final tp = TextPainter(
          text: TextSpan(text: bandLabel, style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF88D295))),
          textDirection: TextDirection.rtl,
        )..layout(maxWidth: 160);
        var p = c + Offset(math.cos(mid) * (rb + 14), math.sin(mid) * (rb + 14)) - Offset(tp.width / 2, tp.height);
        p = Offset(p.dx.clamp(0, s.width - tp.width), math.max(0, p.dy));
        tp.paint(canvas, p);
      }
    }
    // برچسب ناحیه‌ها
    const names = ['کم', 'متوسط', 'روشن', 'مستقیم'];
    for (var k = 0; k < 4; k++) {
      final f = (zones[k].$1 + zones[k].$2) / 2;
      final tp = TextPainter(
        text: TextSpan(text: names[k], style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.55))),
        textDirection: TextDirection.rtl,
      )..layout();
      final rr = r - stroke / 2 - 26;
      tp.paint(canvas, c + Offset(math.cos(_a(f)) * rr, math.sin(_a(f)) * rr) - Offset(tp.width / 2, tp.height / 2));
    }
    final v = value;
    if (v == null) return;
    if (v > 0.002) {
      canvas.drawArc(rect, _a(v), math.pi * v, false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..strokeCap = StrokeCap.round
            ..color = color);
    }
    final dot = c + Offset(math.cos(_a(v)) * r, math.sin(_a(v)) * r);
    canvas.drawCircle(dot, stroke + 2, Paint()..color = color.withOpacity(0.25));
    canvas.drawCircle(dot, stroke / 2 + 3, Paint()..color = Colors.white);
    canvas.drawCircle(dot, stroke / 2 - 2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_NightDialPainter o) => o.value != value || o.from != from || o.to != to || o.color != color || o.bandLabel != bandLabel;
}
