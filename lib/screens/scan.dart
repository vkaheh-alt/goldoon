import 'dart:math' as math;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config.dart';
import '../data/app.dart';
import '../identify.dart';
import '../routes.dart';
import '../ui/art.dart';
import '../ui/kit.dart';
import '../ui/theme.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../ui/ph.dart';

/// شناسایی گیاه با عکس: گرفتن عکس → «در حال شناسایی» → نتیجه (مطمئن / نامطمئن / گیاه نیست / آفلاین / خطای سرور)
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  File? photo;
  IdResult? result;
  bool busy = false;
  bool cameraDenied = false;

  Future<void> _pick(ImageSource source) async {
    final app = App.I;
    if (!app.prefs.subscribed && app.prefs.scansToday() >= freeDailyScans) {
      await openPaywall(context, 'scan');
      return;
    }
    if (source == ImageSource.camera) {
      final st = await Permission.camera.request();
      if (!st.isGranted) {
        setState(() => cameraDenied = true);
        return;
      }
    }
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1280, imageQuality: 85);
    if (x == null) return;
    setState(() {
      cameraDenied = false;
      photo = File(x.path);
      result = null;
      busy = true;
    });
    final r = await app.identifier.identify(photo!);
    if (r is IdSuccess) app.prefs.registerScan();
    if (r is IdOffline) {
      app.prefs.pendingPhotos = [...app.prefs.pendingPhotos, x.path];
      app.touch();
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      result = r;
    });
  }

  int pickIndex = 0;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: K.nightDeep,
        body: Stack(children: [
          Positioned.fill(
            child: photo == null
                ? const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(center: Alignment(0, -0.3), radius: 1.1, colors: [Color(0xFF1F4A37), K.night, K.nightDeep]),
                    ),
                  )
                : Image.file(photo!, fit: BoxFit.cover),
          ),
          if (photo != null) const Positioned.fill(child: ColoredBox(color: Color(0x4D000000))),
          // نوار بالا
          Positioned(
            top: top + 8,
            left: 16,
            right: 16,
            child: Row(children: [
              _glassBtn(Ph.x, 'بستن', () => Navigator.of(context).pop()),
              const Spacer(),
              _glassBtn(Ph.slidersHorizontal, 'تنظیمات شناسایی', () => openSettings(context)),
              const SizedBox(width: 10),
              const KHomeButton(glass: true),
            ]),
          ),
          if (result == null || busy) ...[
            Positioned(
              top: top + 70,
              left: 0,
              right: 0,
              child: Center(
                child: _chip(busy
                    ? 'دارم برگ‌ها رو بررسی می‌کنم…'
                    : cameraDenied
                        ? 'برای عکس گرفتن، اجازه‌ی دوربین لازمه'
                        : 'کل گیاه رو تو کادر بیار، تو نور خوب'),
              ),
            ),
            Center(child: _ScanFrame(scanning: busy)),
          ],
          if (photo == null && !busy)
            Positioned(
              left: 24,
              right: 24,
              top: MediaQuery.of(context).size.height * 0.5 + 180,
              child: Column(children: [
                Text('${fa(freeDailyScans)} شناسایی رایگان در روز', textAlign: TextAlign.center, style: KT.x.copyWith(color: Colors.white70)),
                if (App.I.identifier.isDemo) ...[
                  const SizedBox(height: 10),
                  KNote('شناسایی واقعی هنوز روشن نیست و نتیجه‌ها نمایشی‌اند.', icon: Ph.flask, tone: Tone.sun, action: 'تنظیمات', onAction: () => openSettings(context)),
                ],
                if (cameraDenied)
                  TextButton(onPressed: openAppSettings, child: Text('باز کردن تنظیمات', style: KT.sb.copyWith(color: K.leafBright))),
              ]),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: (result != null && !busy)
                ? _resultSheet(context, result!)
                : busy
                    ? _loading()
                    : _captureBar(),
          ),
        ]),
      ),
    );
  }

  Widget _glassBtn(IconData icon, String label, VoidCallback onTap) => KTap(
        label: label,
        scale: 0.9,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: Colors.black.withOpacity(0.35), shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      );

  Widget _chip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: ShapeDecoration(color: const Color(0xB30D1A14), shape: kShape(16)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(text, style: KT.sm.copyWith(color: Colors.white)),
          const SizedBox(width: 8),
          const Icon(Ph.leaf, size: 16, color: K.leafBright),
        ]),
      );

  Widget _loading() => SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 200,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: const LinearProgressIndicator(minHeight: 6, color: K.leafBright, backgroundColor: Color(0x33FFFFFF)),
            ),
          ),
          const SizedBox(height: 10),
          StreamBuilder<int>(
            stream: Stream.periodic(const Duration(milliseconds: 1600), (i) => i + 1),
            builder: (_, snap) => Text(
              const ['معمولاً کمتر از ۵ ثانیه', 'تطبیق با بانک گیاهان…', 'شناسنامه‌ش داره آماده می‌شه…'][math.min(snap.data ?? 0, 2)],
              style: KT.x.copyWith(color: Colors.white),
            ),
          ),
        ]),
      );

  Widget _captureBar() => SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(24, 0, 24, 30),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // حالت‌ها: شناسایی، سلامت، نورسنج
          Container(
            padding: const EdgeInsets.all(4),
            decoration: ShapeDecoration(color: Colors.black.withOpacity(0.4), shape: kShape(18)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              _mode('شناسایی', true, null),
              _mode('سلامت', false, () => openDiagnose(context)),
              _mode('نورسنج', false, () => openLux(context)),
            ]),
          ),
          const SizedBox(height: 18),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _roundGlass(Ph.images, 'انتخاب از گالری', () => _pick(ImageSource.gallery)),
            KTap(
              label: photo == null ? 'عکس بگیر' : 'دوباره عکس بگیر',
              scale: 0.9,
              onTap: () => _pick(ImageSource.camera),
              child: Container(
                width: 80,
                height: 80,
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
                child: const DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: K.leafBright)),
              ),
            ),
            _roundGlass(Ph.question, 'راهنما', () => showKSheet(context, (c) => _help())),
          ]),
        ]),
      );

  Widget _help() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('برای شناسایی دقیق‌تر', style: KT.h3.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        for (final t in ['کل گیاه یا یه برگ سالم و واضح رو وسط کادر بذار', 'پس‌زمینه‌ی شلوغ رو کم کن', 'از نور پنجره استفاده کن، نه فلاش'])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Container(width: 22, height: 22, decoration: ShapeDecoration(color: K.leafSubtle, shape: kShape(7)), child: const Icon(Ph.check, size: 13, color: K.leaf)),
              const SizedBox(width: 10),
              Expanded(child: Text(t, style: KT.s)),
            ]),
          ),
      ]);

  Widget _mode(String t, bool on, VoidCallback? onTap) => KTap(
        label: t,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: ShapeDecoration(color: on ? K.leafBright : Colors.transparent, shape: kShape(14)),
          child: Text(t, style: (on ? KT.sb : KT.sm).copyWith(color: on ? K.night : Colors.white, height: 1.2)),
        ),
      );

  Widget _roundGlass(IconData icon, String label, VoidCallback onTap) => KTap(
        label: label,
        scale: 0.9,
        onTap: onTap,
        child: Container(
          width: 52,
          height: 52,
          decoration: ShapeDecoration(color: Colors.white.withOpacity(0.16), shape: kShape(16)),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      );

  Widget _resultSheet(BuildContext context, IdResult r) {
    final List<Widget> body;
    switch (r) {
      case IdSuccess s:
        final best = s.best!;
        final list = s.isConfident ? [best] : s.suggestions;
        final chosen = list[pickIndex.clamp(0, list.length - 1)];
        if (s.isConfident) {
          final p = best.plant;
          body = [
            if (s.demo) ...[
              KNote('نتیجه‌ی نمایشی و تصادفیه، نه شناسایی واقعی.', icon: Ph.flask, tone: Tone.sun, action: 'تنظیمات', onAction: () => openSettings(context)),
              const SizedBox(height: 12),
            ],
            Row(children: [
              PopOutPlant(p?.id, size: 72, tile: K.leafSubtle),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  KTag('٪${fa(best.probability * 100)} مطمئنم', tone: Tone.leaf, icon: Ph.sealCheck),
                  const SizedBox(height: 4),
                  Text(p != null && best.exactMatch ? p.nameFa : (best.commonNames.isNotEmpty ? best.commonNames.first : best.scientificName), style: KT.h1),
                  LtrText(best.scientificName + (best.family.isNotEmpty ? ' · ${best.family}' : ''), style: KT.x.copyWith(color: K.mutedFg, fontStyle: FontStyle.italic)),
                ]),
              ),
            ]),
            if (p != null) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, children: [
                KTag(p.lightFa, tone: Tone.sun, icon: Ph.sunDim),
                KTag('آب هر ~${fa(p.waterDaysSummer)} روز', tone: Tone.water, icon: Ph.drop),
                KTag(p.petToxicity == 'TOXIC' ? 'سمی برای پت' : p.petToxicity == 'NON_TOXIC' ? 'امن برای پت' : 'سمیت نامشخص',
                    tone: p.petToxicity == 'TOXIC' ? Tone.clay : p.petToxicity == 'NON_TOXIC' ? Tone.leaf : Tone.neutral, icon: Ph.pawPrintFill),
              ]),
              if (p.descriptionFa.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(p.descriptionFa, maxLines: 3, overflow: TextOverflow.ellipsis, style: KT.s.copyWith(color: K.mutedFg)),
              ],
            ],
            if (!best.exactMatch && p != null) ...[
              const SizedBox(height: 8),
              KNote('گونه‌ی دقیقش در دانشنامه نیست؛ نزدیک‌ترین: ${p.nameFa}', icon: Ph.info, tone: Tone.sun),
            ],
            const SizedBox(height: 16),
            Row(children: [
              KButton('این نیست', () => setState(() => result = IdSuccess(s.suggestions.length > 1 ? s.suggestions : [best], demo: s.demo, forceUnsure: true)),
                  variant: KVariant.outline, expand: false),
              const SizedBox(width: 10),
              Expanded(
                child: KButton('اضافه به باغچه', p != null && best.exactMatch ? () => openAddPlant(context, p.id) : null, icon: Ph.plus),
              ),
            ]),
          ];
        } else {
          body = [
            if (s.demo) ...[
              KNote('نتیجه‌ی نمایشی و تصادفیه، نه شناسایی واقعی.', icon: Ph.flask, tone: Tone.sun),
              const SizedBox(height: 12),
            ],
            const Align(alignment: AlignmentDirectional.centerStart, child: KTag('مطمئن نیستم', tone: Tone.sun, icon: Ph.question)),
            const SizedBox(height: 6),
            Text('کدوم یکیه؟', style: KT.h2),
            Text('چند گزینه‌ی نزدیک پیدا کردم. برگ‌ها رو مقایسه کن.', style: KT.s.copyWith(color: K.mutedFg)),
            const SizedBox(height: 12),
            for (var i = 0; i < list.length; i++) ...[
              KTap(
                label: list[i].scientificName,
                onTap: () => setState(() => pickIndex = i),
                child: AnimatedContainer(
                  duration: Motion.d(context, Motion.fast),
                  padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
                  decoration: ShapeDecoration(color: K.card, shape: kShape(20, side: i == pickIndex ? K.primary : K.border, width: i == pickIndex ? 2 : 1)),
                  child: Row(children: [
                    PopOutPlant(list[i].plant?.id, size: 52, tile: K.leafSubtle),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(list[i].plant?.nameFa ?? (list[i].commonNames.isNotEmpty ? list[i].commonNames.first : list[i].scientificName), style: KT.sb),
                        LtrText(list[i].scientificName, style: KT.x.copyWith(color: K.mutedFg, fontStyle: FontStyle.italic)),
                      ]),
                    ),
                    Text('٪${fa(list[i].probability * 100)}', style: KT.pb.copyWith(color: i == pickIndex ? K.leaf : K.mutedFg)),
                  ]),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Center(
              child: TextButton.icon(
                onPressed: () => openAskCommunity(context, photoPath: photo?.path),
                icon: const Icon(Ph.chatCircleDots, size: 16, color: K.leaf),
                label: Text('هیچکدوم نیست؟ از جامعه بپرس', style: KT.sb.copyWith(color: K.leaf)),
              ),
            ),
            KButton(
              chosen.plant != null ? 'همین ${chosen.plant!.nameFa}ه · ادامه' : 'این گیاه در دانشنامه نیست',
              chosen.plant != null ? () => openAddPlant(context, chosen.plant!.id) : null,
            ),
          ];
        }
        if (s.remainingToday != null) {
          body.add(Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('شناسایی‌های باقی‌مانده‌ی امروز: ${fa(s.remainingToday!)}', style: KT.x.copyWith(color: K.mutedFg), textAlign: TextAlign.center),
          ));
        }
      case IdNoPlant _:
        body = _message(Ph.binoculars, Tone.clay, 'اینجا گیاهی ندیدم',
            'شاید گلدون خالیه یا گیاه خیلی دوره. گیاه رو وسط کادر بذار، پس‌زمینه‌ی شلوغ رو کم کن و از نور پنجره استفاده کن. از سهمیه‌ات کم نشد.');
      case IdOffline _:
        body = _artMessage('err_offline', const StatusPill('بدون اتصال', icon: Ph.wifiSlash, bg: K.destructiveSubtle, fg: K.destructive),
            'اینترنتت قطع شده', 'عکس رو نگه داشتم؛ وقتی وصل شدی از صفحه‌ی «امروز» دوباره امتحان کن. تا اون موقع از دانشنامه پیداش کن.');
      case IdServerDown _:
        body = _artMessage('err_general', const StatusPill('سرور در دسترس نیست', icon: Ph.cloudSlash, bg: K.sunSubtle, fg: K.sun),
            'یه آفت افتاد به کارمون!', 'سرور شناسایی الان جواب نمی‌ده. چند دقیقه دیگه دوباره امتحان کن. از سهمیه‌ات کم نشد.');
      case IdServiceProblem e:
        body = _message(Ph.key, Tone.clay, 'نتونستم شناسایی کنم', e.message);
    }
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
      decoration: const ShapeDecoration(color: K.bg, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32)))),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + (bottom > 0 ? bottom : 12)),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 40, height: 5, decoration: ShapeDecoration(color: K.border, shape: const StadiumBorder()))),
          const SizedBox(height: 14),
          ...body,
        ]),
      ),
    );
  }

  List<Widget> _artMessage(String art, Widget pill, String title, String text) => [
        ArtState(
          fill: false,
          artHeight: 190,
          art: art,
          pill: pill,
          title: title,
          body: text,
          actions: [
            PillButton('دوباره عکس بگیر', () => _pick(ImageSource.camera), icon: Ph.arrowCounterClockwise),
            PillButton('جستجو در دانشنامه', () => Navigator.of(context).pop(), outline: true, height: 52),
          ],
        ),
      ];

  List<Widget> _message(IconData icon, Tone tone, String title, String text) => [
        Align(alignment: AlignmentDirectional.centerStart, child: KGlyph(icon, tone: tone, size: 56)),
        const SizedBox(height: 12),
        Text(title, style: KT.h2),
        const SizedBox(height: 4),
        Text(text, style: KT.s.copyWith(color: K.mutedFg)),
        const SizedBox(height: 16),
        KButton('دوباره عکس بگیر', () => _pick(ImageSource.camera), icon: Ph.arrowCounterClockwise),
        const SizedBox(height: 6),
        KButton('جستجو در دانشنامه', () => Navigator.of(context).pop(), variant: KVariant.ghost, size: KSize.lg),
      ];
}

