import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app.dart';
import 'kit.dart';
import 'theme.dart';

/// آشنایی کوتاه با یک امکان (نورسنج، زون سرمایی): بار اول خودکار، بعد از دکمه‌ی راهنما.
/// بالای صفحه یک صحنه‌ی تیره با پیش‌نمایش واقعی از همان امکان، پایین یک تیتر و یک جمله.
class IntroPage {
  final Widget visual;
  final String title, body;

  /// اسم امکان، بالای تیتر (مثلاً «نورسنج»)
  final String tag;
  const IntroPage(this.visual, this.title, this.body, {this.tag = ''});
}

class FeatureIntro extends StatefulWidget {
  final List<IntroPage> pages;
  final String doneLabel;
  const FeatureIntro({super.key, required this.pages, this.doneLabel = 'شروع'});

  /// فقط بار اول نشان بده؛ کلید در تنظیمات محلی ذخیره می‌شود
  static Future<void> once(BuildContext context, String key, List<IntroPage> pages, {String doneLabel = 'شروع'}) async {
    final sp = App.I.prefs.sp;
    if (sp.getBool('intro_$key') ?? false) return;
    await sp.setBool('intro_$key', true);
    if (!context.mounted) return;
    await show(context, pages, doneLabel: doneLabel);
  }

  static Future<void> show(BuildContext context, List<IntroPage> pages, {String doneLabel = 'شروع'}) =>
      Navigator.of(context).push(PageRouteBuilder(
        opaque: true,
        transitionDuration: Motion.d(context, const Duration(milliseconds: 420)),
        pageBuilder: (_, __, ___) => FeatureIntro(pages: pages, doneLabel: doneLabel),
        transitionsBuilder: (_, a, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween(begin: 0.97, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      ));

  @override
  State<FeatureIntro> createState() => _FeatureIntroState();
}

class _FeatureIntroState extends State<FeatureIntro> {
  final _pc = PageController();
  double pos = 0;

  int get page => pos.round();
  bool get last => page == widget.pages.length - 1;

  @override
  void initState() {
    super.initState();
    _pc.addListener(() => setState(() => pos = _pc.page ?? 0));
  }

  void _next() {
    HapticFeedback.lightImpact();
    if (last) {
      Navigator.of(context).pop();
    } else {
      _pc.nextPage(duration: Motion.d(context, const Duration(milliseconds: 460)), curve: Curves.easeInOutCubic);
    }
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    final n = widget.pages.length;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: K.bg,
          body: Stack(children: [
            Column(children: [
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: n,
                itemBuilder: (_, i) {
                  final p = widget.pages[i];
                  // فاصله‌ی این صفحه از وسط؛ برای حرکت ملایم تصویر و متن
                  final d = (pos - i).clamp(-1.0, 1.0);
                  final fade = 1 - d.abs();
                  return Column(children: [
                    Expanded(
                      flex: 11,
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(8, 0, 8, 0),
                        padding: EdgeInsets.only(top: pad.top + 56),
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF1B4330), K.night],
                          ),
                        ),
                        child: Opacity(
                          opacity: fade,
                          child: Transform.translate(
                            offset: Offset(d * 40, 0),
                            child: Center(child: Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 28), child: p.visual)),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 6,
                      child: Opacity(
                        opacity: fade,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(28, 26, 28, 0),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            if (p.tag.isNotEmpty) Text(p.tag, style: KT.xb.copyWith(color: K.primaryStrong, letterSpacing: 0.2)),
                            const SizedBox(height: 6),
                            Text(p.title, style: KT.h2),
                            const SizedBox(height: 8),
                            Text(p.body, style: KT.p.copyWith(color: K.mutedFg, fontSize: 15)),
                          ]),
                        ),
                      ),
                    ),
                  ]);
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, pad.bottom + 18),
              child: KButton(last ? widget.doneLabel : 'بعدی', _next),
            ),
            ]),
            // نوار پیشرفت به سبک استوری + رد شدن
            Positioned(
              top: pad.top + 12,
              left: 24,
              right: 24,
              child: Row(children: [
                for (var i = 0; i < n; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: (pos - i + 1).clamp(0.0, 1.0),
                        minHeight: 3,
                        backgroundColor: K.cream.withOpacity(0.18),
                        valueColor: const AlwaysStoppedAnimation(K.cream),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 14),
                KTap(
                  label: 'بستن',
                  onTap: () => Navigator.of(context).pop(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                    child: Text(last ? 'بستن' : 'رد شدن', style: KT.sm.copyWith(color: K.cream.withOpacity(0.8), height: 1.2)),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
