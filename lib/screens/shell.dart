import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import '../ui/kit.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
    KNav.onHome = () => tabIndex.value = 0;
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
  const _Tab(this.label);
}

const _tabs = [
  _Tab('امروز'),
  _Tab('باغچه'),
  _Tab('دانشنامه'),
  _Tab('نور'),
  _Tab('جامعه'),
];

/// تب‌بار شناور به سبک iOS: کپسول شیشه‌ای مات (بلور پس‌زمینه) با پنج تب برچسب‌دار؛
/// تب فعال یک کپسول سبز کم‌رنگ است. دکمه‌ی دوربین (شناسایی) دایره‌ی جدا در سمت پایانی نوار است.
class FloatingTabBar extends StatelessWidget {
  final int index;
  final bool dark;
  const FloatingTabBar({super.key, required this.index, this.dark = false});

  // ترتیب نمایش (راست به چپ): امروز، باغچه، دانشنامه، نور، جامعه
  static const _order = [0, 1, 2, 3, 4];
  static const _svg = [
    'assets/icons/home-2.svg',
    'assets/icons/sprout.svg',
    'assets/icons/book-open-text.svg',
    'assets/icons/sun-dim.svg',
    'assets/icons/messages-2.svg',
  ];

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    // طبق فیگما: نوار همیشه شیشه‌ی روشن است؛ فقط لبه‌ی محو پایین روی صفحه‌ی نور تیره می‌شود
    const accent = Color(0xFF1B4332);
    const idle = Color(0xFF2B3A32);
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
                color: on ? accent.withOpacity(0.10) : Colors.transparent,
                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(27)),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                _TabIcon(t, on, SvgPicture.asset(_svg[t], width: 23, height: 23, colorFilter: ColorFilter.mode(on ? accent : idle, BlendMode.srcIn))),
                const SizedBox(height: 2),
                Text(_tabs[t].label,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: T.tab.copyWith(fontSize: 10.5, color: on ? accent : idle, fontWeight: on ? FontWeight.w700 : FontWeight.w500, height: 14 / 10.5)),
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
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    height: 62,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: ShapeDecoration(
                      color: Colors.white.withOpacity(0.72),
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(31),
                        side: BorderSide(color: Colors.white.withOpacity(0.95)),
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
            face: g.tint,
            haptic: TapFeel.medium,
            onTap: () => openScan(context),
            child: SvgPicture.asset('assets/icons/scan-face.svg', width: 26, height: 26, colorFilter: const ColorFilter.mode(Color(0xFFF4F1EA), BlendMode.srcIn)),
          ),
        ]),
      ),
    );
  }
}


/// حرکت آیکن تب هنگام انتخاب — هر آیکن حرکت مخصوص خودش را دارد:
/// خانه کمی فشرده و کشیده می‌شود، جوانه از پایین قد می‌کشد، کتاب ورق می‌خورد،
/// خورشید می‌چرخد و حباب گفتگو تکان می‌خورد. همه با فنر نرم و کمتر از ۷۰۰ میلی‌ثانیه.
class _TabIcon extends StatefulWidget {
  final int tab;
  final bool active;
  final Widget child;
  const _TabIcon(this.tab, this.active, this.child);

  @override
  State<_TabIcon> createState() => _TabIconState();
}

class _TabIconState extends State<_TabIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 680));

  @override
  void didUpdateWidget(_TabIcon old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && !(MediaQuery.maybeOf(context)?.disableAnimations ?? false)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // فنر میرا: از ۰ به ۱ با یک‌بار عبور نرم
  static double _spring(double t) => 1 - math.exp(-6 * t) * math.cos(9 * t);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          if (!_c.isAnimating) return child!;
          final t = _c.value;
          final sp = _spring(t);
          final m = Matrix4.identity();
          var align = Alignment.center;
          switch (widget.tab) {
            case 0: // خانه: فشرده و رها
              final sx = 1 + 0.18 * math.sin(math.pi * t) * (1 - t);
              final sy = 1 - 0.16 * math.sin(math.pi * t) * (1 - t);
              m.translate(0.0, -3 * math.sin(math.pi * t));
              m.scale(sx, sy);
              align = Alignment.bottomCenter;
            case 1: // جوانه: قد کشیدن از ریشه
              final sy = 0.55 + 0.45 * sp;
              m.scale(1.0, sy);
              m.rotateZ(0.12 * math.sin(3 * math.pi * t) * (1 - t));
              align = Alignment.bottomCenter;
            case 2: // کتاب: ورق خوردن
              final sx = 1 - 0.45 * math.sin(math.pi * math.min(1, t * 1.6));
              m.scale(sx.abs() < 0.2 ? 0.2 : sx, 1.0);
            case 3: // خورشید: چرخش با کمی درخشش
              m.rotateZ(math.pi / 2 * sp);
              final sc = 1 + 0.14 * math.sin(math.pi * t);
              m.scale(sc, sc);
            default: // جامعه: تکان دوستانه
              m.rotateZ(0.32 * math.sin(4 * math.pi * t) * (1 - t));
              final sc = 1 + 0.1 * math.sin(math.pi * t);
              m.scale(sc, sc);
          }
          return Transform(transform: m, alignment: align, child: child);
        },
      );
}