/// قاب اسکن: گوشه‌های گرد روشن؛ هنگام شناسایی یک نوار روشن از بالا به پایین می‌لغزد
class _ScanFrame extends StatefulWidget {
  final bool scanning;
  const _ScanFrame({required this.scanning});

  @override
  State<_ScanFrame> createState() => _ScanFrameState();
}

class _ScanFrameState extends State<_ScanFrame> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.scanning && !Motion.reduced(context)) {
      _c.repeat(reverse: true);
    } else {
      _c.stop();
    }
  }

  @override
  void didUpdateWidget(_ScanFrame old) {
    super.didUpdateWidget(old);
    didChangeDependencies();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      height: 340,
      child: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: _CornersPainter())),
        if (widget.scanning)
          ClipRRect(
            borderRadius: BorderRadius.circular(36),
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => Align(
                alignment: Alignment(0, -1 + 2 * Curves.easeInOut.transform(_c.value)),
                child: Container(
                  height: 80,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x0074C69D), Color(0x8074C69D)]),
                    border: Border(bottom: BorderSide(color: K.leafBright, width: 2)),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _CornersPainter extends CustomPainter {
  const _CornersPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = K.leafBright
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const r = 36.0, l = 46.0;
    final path = Path()
      // بالا-راست
      ..moveTo(s.width - l - r, 0)
      ..lineTo(s.width - r, 0)
      ..arcToPoint(Offset(s.width, r), radius: const Radius.circular(r))
      ..lineTo(s.width, r + l)
      // بالا-چپ
      ..moveTo(l + r, 0)
      ..lineTo(r, 0)
      ..arcToPoint(Offset(0, r), radius: const Radius.circular(r), clockwise: false)
      ..lineTo(0, r + l)
      // پایین-چپ
      ..moveTo(0, s.height - r - l)
      ..lineTo(0, s.height - r)
      ..arcToPoint(Offset(r, s.height), radius: const Radius.circular(r), clockwise: false)
      ..lineTo(r + l, s.height)
      // پایین-راست
      ..moveTo(s.width, s.height - r - l)
      ..lineTo(s.width, s.height - r)
      ..arcToPoint(Offset(s.width - r, s.height), radius: const Radius.circular(r))
      ..lineTo(s.width - r - l, s.height);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_CornersPainter o) => false;
}
