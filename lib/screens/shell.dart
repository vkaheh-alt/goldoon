import 'package:flutter/material.dart';

import '../data/app.dart';
import '../native.dart';
import '../routes.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'check_all.dart';
import 'community.dart';
import 'home.dart';
import 'library.dart';
import 'lux.dart';
import 'my_plants.dart';
import '../ui/ph.dart';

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
    shellMounted = true;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleLaunch());
  }

  @override
  void dispose() {
    shellMounted = false;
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
                const CommunityScreen(),
              ]),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: FloatingTabBar(index: i)),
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
  _Tab('امروز', Ph.house, Ph.houseFill),
  _Tab('باغچه', Ph.leaf, Ph.leafFill),
  _Tab('دانشنامه', Ph.bookOpenText, Ph.bookOpenTextFill),
  _Tab('نور', Ph.sunDim, Ph.sunDimFill),
  _Tab('جامعه', Ph.users, Ph.users),
];

/// تب‌بار شناور طراحی ۳: کپسول سفید با سایه‌ی نرم؛ تب فعال یک قرص زیتونی کم‌رنگ است که نامش با حرکت فنری باز می‌شود؛
/// دکمه‌ی دوربین (شناسایی) دایره‌ی زیتونی وسط نوار.
class FloatingTabBar extends StatelessWidget {
  final int index;
  final bool dark;
  const FloatingTabBar({super.key, required this.index, this.dark = false});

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
            height: 44,
            padding: EdgeInsets.symmetric(horizontal: on ? 10 : 8),
            decoration: ShapeDecoration(color: on ? const Color(0x292D6A4F) : Colors.transparent, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(on ? _tabs[t].iconOn : _tabs[t].icon, size: 22, color: on ? g.tint : G.faint),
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
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      child: Container(
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: ShapeDecoration(color: Colors.white, shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(33)), shadows: const [BoxShadow(color: Color(0x30000000), blurRadius: 30, offset: Offset(0, 12), spreadRadius: -14)]),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          tab(0),
          tab(1),
          // دکمه‌ی دوربین: مهم‌ترین کار اپ
          Tactile(
            label: 'شناسایی گیاه با دوربین',
            width: 54,
            height: 54,
            radius: BorderRadius.circular(27),
            face: G.leaf,
            haptic: TapFeel.medium,
            onTap: () => openScan(context),
            child: const Icon(Ph.scan, color: Colors.white, size: 25),
          ),
          tab(4),
          tab(2),
          tab(3),
        ]),
      ),
    );
  }
}
