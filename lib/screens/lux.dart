import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/app.dart';
import '../data/plant.dart';
import '../native.dart';
import '../routes.dart';
import '../ui/glass.dart';
import '../ui/leaf.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../util/lux_math.dart';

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
    final top = MediaQuery.of(context).padding.top;
    final t = subject.target;
    final v = value;
    final status = (v != null && t != null) ? LuxMath.status(v, t) : null;

    return Scaffold(
      backgroundColor: LuxPalette.bg,
      body: Stack(children: [
        // زمینه‌ی تیره با ته‌رنگ سبز ملایم
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(center: Alignment(0, -0.45), radius: 0.9, colors: [Color(0x26FFB547), Color(0xFF0B110E)]),
            ),
          ),
        ),
        if (cameraDenied)
          _CameraDenied(onRetry: _start)
        else
          ListView(
            padding: EdgeInsets.fromLTRB(16, top + 76, 16, widget.fromTab ? tabBarSpace(context) + 64 : 130),
            children: [
              _bigNumber(v, status),
              const SizedBox(height: 28),
              _rangeCard(v, t),
              const SizedBox(height: 14),
              Center(
                child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(useCamera ? 'تخمین با دوربین · ' : 'سنسور نور گوشی · ', style: T.footnote.copyWith(color: LuxPalette.muted)),
                  GestureDetector(
                    onTap: () => openCalibration(context),
                    child: Text('کالیبره کن', style: T.footnote.copyWith(color: LuxPalette.green, fontWeight: FontWeight.w700)),
                  ),
                  if (sensor) ...[
                    Text(' · ', style: T.footnote.copyWith(color: LuxPalette.muted)),
                    GestureDetector(
                      onTap: () {
                        setState(() => useCamera = !useCamera);
                        _start();
                      },
                      child: Text(useCamera ? 'برگشت به سنسور' : 'با دوربین بسنج',
                          style: T.footnote.copyWith(color: LuxPalette.green, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ]),
              ),
              if (useCamera) ...[
                const SizedBox(height: 10),
                Text('عدد دوربین تخمینیه. برای دقت بیشتر، یک بار با لوکس‌متر دیگه کالیبره کن.',
                    textAlign: TextAlign.center, style: T.footnote.copyWith(color: LuxPalette.muted)),
              ],
            ],
          ),

        // کنترل‌های شیشه‌ای بالا
        Positioned(
          top: top + 12,
          left: 16,
          right: 16,
          child: Row(children: [
            if (!widget.fromTab)
              GlassIconButton(icon: Icons.arrow_back_rounded, label: 'بازگشت', dark: true, onTap: () => Navigator.of(context).pop())
            else
              const SizedBox(width: 44),
            const Spacer(),
            Glass(
              dark: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: (widget.plantId != null) ? null : _pickSubject,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (subject.speciesId != null) ...[PlantBubble(subject.speciesId, 32), const SizedBox(width: 8)],
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 150),
                        child: Text(subject.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: T.callout.copyWith(color: Colors.white, fontWeight: FontWeight.w600, height: 1.2)),
                      ),
                      if (widget.plantId == null) const Icon(Icons.expand_more_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 6),
                    ]),
                  ),
                ),
              ),
            ),
            const Spacer(),
            GlassIconButton(icon: Icons.help_outline_rounded, label: 'راهنما', dark: true, onTap: _guide),
          ]),
        ),

        // نوار شیشه‌ای پایین: ثابت نگه‌داشتن + ذخیره (فقط وقتی از تب نیامده‌ایم؛ در تب، تب‌بار آن‌جاست)
        if (!widget.fromTab)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GlassBottomBar(dark: true, children: [
              FillCircleButton(
                icon: held ? Icons.play_arrow_rounded : Icons.pause_rounded,
                label: held ? 'ادامه‌ی اندازه‌گیری' : 'ثابت نگه‌داشتن عدد',
                dark: true,
                onTap: () => setState(() => held = !held),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TintedCapsule(
                  text: subject.myPlantId != null ? 'ذخیره برای ${subject.title}' : 'برای ذخیره، گیاه رو انتخاب کن',
                  color: LuxPalette.green,
                  textColor: Colors.black,
                  expand: true,
                  onTap: (subject.myPlantId != null && (avg ?? v) != null) ? _save : null,
                ),
              ),
            ]),
          )
        else
          Positioned(
            left: 16,
            right: 16,
            bottom: tabBarSpace(context) - 4,
            child: Center(
              child: Glass(
                dark: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: () => setState(() => held = !held),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(held ? Icons.play_arrow_rounded : Icons.pause_rounded, color: Colors.white, size: 20),
                        const SizedBox(width: 6),
                        Text(held ? 'ادامه' : 'ثابت کن', style: T.callout.copyWith(color: Colors.white, height: 1.2)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _bigNumber(double? v, LuxStatus? status) {
    final numColor = switch (status) {
      LuxStatus.low || LuxStatus.dark => LuxPalette.lowNum,
      LuxStatus.high => LuxPalette.highFg,
      _ => const Color(0xFFEEF5F0),
    };
    final text = v == null
        ? '…'
        : capped
            ? '${fa(v)}+'
            : useCamera
                ? '≈${fa(v)}'
                : fa(v);
    final (label, bg, fg, icon) = v == null
        ? ('در حال خواندن…', LuxPalette.card, LuxPalette.muted, null)
        : held
            ? ('ثابت شد', LuxPalette.card, Colors.white, Icons.pause_rounded)
            : !stable
                ? ('گوشی رو ثابت نگه دار…', LuxPalette.card, const Color(0xFFD4DED7), null)
                : capped
                    ? ('بیشتر از سقف سنسور', LuxPalette.card, const Color(0xFFD4DED7), null)
                    : switch (status) {
                        LuxStatus.dark => ('خیلی تاریکه؛ مناسب هیچ گیاهی نیست', LuxPalette.lowBg, LuxPalette.lowFg, null),
                        LuxStatus.good => ('مناسبه، همین‌جا بمونه', LuxPalette.goodBg, LuxPalette.green, Icons.check_rounded),
                        LuxStatus.low => ('کم‌نوره', LuxPalette.lowBg, LuxPalette.lowFg, Icons.arrow_downward_rounded),
                        LuxStatus.high => ('نور زیاده', LuxPalette.highBg, LuxPalette.highFg, Icons.arrow_upward_rounded),
                        null => (LuxMath.categoryFa(v), LuxPalette.card, LuxPalette.green, null),
                      };
    return Column(children: [
      SizedBox(
        height: 236,
        child: Stack(alignment: Alignment.topCenter, children: [
          Positioned(top: 0, child: LightDial(lux: v, target: subject.target, width: 320, stroke: 20, detailed: true)),
          Positioned(
            top: 92,
            left: 60,
            right: 60,
            child: Column(children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                _LiveDot(active: v != null && !held),
                const SizedBox(width: 6),
                Text(held ? 'ثابت' : 'زنده', style: T.caption.copyWith(color: LuxPalette.muted)),
              ]),
              FittedBox(
                child: AnimatedDefaultTextStyle(
                  duration: Motion.d(context, Motion.medium),
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 64, fontWeight: FontWeight.w900, color: numColor, height: 1.1),
                  child: Text(text),
                ),
              ),
              Text('لوکس', style: T.callout.copyWith(color: LuxPalette.muted, fontWeight: FontWeight.w600)),
            ]),
          ),
          Positioned(
            top: 196,
            left: 30,
            right: 30,
            child: Row(textDirection: TextDirection.ltr, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('کم', style: T.caption.copyWith(color: LuxPalette.muted)),
              Text('متوسط', style: T.caption.copyWith(color: LuxPalette.muted)),
              Text('زیاد', style: T.caption.copyWith(color: LuxPalette.muted)),
            ]),
          ),
        ]),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
          Flexible(child: Text(label, style: T.headline.copyWith(color: fg, height: 1.3))),
        ]),
      ),
    ]);
  }

  Widget _rangeCard(double? v, LuxTarget? t) {
    final pos = v == null ? null : LuxMath.barPosition(v);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(color: const Color(0xCC1C1C1E), borderRadius: sectionRadius),
      child: Column(children: [
        SizedBox(
          height: 36,
          child: LayoutBuilder(builder: (c, box) {
            final w = box.maxWidth;
            // نوار لگاریتمی: راست = کم‌نور، چپ = پرنور (راست‌به‌چپ)
            double x(double f) => w - f * w;
            return Stack(clipBehavior: Clip.none, children: [
              Positioned(
                left: 0,
                right: 0,
                top: 14,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(colors: [Color(0xFFFFD60A), Color(0xFF8E8E93), Color(0xFF3A3A3C)], stops: [0, 0.4, 1]),
                  ),
                ),
              ),
              if (t != null)
                Positioned(
                  left: x(LuxMath.barPosition(t.max.toDouble())),
                  width: (LuxMath.barPosition(t.max.toDouble()) - LuxMath.barPosition(t.min.toDouble())) * w,
                  top: 9,
                  child: Container(
                    height: 18,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: LuxPalette.green, width: 2)),
                  ),
                ),
              if (pos != null)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 250),
                  left: x(pos) - 14,
                  top: 4,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 8)]),
                  ),
                ),
            ]);
          }),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Text('کم‌نور', style: T.footnote.copyWith(color: LuxPalette.muted)),
          const Spacer(),
          if (t != null) Text('${fa(t.min)} تا ${fa(t.max)}', style: T.footnote.copyWith(color: LuxPalette.green)),
          const Spacer(),
          Text('پرنور', style: T.footnote.copyWith(color: LuxPalette.muted)),
        ]),
        const Divider(color: Color(0x99545458), height: 24),
        Row(children: [
          _stat('کمترین', minV),
          _stat('میانگین', avg),
          _stat('بیشترین', maxV),
        ]),
      ]),
    );
  }

  Widget _stat(String label, double? v) => Expanded(
        child: Column(children: [
          Text(label, style: T.footnote.copyWith(color: LuxPalette.muted)),
          Text(v == null ? '—' : fa(v), style: T.title2.copyWith(color: Colors.white, fontSize: 20)),
        ]),
      );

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
      backgroundColor: LuxPalette.card,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.75),
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
              Text('نور رو برای چی بسنجیم؟', style: T.headline.copyWith(color: Colors.white)),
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
                  title: Text(s.title, style: T.bodyMedium.copyWith(color: Colors.white)),
                  subtitle: Text('≈ ${fa(s.target!.min)}–${fa(s.target!.max)} لوکس', style: T.footnote.copyWith(color: LuxPalette.muted)),
                  onTap: () => _select(c, s),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('بدون هدف', style: T.bodyMedium.copyWith(color: Colors.white)),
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
        title: Text(title, style: T.bodyMedium.copyWith(color: Colors.white)),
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
      backgroundColor: LuxPalette.card,
      showDragHandle: true,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('برای عدد دقیق‌تر', style: T.headline.copyWith(color: Colors.white)),
              const SizedBox(height: 10),
              for (var i = 0; i < tips.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(fa(i + 1), style: T.headline.copyWith(color: LuxPalette.green)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(tips[i], style: T.callout.copyWith(color: const Color(0xFFD4DED7)))),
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
          const Icon(Icons.photo_camera_outlined, size: 48, color: LuxPalette.green),
          const SizedBox(height: 12),
          Text('این گوشی سنسور نور نداره', style: T.title2.copyWith(color: Colors.white), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text('برای اندازه‌گیری نور با دوربین، اجازه‌ی دسترسی به دوربین لازمه. عکسی ذخیره نمی‌شه.',
              style: T.callout.copyWith(color: LuxPalette.muted), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          TintedCapsule(text: 'اجازه دادن', color: LuxPalette.green, textColor: Colors.black, onTap: onRetry),
          TextButton(
            onPressed: openAppSettings,
            child: Text('باز کردن تنظیمات', style: T.callout.copyWith(color: LuxPalette.green, fontWeight: FontWeight.w700)),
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
