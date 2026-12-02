import 'package:flutter/material.dart';

import '../data/app.dart';
import '../native.dart';
import '../routes.dart';
import '../ui/glass.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'check_all.dart';
import 'home.dart';
import 'library.dart';
import 'lux.dart';
import 'my_plants.dart';

/// تب فعلی؛ صفحه‌ها می‌توانند تب را عوض کنند (مثلاً «همه‌ی گیاه‌ها» در خانه)
final tabIndex = ValueNotifier<int>(0);

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleLaunch());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // ممکن است «فردا» از اعلان زده شده یا فصل عوض شده باشد
    App.I.reloadFromDisk();
    _handleLaunch();
  }

  /// دکمه‌ی «چک می‌کنم» اعلان: مستقیم برو سراغ چک خاک گیاه‌های امروز
  Future<void> _handleLaunch() async {
    final a = await NativeBridge.takeLaunchAction();
    if (a == 'snooze') {
      await App.I.reloadFromDisk();
      await App.I.snoozeAllDue();
      return;
    }
    if (a != 'check' || !mounted) return;
    await App.I.reloadFromDisk();
    if (!mounted) return;
    tabIndex.value = 0;
    Navigator.of(context).popUntil((r) => r.isFirst);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CheckAllScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: tabIndex,
      builder: (context, i, _) {
        final dark = i == 3; // لوکس‌متر صفحه‌ی تیره است
        return Scaffold(
          backgroundColor: G.of(context).ground,
          body: Stack(children: [
            // محتوا زیر تب‌بار شیشه‌ای ادامه پیدا می‌کند و پشت آن بلور می‌شود
            Positioned.fill(
              child: IndexedStack(index: i, children: [
                const HomeScreen(),
                const MyPlantsScreen(),
                const LibraryScreen(),
                LuxScreen(fromTab: true, active: i == 3),
              ]),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: FloatingTabBar(index: i, dark: dark)),
          ]),
        );
      },
    );
  }
}

class _Tab {
  final String label;
  final IconData icon, iconOn;
  const _Tab(this.label, this.icon, this.iconOn);
}

const _tabs = [
  _Tab('امروز', Icons.home_outlined, Icons.home_rounded),
  _Tab('گیاه‌ها', Icons.eco_outlined, Icons.eco_rounded),
  _Tab('دانشنامه', Icons.menu_book_outlined, Icons.menu_book_rounded),
  _Tab('نور', Icons.light_mode_outlined, Icons.light_mode_rounded),
];

/// تب‌بار شناور «گلخانه‌ی شب»: کپسول تیره؛ تب فعال یک قرص سبز درخشان با نام است که با حرکت فنری باز می‌شود؛
/// دکمه‌ی اسکن با حلقه‌ی سبز وسط نوار.
class FloatingTabBar extends StatelessWidget {
  final int index;
  final bool dark;
  const FloatingTabBar({super.key, required this.index, required this.dark});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    Widget tab(int t) {
      final on = t == index;
      return Pressable(
        label: _tabs[t].label,
        scale: 0.9,
        onTap: () {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          tabIndex.value = t;
        },
        child: Semantics(
          selected: on,
          child: AnimatedContainer(
            duration: Motion.d(context, Motion.medium),
            curve: Motion.spring,
            height: 48,
            padding: EdgeInsets.symmetric(horizontal: on ? 14 : 12),
            decoration: BoxDecoration(color: on ? const Color(0xFF1F2A24) : Colors.transparent, borderRadius: BorderRadius.circular(24)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(on ? _tabs[t].iconOn : _tabs[t].icon, size: 22, color: on ? g.tint : g.muted),
              AnimatedSize(
                duration: Motion.d(context, Motion.medium),
                curve: Motion.out,
                child: on
                    ? Padding(
                        padding: const EdgeInsetsDirectional.only(start: 6),
                        child: Text(_tabs[t].label, style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w800, height: 1.2)),
                      )
                    : const SizedBox.shrink(),
              ),
            ]),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: SizedBox(
        height: 92,
        child: Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
          Glass(
            dark: true,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: SizedBox(
              height: 64,
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                tab(0),
                tab(1),
                const SizedBox(width: 64),
                tab(2),
                tab(3),
              ]),
            ),
          ),
          // دکمه‌ی اسکن: مهم‌ترین کار اپ؛ دایره‌ی سبز پر، کمی بالاتر از نوار، با هاله
          Positioned(
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(color: g.ground, borderRadius: BorderRadius.circular(28)),
              child: Tactile(
                label: 'شناسایی گیاه با دوربین',
                width: 60,
                height: 56,
                radius: BorderRadius.circular(22),
                haptic: TapFeel.medium,
                onTap: () => openScan(context),
                child: Icon(Icons.center_focus_weak_rounded, color: g.onTint, size: 27),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
