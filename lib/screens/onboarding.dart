import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/app.dart';
import '../ui/theme.dart';
import '../ui/visuals.dart';
import '../ui/widgets.dart';
import 'shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int page = 0;
  bool? pets;

  /// (گیاه، خط اول، خط دوم نازک، کلمه‌ی پررنگ، توضیح)
  static const _pages = [
    ('zamioculcas-zamiifolia', 'گیاهت رو', 'با یک عکس', 'بشناس', 'اسمش و راهنمای نگهداریش رو از منابع معتبر نشونت می‌دیم.'),
    ('crassula-ovata', 'جای گلدون', 'نورش رو', 'بسنج', 'با سنسور نور گوشی ببین جای گلدون برای گیاهت مناسبه یا نه.'),
    ('rhapis-excelsa', 'آب رو', 'یادت', 'می‌ندازیم', 'خاکش رو لمس کن و بگو چطوره؛ برنامه‌ی آب با جواب‌هات دقیق‌تر می‌شه.'),
  ];

  Future<void> _finish() async {
    final app = App.I;
    app.prefs.hasPets = pets ?? false;
    await Permission.notification.request();
    await app.scheduleReminders();
    app.prefs.onboarded = true;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const Shell()));
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final last = page == _pages.length;
    final total = _pages.length + 1;
    return Scaffold(
      backgroundColor: g.ground,
      body: SafeArea(
        child: Column(children: [
          SizedBox(
            height: 52,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AnimatedOpacity(
                opacity: last ? 0 : 1,
                duration: Motion.d(context, Motion.fast),
                child: TextButton(
                  onPressed: last ? null : () => _pc.animateToPage(_pages.length, duration: Motion.d(context, Motion.medium), curve: Motion.out),
                  child: Text('رد کردن', style: T.callout.copyWith(color: g.muted)),
                ),
              ),
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pc,
              onPageChanged: (i) => setState(() => page = i),
              children: [
                for (final (id, l1, l2a, l2b, sub) in _pages)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Expanded(child: Center(child: PlantFigure(id, width: 260, radius: BorderRadius.circular(40)))),
                      const SizedBox(height: 70),
                      Text.rich(TextSpan(style: T.thin.copyWith(fontSize: 38, color: g.ink, height: 1.35), children: [
                        TextSpan(text: '$l1\n$l2a '),
                        TextSpan(text: l2b, style: T.thin.copyWith(fontSize: 38, color: g.ink, height: 1.35, fontWeight: FontWeight.w900)),
                      ])),
                      const SizedBox(height: 10),
                      Text(sub, style: T.callout.copyWith(color: g.muted, height: 1.8)),
                    ]),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Icon(Icons.pets_rounded, size: 44, color: g.tint),
                    const SizedBox(height: 18),
                    const TwoWeight('داری؟', 'گربه یا سگ', boldFirst: true, size: 36),
                    const SizedBox(height: 8),
                    Text('اگه داری، گیاه‌های سمی رو بهت هشدار می‌دیم.', style: T.callout.copyWith(color: g.muted)),
                    const SizedBox(height: 24),
                    Row(children: [
                      Expanded(child: _choice('بله', pets == true, () => setState(() => pets = true))),
                      const SizedBox(width: 12),
                      Expanded(child: _choice('نه', pets == false, () => setState(() => pets = false))),
                    ]),
                  ]),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var k = 0; k < total; k++)
              AnimatedContainer(
                duration: Motion.d(context, Motion.medium),
                curve: Motion.out,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: k == page ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(color: k == page ? G.leaf : const Color(0xFFBDBDB8), borderRadius: BorderRadius.circular(3)),
              ),
          ]),
          const SizedBox(height: 22),
          Tactile(
            label: last ? 'شروع' : 'بعدی',
            width: 84,
            height: 84,
            radius: BorderRadius.circular(42),
            face: G.leaf,
            haptic: TapFeel.medium,
            onTap: last
                ? (pets == null ? null : _finish)
                : () => _pc.nextPage(duration: Motion.d(context, Motion.medium), curve: Motion.out),
            child: Icon(last ? Icons.check_rounded : Icons.arrow_back_rounded, size: 30, color: Colors.white),
          ),
          const SizedBox(height: 36),
        ]),
      ),
    );
  }

  Widget _choice(String text, bool on, VoidCallback onTap) {
    final g = G.of(context);
    return Pressable(
      onTap: onTap,
      scale: 0.96,
      label: text,
      child: AnimatedContainer(
        duration: Motion.d(context, Motion.medium),
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? g.ink : g.card,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(text, style: T.headline.copyWith(color: on ? Colors.white : g.ink)),
      ),
    );
  }
}
