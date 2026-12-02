import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/app.dart';
import '../native.dart';
import '../ui/theme.dart';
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

  static const _pages = [
    (Icons.center_focus_weak_rounded, 'گیاهت رو بشناس', 'از گیاهت عکس بگیر؛ اسمش و راهنمای نگهداریش رو از منابع معتبر نشونت می‌دیم.'),
    (Icons.light_mode_rounded, 'نور رو بسنج', 'با سنسور نور گوشی ببین جای گلدان برای گیاهت مناسبه یا نه.'),
    (Icons.water_drop_rounded, 'یادت می‌ندازیم', 'هر روز صبح بهت می‌گیم کدوم گیاه آب می‌خواد.'),
  ];

  Future<void> _finish() async {
    final app = App.I;
    app.prefs.hasPets = pets ?? false;
    await Permission.notification.request();
    await NativeBridge.scheduleReminders(app.prefs.reminderHour);
    app.prefs.onboarded = true;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const Shell()));
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final last = page == _pages.length;
    return Scaffold(
      backgroundColor: g.ground,
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: PageView(
              controller: _pc,
              onPageChanged: (i) => setState(() => page = i),
              children: [
                for (final (icon, title, body) in _pages)
                  Padding(padding: const EdgeInsets.all(24), child: Center(child: StateMessage(icon, title, body))),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const StateMessage(Icons.pets_rounded, 'گربه یا سگ داری؟', 'اگه داری، گیاه‌های سمی رو بهت هشدار می‌دیم.'),
                    const SizedBox(height: 20),
                    Row(children: [
                      Expanded(child: ChoiceChip(label: const Center(child: Text('بله')), selected: pets == true, onSelected: (_) => setState(() => pets = true), showCheckmark: false)),
                      const SizedBox(width: 12),
                      Expanded(child: ChoiceChip(label: const Center(child: Text('نه')), selected: pets == false, onSelected: (_) => setState(() => pets = false), showCheckmark: false)),
                    ]),
                  ]),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: PrimaryButton(
              last ? 'شروع' : 'بعدی',
              last
                  ? (pets == null ? null : _finish)
                  : () => _pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
            ),
          ),
        ]),
      ),
    );
  }
}
