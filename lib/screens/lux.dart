import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/app.dart';
import '../data/plant.dart';
import '../native.dart';
import '../routes.dart';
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
    if (widget.active) _start();
  }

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
    if (widget.active && !old.active) _start();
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
    final g = G.of(context);
    final top = MediaQuery.of(context).padding.top;
    final t = subject.target;
    final v = value;
    final status = (v != null && t != null) ? LuxMath.status(v, t) : null;
    final canSave = subject.myPlantId != null && (avg ?? v) != null;

    return Scaffold(
      backgroundColor: LuxPalette.bg,
      body: Stack(children: [
        if (cameraDenied)
          _CameraDenied(onRetry: _start)
        else
          ListView(
            padding: EdgeInsets.fromLTRB(20, top + 10, 20, widget.fromTab ? tabBarSpace(context) : 120 + MediaQuery.of(context).padding.bottom),
            children: [
              Row(children: [
                if (!widget.fromTab) ...[
                  IconButton(
                    tooltip: 'بازگشت',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Ph.arrowRight, color: g.ink),
                  ),
                  const SizedBox(width: 2),
                ],
                Expanded(
                  child: Text.rich(TextSpan(style: T.thin.copyWith(fontSize: 30, color: g.ink), children: [
                    const TextSpan(text: 'نور'),
                    TextSpan(text: 'سنج', style: T.thin.copyWith(fontSize: 30, color: g.ink, fontWeight: FontWeight.w900)),
                  ])),
                ),
                Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(18))),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    _LiveDot(active: v != null && !held),
                    const SizedBox(width: 6),
                    Text('${held ? 'ثابت' : 'زنده'} · ${useCamera ? 'دوربین' : 'سنسور گوشی'}',
                        style: T.caption.copyWith(fontWeight: FontWeight.w700, color: g.ink)),
                  ]),
                ),
                const SizedBox(width: 6),
                IconButton(tooltip: 'راهنما', onPressed: _guide, icon: Icon(Ph.question, color: g.ink)),
              ]),
              const SizedBox(height: 10),
              // برای چه چیزی می‌سنجیم
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Pressable(
                  onTap: widget.plantId != null ? null : _pickSubject,
                  scale: 0.96,
                  label: 'هدف سنجش: ${subject.title}',
                  child: Container(
                    padding: EdgeInsetsDirectional.fromSTEB(subject.speciesId != null ? 6 : 14, 6, 10, 6),
                    decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (subject.speciesId != null) ...[PlantBubble(subject.speciesId, 32), const SizedBox(width: 8)],
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 200),
                        child: Text(t == null ? subject.title : '${subject.title} · ${fa(t.min)}–${fa(t.max)}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: T.footnote.copyWith(fontWeight: FontWeight.w700, color: g.ink)),
                      ),
                      if (widget.plantId == null) Icon(Ph.caretDown, color: g.muted, size: 20),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _gaugeCard(v, status),
              const SizedBox(height: 12),
              _statsCard(),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: SecondaryButton(held ? 'ادامه‌ی اندازه‌گیری' : 'ثابت کن', () => setState(() => held = !held),
                      icon: held ? Ph.playFill : Ph.pauseFill),
                ),
                if (widget.fromTab && subject.myPlantId != null) ...[
                  const SizedBox(width: 10),
                  Expanded(child: PrimaryButton('ذخیره', canSave ? _save : null, icon: Ph.check)),
                ],
              ]),
              ..._fits(v),
              const SizedBox(height: 16),
              Center(
                child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(useCamera ? 'تخمین با دوربین · ' : 'سنسور نور گوشی · ', style: T.footnote.copyWith(color: g.muted)),
                  GestureDetector(
                    onTap: () => openCalibration(context),
                    child: Text('کالیبره کن', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
                  ),
                  if (sensor) ...[
                    Text(' · ', style: T.footnote.copyWith(color: g.muted)),
                    GestureDetector(
                      onTap: () {
                        setState(() => useCamera = !useCamera);
                        _start();
                      },
                      child: Text(useCamera ? 'برگشت به سنسور' : 'با دوربین بسنج',
                          style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ]),
              ),
              if (useCamera) ...[
                const SizedBox(height: 8),
                Text('عدد دوربین تخمینیه. برای دقت بیشتر، یک بار با لوکس‌متر دیگه کالیبره کن.',
                    textAlign: TextAlign.center, style: T.footnote.copyWith(color: g.muted)),
              ],
            ],
          ),
        if (!widget.fromTab && !cameraDenied)
          Positioned(
            left: 20,
            right: 20,
            bottom: 16 + MediaQuery.of(context).padding.bottom,
            child: PrimaryButton(
              subject.myPlantId != null ? 'ذخیره برای ${subject.title}' : 'برای ذخیره، گیاه رو انتخاب کن',
              canSave ? _save : null,
              icon: Ph.check,
            ),
          ),
      ]),
    );
  }

  Widget _gaugeCard(double? v, LuxStatus? status) {
    final g = G.of(context);
    final numColor = switch (status) {
      LuxStatus.low || LuxStatus.dark => LuxPalette.lowNum,
      LuxStatus.high => LuxPalette.highFg,
      _ => g.ink,
    };
    final text = v == null
        ? '…'
        : capped
            ? '${fa(v)}+'
            : useCamera
                ? '≈${fa(v)}'
                : fa(v);
    final (label, bg, fg, icon) = v == null
        ? ('در حال خواندن…', g.fill, g.muted, null)
        : held
            ? ('ثابت شد', g.fill, g.ink, Ph.pauseFill)
            : !stable
                ? ('گوشی رو ثابت نگه دار…', g.fill, g.muted, null)
                : capped
                    ? ('بیشتر از سقف سنسور', g.fill, g.muted, null)
                    : switch (status) {
                        LuxStatus.dark => ('خیلی تاریکه؛ مناسب هیچ گیاهی نیست', LuxPalette.lowBg, LuxPalette.lowFg, null),
                        LuxStatus.good => ('مناسبه، همین‌جا بمونه', LuxPalette.goodBg, LuxPalette.goodFg, Ph.check),
                        LuxStatus.low => ('کم‌نوره', LuxPalette.lowBg, LuxPalette.lowFg, Ph.arrowDown),
                        LuxStatus.high => ('نور زیاده', LuxPalette.highBg, LuxPalette.highFg, Ph.arrowUp),
                        null => (LuxMath.categoryFa(v), g.mint, LuxPalette.goodFg, null),
                      };
    return Semantics(
      label: v == null ? 'در حال خواندن نور' : '$text لوکس. $label',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 20, 12, 18),
          decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(32))),
          child: Column(children: [
            LayoutBuilder(builder: (c, box) => LuxGauge(lux: v, target: subject.target, width: math.min(320.0, box.maxWidth))),
            FittedBox(
              child: AnimatedDefaultTextStyle(
                duration: Motion.d(context, Motion.medium),
                style: T.number.copyWith(fontFamily: 'Vazirmatn', fontSize: 56, color: numColor, height: 1.15),
                child: Text(text),
              ),
            ),
            Text(v == null ? 'لوکس' : 'لوکس · ${LuxMath.categoryFa(v)}', style: T.callout.copyWith(color: g.muted)),
            const SizedBox(height: 4),
            SizedBox(
              width: 260,
              child: Row(textDirection: TextDirection.ltr, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('کم', style: T.caption.copyWith(color: G.faint, fontSize: 11)),
                Text('متوسط', style: T.caption.copyWith(color: G.faint, fontSize: 11)),
                Text('زیاد', style: T.caption.copyWith(color: G.faint, fontSize: 11)),
              ]),
            ),
            const SizedBox(height: 12),
            AnimatedContainer(
              duration: Motion.d(context, Motion.medium),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: ShapeDecoration(color: bg, shape: StadiumBorder()),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
                Flexible(child: Text(label, style: T.callout.copyWith(color: fg, fontWeight: FontWeight.w700, height: 1.3))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _statsCard() {
    final g = G.of(context);
    Widget stat(String label, double? v) => Expanded(
          child: Column(children: [
            Text(label, style: T.caption.copyWith(color: G.faint)),
            Text(v == null ? '—' : fa(v), style: T.title2.copyWith(fontSize: 20, height: 1.4)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(24))),
      child: Row(children: [stat('کمترین', minV), stat('میانگین', avg), stat('بیشترین', maxV)]),
    );
  }

  /// «برای این نور»: گیاه‌های خود کاربر با داده‌ی واقعی نیازشان (فقط وقتی عدد پایدار است)
  List<Widget> _fits(double? v) {
    final g = G.of(context);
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
      Text('گیاه‌هات برای این نور', style: T.headline.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      for (final (name, id, file, p) in mine)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 14, 8),
            decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20))),
            child: Row(children: [
              PlantFigure(id, file: file, width: 42, height: 46, radius: BorderRadius.circular(12), shadow: false),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.callout.copyWith(fontWeight: FontWeight.w700)),
                  Text('${fa(p.luxTargetMin)}–${fa(p.luxTargetMax)} لوکس', style: T.caption.copyWith(color: G.faint, fontSize: 11)),
                ]),
              ),
              _verdict(v, p),
            ]),
          ),
        ),
    ];
  }

  Widget _verdict(double v, Plant p) {
    final (text, bg, fg) = v > p.luxTargetMax
        ? ('زیاده', LuxPalette.highBg, LuxPalette.highFg)
        : v >= p.luxTargetMin
            ? ('مناسب', LuxPalette.goodBg, LuxPalette.goodFg)
            : v >= p.luxMin
                ? ('سخت', LuxPalette.lowBg, LuxPalette.lowFg)
                : ('کمه', LuxPalette.highBg, LuxPalette.highFg);
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: ShapeDecoration(color: bg, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(14))),
      child: Text(text, style: T.caption.copyWith(color: fg, fontWeight: FontWeight.w800, fontSize: 11)),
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
              if (app.myPlants.isNotEmpty) Text('گیاه‌های من', style: T.footnote.copyWith(color: LuxPalette.muted)),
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
          const Text('این گوشی سنسور نور نداره', style: T.title2, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text('برای اندازه‌گیری نور با دوربین، اجازه‌ی دسترسی به دوربین لازمه. عکسی ذخیره نمی‌شه.',
              style: T.callout.copyWith(color: LuxPalette.muted), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          PrimaryButton('اجازه دادن', onRetry),
          TextButton(
            onPressed: openAppSettings,
            child: Text('باز کردن تنظیمات', style: T.callout.copyWith(color: LuxPalette.goodFg, fontWeight: FontWeight.w700)),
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
