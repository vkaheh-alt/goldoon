import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'kit.dart';
import 'ph.dart';
import 'theme.dart';

/// تصویرسازی‌های فیگما (صفحه‌ی «01c Onboarding · تصویرسازی» و «14 اشتراک · خطا · خالی»)
/// بدون قاب پشت؛ با حرکت دوستانه: ورود فنری با بلور، شناور ماندن آرام، و «پرش» کوچک با هر واکنش.
class Art extends StatefulWidget {
  /// نام فایل در assets/illustrations بدون پسوند (مثلاً ob_welcome)
  final String name;

  /// با هر بار true شدن، ورود دوباره پخش می‌شود
  final bool play;

  /// هر بار عوض شود، تصویر یک پرش کوچک و شاد می‌کند
  final int react;

  /// تأخیر ورود
  final Duration delay;
  final Alignment alignment;
  final String? label;

  const Art(this.name,
      {super.key, this.play = true, this.react = 0, this.delay = Duration.zero, this.alignment = Alignment.bottomCenter, this.label});

  @override
  State<Art> createState() => _ArtState();
}

class _ArtState extends State<Art> with TickerProviderStateMixin {
  late final AnimationController _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 6400));
  late final AnimationController _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = Motion.reduced(context);
    if (_reduced) {
      _in.value = 1;
      _idle.stop();
    } else if (!_idle.isAnimating) {
      _idle.repeat();
      if (widget.play && _in.value == 0) _enter();
    }
  }

  void _enter() {
    if (_reduced) return;
    _in.value = 0;
    Future.delayed(widget.delay, () {
      if (mounted) _in.forward(from: 0);
    });
  }

  @override
  void didUpdateWidget(Art old) {
    super.didUpdateWidget(old);
    if (widget.play && !old.play) _enter();
    if (widget.react != old.react && !_reduced) _hop.forward(from: 0);
  }

  @override
  void dispose() {
    _in.dispose();
    _idle.dispose();
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pic = RepaintBoundary(
      child: SvgPicture.asset('assets/illustrations/${widget.name}.svg', fit: BoxFit.contain, alignment: widget.alignment),
    );
    return Semantics(
      label: widget.label,
      image: widget.label != null,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: Listenable.merge([_in, _idle, _hop]),
        child: pic,
        builder: (context, child) {
          if (_reduced) return child!;
          final t = _in.value;
          final e = const FriendlySpring().transform(t);
          final a = _idle.value * 2 * math.pi;
          final h = math.sin(_hop.value * math.pi) * (1 - _hop.value * 0.35);
          final dy = (1 - e) * 28 + math.sin(a) * 3.2 - h * 12;
          final scale = 0.93 + 0.07 * e + h * 0.025;
          final rot = math.sin(a + 1.3) * 0.006 + math.sin(_hop.value * math.pi * 2) * 0.012 * (1 - _hop.value);
          Widget w = Transform.translate(
            offset: Offset(0, dy),
            child: Transform.rotate(
              angle: rot,
              alignment: Alignment.bottomCenter,
              child: Transform.scale(scale: scale, alignment: Alignment.bottomCenter, child: child),
            ),
          );
          final blur = (1 - Curves.easeOut.transform(t)) * 10;
          if (blur > 0.3) w = ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: w);
          return Opacity(opacity: Curves.easeOut.transform(t.clamp(0.0, 1.0)), child: w);
        },
      ),
    );
  }
}

/// فنر دوستانه: یک بالا رفتن کوچک و نشستن (بدون لرزش اضافه)
class FriendlySpring extends Curve {
  const FriendlySpring();
  @override
  double transformInternal(double t) => 1 - math.exp(-6.2 * t) * math.cos(8.2 * t);
}

