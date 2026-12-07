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
import '../ui/glass.dart';
import '../ui/theme.dart';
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

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final top = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Positioned.fill(
          child: photo == null
              ? const DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: RadialGradient(center: Alignment(0, -0.25), radius: 1.0, colors: [Color(0xFF12291C), Color(0xFF050907)])),
                )
              : Image.file(photo!, fit: BoxFit.cover),
        ),
        if (photo != null) const Positioned.fill(child: ColoredBox(color: Color(0x59000000))),
        Positioned(
          top: top + 12,
          right: 16,
          child: GlassIconButton(
              icon: Ph.x, label: 'بستن', variant: GlassVariant.clear, onTap: () => Navigator.of(context).pop()),
        ),
        if (photo == null) _intro(context),
        if (busy) const Center(child: _LeafFrame(scanning: true)),
        if (busy) Positioned(left: 0, right: 0, bottom: 60 + MediaQuery.of(context).padding.bottom, child: Center(child: _loading())),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: (result != null && !busy)
              ? _resultSheet(context, g, result!)
              : (photo == null || !busy)
                  ? _captureBar()
                  : const SizedBox(),
        ),
      ]),
    ));
  }

  Widget _intro(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const _LeafFrame(scanning: false, child: Icon(Ph.leaf, size: 64, color: Color(0x803CF58C))),
            const SizedBox(height: 20),
            Text(cameraDenied ? 'برای عکس گرفتن، اجازه‌ی دوربین لازمه' : 'برگ یا کل گیاه رو توی کادر بگیر',
                style: T.title2.copyWith(color: Colors.white), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              cameraDenied
                  ? 'می‌تونی از گالری هم انتخاب کنی یا از تنظیمات اجازه بدی.'
                  : 'سعی کن نور محیط کافی باشه. ${fa(freeDailyScans)} شناسایی رایگان در روز داری.',
              style: T.callout.copyWith(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            if (App.I.identifier.isDemo) ...[
              const SizedBox(height: 14),
              BannerBox('شناسایی واقعی هنوز روشن نیست و نتیجه‌ها نمایشی‌اند. کلید رایگان Pl@ntNet رو در تنظیمات وارد کن.',
                  Ph.flask, BannerKind.warning, action: 'تنظیمات', onAction: () => openSettings(context)),
            ],
            if (cameraDenied)
              TextButton(onPressed: openAppSettings, child: Text('باز کردن تنظیمات', style: T.callout.copyWith(color: G.darkMode.tint))),
          ]),
        ),
      );

  Widget _loading() => Center(
        child: Glass(
          dark: true,
          radius: BorderRadius.circular(24),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)),
            const SizedBox(width: 14),
            // پیام‌های مرحله‌ای تا انتظار کوتاه‌تر حس شود
            StreamBuilder<int>(
              stream: Stream.periodic(const Duration(milliseconds: 1600), (i) => i + 1),
              builder: (_, snap) => Text(
                const ['در حال بررسی برگ‌ها…', 'تطبیق با بانک گیاهان…', 'شناسنامه‌ش داره آماده می‌شه…'][math.min(snap.data ?? 0, 2)],
                style: T.headline.copyWith(color: Colors.white),
              ),
            ),
          ]),
        ),
      );

  Widget _captureBar() => SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(30, 0, 30, 34),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          GlassIconButton(icon: Ph.images, label: 'انتخاب از گالری', dark: true, size: 56, onTap: () => _pick(ImageSource.gallery)),
          Pressable(
            label: photo == null ? 'عکس بگیر' : 'دوباره عکس بگیر',
            scale: 0.9,
            onTap: () => _pick(ImageSource.camera),
            child: Container(
              width: 86,
              height: 86,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: G.darkMode.tint,
                  boxShadow: [BoxShadow(color: G.darkMode.tint.withOpacity(0.5), blurRadius: 24)],
                ),
                child: Icon(Ph.cameraFill, color: G.darkMode.onTint, size: 30),
              ),
            ),
          ),
          GlassIconButton(icon: Ph.slidersHorizontal, label: 'تنظیمات شناسایی', dark: true, size: 56, onTap: () => openSettings(context)),
        ]),
      );

  Widget _resultSheet(BuildContext context, G g, IdResult r) {
    final List<Widget> body;
    switch (r) {
      case IdSuccess s:
        final best = s.best!;
        body = [
          if (s.demo)
            BannerBox('نتیجه‌ی نمایشی و تصادفیه، نه شناسایی واقعی. برای شناسایی واقعی کلید Pl@ntNet رو در تنظیمات بذار.',
                Ph.flask, BannerKind.warning, action: 'تنظیمات', onAction: () => openSettings(context)),
          if (s.demo) const SizedBox(height: 10),
          Text(s.isConfident ? 'ایول! پیداش کردم' : 'مطمئن نیستم؛ کدومه؟', style: T.footnote.copyWith(color: g.muted)),
          const SizedBox(height: 8),
          for (final sug in (s.isConfident ? [best] : s.suggestions)) _suggestion(context, g, sug),
          const SizedBox(height: 8),
          if (s.isConfident && best.plant != null && best.exactMatch)
            PrimaryButton('به باغچه‌م اضافه کن', () => openAddPlant(context, best.plant!.id), icon: Ph.plus),
          if (s.remainingToday != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('شناسایی‌های باقی‌مانده‌ی امروز Pl@ntNet: ${fa(s.remainingToday!)}',
                  style: T.caption.copyWith(color: g.muted), textAlign: TextAlign.center),
            ),
          TextButton(onPressed: () => _pick(ImageSource.camera), child: Text('عکس دیگه', style: T.callout.copyWith(color: g.tint))),
        ];
      case IdNoPlant _:
        body = _message(g, Ph.binoculars, 'گیاهی پیدا نکردیم',
            'شاید عکس کمی تار یا تاریک بوده. کمی نزدیک‌تر شو، نور بیشتری بده و دوباره عکس بگیر؛ از سهمیه‌ات کم نشد.');
      case IdOffline _:
        body = _message(g, Ph.wifiSlash, 'اینترنت وصل نیست',
            'عکس رو نگه داشتیم؛ وقتی وصل شدی از صفحه‌ی «امروز» دوباره امتحان کن. تا اون موقع از دانشنامه پیداش کن.');
      case IdServerDown _:
        body = _message(g, Ph.cloudSlash, 'سرور شناسایی در دسترس نیست',
            'چند دقیقه دیگه دوباره امتحان کن. از سهمیه‌ات کم نشد.');
      case IdServiceProblem e:
        body = _message(g, Ph.key, 'نتونستم شناسایی کنم', e.message);
    }
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
        decoration: ShapeDecoration(color: g.card, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(34))),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
      ),
    );
  }

  List<Widget> _message(G g, IconData icon, String title, String text) => [
        Row(children: [
          Icon(icon, color: g.muted),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: T.headline)),
        ]),
        const SizedBox(height: 6),
        Text(text, style: T.callout.copyWith(color: g.muted)),
        const SizedBox(height: 12),
        PrimaryButton('دوباره عکس بگیر', () => _pick(ImageSource.camera), icon: Ph.cameraFill),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('جستجو در دانشنامه', style: T.callout.copyWith(color: g.tint)),
        ),
      ];

  Widget _suggestion(BuildContext context, G g, Suggestion s) {
    final p = s.plant;
    final note = p == null
        ? 'هنوز در دانشنامه‌ی بَرگا نیست'
        : (!s.exactMatch ? 'گونه‌ی دقیقش در دانشنامه نیست؛ نزدیک‌ترین: ${p.nameFa} (هم‌جنس)' : null);
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: p == null ? null : () => openSpecies(context, p.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          PlantBubble(p?.id, 56, radius: 16),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p != null && s.exactMatch ? p.nameFa : (s.commonNames.isNotEmpty ? s.commonNames.first : s.scientificName),
                  style: T.headline),
              LtrText(s.scientificName + (s.family.isNotEmpty ? ' · ${s.family}' : ''),
                  style: T.footnote.copyWith(color: g.muted, fontStyle: FontStyle.italic)),
              if (note != null) Text(note, style: T.caption.copyWith(color: g.warnFg)),
            ]),
          ),
          Text('٪${fa(s.probability * 100)}', style: T.callout.copyWith(color: g.muted)),
        ]),
      ),
    );
  }
}


