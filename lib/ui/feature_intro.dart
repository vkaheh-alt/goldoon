import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app.dart';
import '../util/fa.dart';
import 'kit.dart';
import 'ph.dart';
import 'theme.dart';

/// آشنایی کوتاه با یک امکان (نورسنج، زون سرمایی): چند صفحه‌ی تصویر + متن، بار اول خودکار، بعد از دکمه‌ی راهنما.
class IntroPage {
  final Widget visual;
  final String title, body;
  const IntroPage(this.visual, this.title, this.body);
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
        transitionDuration: Motion.d(context, const Duration(milliseconds: 380)),
        pageBuilder: (_, __, ___) => FeatureIntro(pages: pages, doneLabel: doneLabel),
        transitionsBuilder: (_, a, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      ));

  @override
  State<FeatureIntro> createState() => _FeatureIntroState();
}

class _FeatureIntroState extends State<FeatureIntro> {
  final _pc = PageController();
  int page = 0;

  bool get last => page == widget.pages.length - 1;

  void _next() {
    HapticFeedback.lightImpact();
    if (last) {
      Navigator.of(context).pop();
    } else {
      _pc.nextPage(duration: Motion.d(context, const Duration(milliseconds: 420)), curve: Curves.easeInOutCubic);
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: K.bg,
        body: Padding(
          padding: EdgeInsets.fromLTRB(20, pad.top + 8, 20, pad.bottom + 16),
          child: Column(children: [
            Row(children: [
              Text('${fa(page + 1)} از ${fa(widget.pages.length)}', style: KT.xm.copyWith(color: K.mutedFg)),
              const Spacer(),
              if (!last)
                TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('رد شدن', style: KT.sb.copyWith(color: K.mutedFg))),
            ]),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: widget.pages.length,
                onPageChanged: (i) => setState(() => page = i),
                itemBuilder: (_, i) {
                  final p = widget.pages[i];
                  return Column(children: [
                    Expanded(child: Center(child: p.visual)),
                    const SizedBox(height: 20),
                    Text(p.title, style: KT.h1, textAlign: TextAlign.center),
                    const SizedBox(height: 10),
                    Text(p.body, style: KT.s.copyWith(color: K.mutedFg, height: 1.8), textAlign: TextAlign.center),
                    const SizedBox(height: 18),
                  ]);
                },
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < widget.pages.length; i++)
                AnimatedContainer(
                  duration: Motion.d(context, Motion.medium),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == page ? 22 : 8,
                  height: 8,
                  decoration: ShapeDecoration(color: i == page ? K.primary : K.border, shape: const StadiumBorder()),
                ),
            ]),
            const SizedBox(height: 18),
            KButton(last ? widget.doneLabel : 'بعدی', _next, icon: last ? null : Ph.arrowLeft),
          ]),
        ),
      ),
    );
  }
}

// ───────────── تصویرها ─────────────

/// قاب گرد تصویر هر صفحه
class IntroStage extends StatelessWidget {
  final Color color;
  final Widget child;
  const IntroStage({super.key, required this.color, required this.child});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300, maxHeight: 300),
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: ShapeDecoration(color: color, shape: kShape(40)),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(24),
            child: child,
          ),
        ),
      );
}

/// نوار سه‌بخشی «کم / مناسب / زیاد» با نشانگر
class IntroRangeBar extends StatelessWidget {
  final double at; // ۰ تا ۱
  final List<(String, Color)> parts;
  const IntroRangeBar({super.key, required this.at, required this.parts});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, c) {
        return SizedBox(
          height: 70,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              left: 0,
              right: 0,
              top: 24,
              height: 16,
              child: Row(children: [
                for (var i = 0; i < parts.length; i++)
                  Expanded(
                    child: Container(
                      margin: EdgeInsets.only(left: i == parts.length - 1 ? 0 : 3),
                      decoration: ShapeDecoration(color: parts[i].$2, shape: const StadiumBorder()),
                    ),
                  ),
              ]),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 46,
              child: Row(children: [
                for (final p in parts) Expanded(child: Text(p.$1, textAlign: TextAlign.center, style: KT.x.copyWith(color: K.mutedFg))),
              ]),
            ),
            // در راست‌به‌چپ، «at» از راست اندازه گرفته می‌شود
            Positioned(
              right: (c.maxWidth - 26) * at,
              top: 14,
              child: Container(
                width: 26,
                height: 36,
                decoration: ShapeDecoration(color: K.card, shape: kShape(10, side: K.fg, width: 2)),
              ),
            ),
          ]),
        );
      });
}
