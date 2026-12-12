import 'dart:ui' show ImageFilter;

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
            Positioned(left: 0, right: 0, bottom: 0, child: FloatingTabBar(index: i, dark: i == 3)),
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

/// تب‌بار شناور به سبک iOS: کپسول شیشه‌ای مات (بلور پس‌زمینه) با پنج تب برچسب‌دار؛
/// تب فعال یک کپسول سبز کم‌رنگ است. دکمه‌ی دوربین (شناسایی) دایره‌ی جدا در سمت پایانی نوار است.
class FloatingTabBar extends StatelessWidget {
  final int index;
  final bool dark;
  const FloatingTabBar({super.key, required this.index, this.dark = false});

  // ترتیب نمایش (راست به چپ): امروز، باغچه، دانشنامه، نور، جامعه
  static const _order = [0, 1, 2, 3, 4];

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final accent = dark ? const Color(0xFF74C69D) : g.tint;
    final idle = dark ? Colors.white.withOpacity(0.75) : g.ink.withOpacity(0.82);
    final ground = dark ? const Color(0xFF0A1C14) : g.ground;
    Widget tab(int t) {
      final on = t == index;
      return Expanded(
        child: Pressable(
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
              curve: Motion.out,
              height: 54,
              decoration: ShapeDecoration(
                color: on ? accent.withOpacity(dark ? 0.16 : 0.10) : Colors.transparent,
                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(27)),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(on ? _tabs[t].iconOn : _tabs[t].icon, size: 23, color: on ? accent : idle),
                const SizedBox(height: 2),
                Text(_tabs[t].label,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: T.tab.copyWith(fontSize: 10.5, color: on ? accent : idle, fontWeight: on ? FontWeight.w800 : FontWeight.w600)),
              ]),
            ),
          ),
        ),
      );
    }

    final bottom = MediaQuery.of(context).padding.bottom;
    return IgnorePointer(
      ignoring: false,
      child: Container(
        // لبه‌ی محوشونده‌ی پایین صفحه (مثل scroll edge در iOS) تا متن زیر نوار خوانا نماند
        padding: EdgeInsets.fromLTRB(14, 22, 14, bottom > 0 ? bottom : 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [ground.withOpacity(0), ground.withOpacity(0.85), ground],
            stops: const [0, 0.55, 1],
          ),
        ),
        child: Row(children: [
          Expanded(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(31)),
                shadows: const [
                  BoxShadow(color: Color(0x1F12241A), blurRadius: 28, offset: Offset(0, 8)),
                  BoxShadow(color: Color(0x0F12241A), blurRadius: 3, offset: Offset(0, 1)),
                ],
              ),
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(31),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    height: 62,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: ShapeDecoration(
                      color: dark ? const Color(0xFF1C3328).withOpacity(0.72) : Colors.white.withOpacity(0.72),
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(31),
                        side: BorderSide(color: Colors.white.withOpacity(dark ? 0.12 : 0.95)),
                      ),
                    ),
                    child: Row(children: [for (final t in _order) tab(t)]),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // دکمه‌ی دوربین: مهم‌ترین کار اپ، جدا از تب‌ها
          Tactile(
            label: 'شناسایی گیاه با دوربین',
            width: 62,
            height: 62,
            radius: BorderRadius.circular(31),
            face: dark ? const Color(0xFF74C69D) : g.tint,
            haptic: TapFeel.medium,
            onTap: () => openScan(context),
            child: Icon(Ph.scan, color: dark ? const Color(0xFF0A1C14) : const Color(0xFFF4F1EA), size: 26),
          ),
        ]),
      ),
    );
  }
}