/// ورود پله‌ای (بالا آمدن + محو شدن) که با هر بار فعال شدن صفحه دوباره پخش می‌شود
class Rise extends StatefulWidget {
  final Widget child;
  final bool play;
  final int delayMs;
  final double dy;
  const Rise({super.key, required this.child, this.play = true, this.delayMs = 0, this.dy = 18});

  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 720));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _c.value = 1;
    } else if (widget.play && _c.value == 0 && !_c.isAnimating) {
      _start();
    }
  }

  void _start() {
    _c.value = 0;
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _c.forward(from: 0);
    });
  }

  @override
  void didUpdateWidget(Rise old) {
    super.didUpdateWidget(old);
    if (widget.play && !old.play && !Motion.reduced(context)) _start();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          final e = const FriendlySpring().transform(_c.value);
          return Opacity(
            opacity: Curves.easeOut.transform(_c.value),
            child: Transform.translate(offset: Offset(0, (1 - e) * widget.dy), child: child),
          );
        },
      );
}

/// دکمه‌ی بزرگ گرد طراحی جدید (۵۶ پیکسل، سبز برند)
class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool outline;
  final bool loading;
  final double height;
  const PillButton(this.label, this.onTap, {super.key, this.icon, this.outline = false, this.loading = false, this.height = 56});

  @override
  Widget build(BuildContext context) {
    final fg = outline ? K.fg : K.onPrimary;
    final enabled = onTap != null && !loading;
    return KTap(
      onTap: enabled ? onTap : null,
      label: label,
      scale: 0.96,
      child: AnimatedOpacity(
        duration: Motion.fast,
        opacity: onTap == null ? 0.5 : 1,
        child: Container(
          height: height,
          decoration: ShapeDecoration(
            color: outline ? Colors.white : K.primary,
            shape: StadiumBorder(side: outline ? const BorderSide(color: K.border) : BorderSide.none),
            shadows: outline ? null : [BoxShadow(color: K.primary.withOpacity(0.28), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: loading
              ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                    child: Text(label,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.pb.copyWith(fontSize: outline ? 15 : 16, color: fg, height: 1.2)),
                  ),
                  if (icon != null) ...[const SizedBox(width: 10), Icon(icon, size: 20, color: fg)],
                ]),
        ),
      ),
    );
  }
}

/// دکمه‌ی دایره‌ای سفید (بازگشت / خانه / بستن)
class CircleBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
  const CircleBtn(this.icon, this.label, this.onTap, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) => KTap(
        onTap: onTap,
        label: label,
        scale: 0.92,
        child: Container(
          width: size,
          height: size,
          decoration: const ShapeDecoration(color: Colors.white, shape: CircleBorder(side: BorderSide(color: K.border))),
          child: Icon(icon, size: 20, color: K.fg),
        ),
      );
}

/// برچسب کوچک وضعیت (مثلاً «بدون اتصال»)
class StatusPill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color bg, fg;
  const StatusPill(this.text, {super.key, this.icon, this.bg = K.secondary, this.fg = K.onSecondary});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: ShapeDecoration(color: bg, shape: const StadiumBorder()),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(text, style: KT.xb.copyWith(color: fg)),
          if (icon != null) ...[const SizedBox(width: 6), Icon(icon, size: 14, color: fg)],
        ]),
      );
}

/// حالت خالی/خطا با تصویرسازی؛ بدون اسکرول، تصویر فضای باقی‌مانده را پر می‌کند.
class ArtState extends StatelessWidget {
  final String art;
  final Widget? pill;
  final String title;
  final String? body;
  final List<Widget> extra;
  final List<Widget> actions;

  /// اگر false، ارتفاع تصویر ثابت است (برای داخل لیست‌ها و برگه‌ها)
  final bool fill;
  final double artHeight;
  const ArtState(
      {super.key,
      required this.art,
      this.pill,
      required this.title,
      this.body,
      this.extra = const [],
      this.actions = const [],
      this.fill = true,
      this.artHeight = 200});