/// قاب برگ‌شکل دوربین با هاله‌ی سبز؛ هنگام شناسایی یک خط روشن از بالا به پایین می‌لغزد
class _LeafFrame extends StatefulWidget {
  final bool scanning;
  final Widget? child;
  const _LeafFrame({required this.scanning, this.child});

  @override
  State<_LeafFrame> createState() => _LeafFrameState();
}

class _LeafFrameState extends State<_LeafFrame> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.scanning && !Motion.reduced(context)) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final r = leafRadius(130, 26);
    return SizedBox(
      width: 260,
      height: 300,
      child: Stack(alignment: Alignment.center, children: [
        Container(
          decoration: ShapeDecoration(shape: RoundedSuperellipseBorder(borderRadius: r, side: BorderSide(color: g.tint.withOpacity(0.9), width: 2)), shadows: [BoxShadow(color: g.tint.withOpacity(0.3), blurRadius: 36)]),
        ),
        if (widget.child != null) widget.child!,
        if (widget.scanning)
          ClipRSuperellipse(
            borderRadius: r,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => Align(
                alignment: Alignment(0, -1 + 2 * Curves.easeInOut.transform(_c.value)),
                child: Container(
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: g.tint,
                    boxShadow: [BoxShadow(color: g.tint.withOpacity(0.8), blurRadius: 16, spreadRadius: 2)],
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