  @override
  Widget build(BuildContext context) {
    final image = Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Art(art));
    final text = Column(mainAxisSize: MainAxisSize.min, children: [
      if (pill != null) ...[Rise(delayMs: 120, child: pill!), const SizedBox(height: 10)],
      Rise(delayMs: 180, child: Text(title, textAlign: TextAlign.center, style: KT.h1.copyWith(height: 1.4))),
      if (body != null) ...[
        const SizedBox(height: 6),
        Rise(
          delayMs: 240,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(body!, textAlign: TextAlign.center, style: KT.s.copyWith(color: K.mutedFg, height: 1.7)),
          ),
        ),
      ],
      for (var i = 0; i < extra.length; i++) Rise(delayMs: 300 + i * 40, child: extra[i]),
    ]);
    final buttons = [
      for (var i = 0; i < actions.length; i++) ...[if (i > 0) const SizedBox(height: 10), Rise(delayMs: 340 + i * 60, child: actions[i])],
    ];
    if (!fill) {
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(height: artHeight, child: image),
        const SizedBox(height: 18),
        text,
        if (buttons.isNotEmpty) ...[const SizedBox(height: 20), ...buttons],
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(child: image),
      const SizedBox(height: 22),
      text,
      const SizedBox(height: 24),
      ...buttons,
    ]);
  }
}

/// صفحه‌ی خطای تمام‌صفحه (قطع اینترنت / خطای سرور) — طرح «14 اشتراک · خطا · خالی»
class ErrorScreen extends StatefulWidget {
  final bool offline;
  final String? code;
  final Future<bool> Function()? onRetry;
  const ErrorScreen({super.key, this.offline = true, this.code, this.onRetry});

  @override
  State<ErrorScreen> createState() => _ErrorScreenState();
}

class _ErrorScreenState extends State<ErrorScreen> {
  bool busy = false;
  bool back = false;

  Future<void> _retry() async {
    if (widget.onRetry == null) return Navigator.of(context).pop();
    setState(() => busy = true);
    final ok = await widget.onRetry!();
    if (!mounted) return;
    if (ok) {
      HapticFeedback.mediumImpact();
      setState(() => back = true);
      await Future.delayed(const Duration(milliseconds: 700));
      if (mounted) Navigator.of(context).pop(true);
    } else {
      HapticFeedback.heavyImpact();
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    final offline = widget.offline;
    return Scaffold(
      backgroundColor: K.bg,
      body: Padding(
        padding: EdgeInsets.fromLTRB(20, top + 8, 20, (bottom > 0 ? bottom : 12) + 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            CircleBtn(Ph.arrowRight, 'بازگشت', () => Navigator.of(context).maybePop()),
            const Spacer(),
            const KHomeButton(),
          ]),
          const SizedBox(height: 12),
          Expanded(
            child: ArtState(
              art: offline ? 'err_offline' : 'err_general',
              pill: AnimatedSwitcher(
                duration: Motion.medium,
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
                child: back
                    ? const StatusPill('وصل شدی', key: ValueKey('ok'), icon: Ph.checkCircleFill)
                    : offline
                        ? const StatusPill('بدون اتصال', key: ValueKey('off'), icon: Ph.wifiSlash, bg: K.destructiveSubtle, fg: K.destructive)
                        : StatusPill(widget.code != null ? 'خطای ${widget.code}' : 'خطا',
                            key: const ValueKey('err'), icon: Ph.warning, bg: K.sunSubtle, fg: K.sun),
              ),
              title: offline ? 'اینترنتت قطع شده' : 'یه آفت افتاد به کارمون!',
              body: offline
                  ? 'به اینترنت وصل شو و دوباره امتحان کن. شناسایی و گیاه‌پزشک برای کار کردن به اینترنت نیاز دارن.'
                  : 'مشکل از ما بود، نه تو. چند لحظه دیگه دوباره امتحان کن.',
              actions: [
                PillButton('دوباره امتحان کن', _retry, icon: Ph.arrowCounterClockwise, loading: busy),
                Center(
                  child: TextButton(
                    onPressed: () => kGoHome(context),
                    child: Text('برگرد به خانه', style: KT.sb.copyWith(color: K.primaryStrong)),
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
