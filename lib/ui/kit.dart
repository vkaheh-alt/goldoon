import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/services.dart';

import 'ph.dart';
import 'theme.dart';

/*
 * کیت رابط بَرگا — برگردان مستقیم طراحی فیگما (shadcn/ui RTL با مود رنگی «barga»).
 * همه‌ی صفحه‌ها از همین توکن‌ها و اجزا ساخته می‌شوند تا ظاهر با فایل فیگما یکی باشد.
 */

/// توکن‌های رنگ (مود barga در کیت shadcn + مجموعه‌ی محلی «barga brand»)
class K {
  // shadcn semantic · barga
  static const bg = Color(0xFFF4F1EA);
  static const fg = Color(0xFF1A1F1C);
  static const fgAlt = Color(0xFF3F4A43);
  // رنگ اصلی بَرگا: سبز #4DA660 — متن روی آن تیره است (کنتراست ۵٫۷)
  static const primary = Color(0xFF4DA660); // green-500
  static const primaryHover = Color(0xFF3B894C); // green-600
  static const onPrimary = Color(0xFF071F0D); // green-950
  static const primaryStrong = Color(0xFF316C3E); // green-700 · متن و آیکن سبز روی زمینه‌ی روشن
  static const primaryDeep = Color(0xFF18391E); // green-900 · سطح تیره با متن کرم
  static const cream = Color(0xFFF7F4EE); // متن روشن روی سطح تیره
  static const secondary = Color(0xFFE3F3E5);
  static const onSecondary = Color(0xFF25522E); // green-800
  static const muted = Color(0xFFECE7DC);
  static const mutedFg = Color(0xFF6B6A63);
  static const border = Color(0xFFE2DCCF);
  static const card = Colors.white;
  static const destructive = Color(0xFFB5523A);
  static const destructiveSubtle = Color(0xFFF8E4DD);
  static const ring = Color(0xFF88D295); // green-300
  // barga brand (light)
  static const water = Color(0xFF24679A);
  static const waterSubtle = Color(0xFFE3EFF8);
  static const sun = Color(0xFF8A600B);
  static const sunSubtle = Color(0xFFFBF0D6);
  static const leaf = Color(0xFF316C3E); // green-700
  static const leafBright = Color(0xFF88D295); // green-300
  static const leafSubtle = Color(0xFFD6F7DA); // green-100
  static const clay = Color(0xFFB5523A);
  static const clayAccent = Color(0xFFE07A5F);
  static const claySubtle = Color(0xFFF8E4DD);
  static const paper = Color(0xFFE9E3D6);
  static const night = Color(0xFF0E2715);
  static const nightDeep = Color(0xFF071F0D);

  static const shadow = [
    BoxShadow(color: Color(0x1412241A), blurRadius: 24, offset: Offset(0, 8), spreadRadius: -8),
  ];
}

/// تن رنگی برای برچسب‌ها و کاشی آیکون‌ها
enum Tone { water, sun, leaf, clay, neutral, primary }

extension ToneColors on Tone {
  Color get fg => switch (this) {
        Tone.water => K.water,
        Tone.sun => K.sun,
        Tone.leaf => K.leaf,
        Tone.clay => K.clay,
        Tone.neutral => K.mutedFg,
        Tone.primary => K.onPrimary,
      };
  Color get bg => switch (this) {
        Tone.water => K.waterSubtle,
        Tone.sun => K.sunSubtle,
        Tone.leaf => K.leafSubtle,
        Tone.clay => K.claySubtle,
        Tone.neutral => K.muted,
        Tone.primary => K.primaryStrong,
      };
}

/// تایپوگرافی (Vazirmatn) — همان اندازه‌های فایل فیگما
class KT {
  static const _base = TextStyle(fontFamily: 'Vazirmatn', color: K.fg, leadingDistribution: TextLeadingDistribution.even);
  static final display = _base.copyWith(fontSize: 52, fontWeight: FontWeight.w900, height: 1.2);
  static final title = _base.copyWith(fontSize: 28, fontWeight: FontWeight.w800, height: 1.35);
  static final h1 = _base.copyWith(fontSize: 26, fontWeight: FontWeight.w800, height: 1.35);
  static final h2 = _base.copyWith(fontSize: 22, fontWeight: FontWeight.w800, height: 1.4);
  static final h3 = _base.copyWith(fontSize: 20, fontWeight: FontWeight.w700, height: 1.4);
  static final pb = _base.copyWith(fontSize: 16, fontWeight: FontWeight.w700, height: 1.5);
  static final p = _base.copyWith(fontSize: 16, fontWeight: FontWeight.w400, height: 1.65);
  static final sb = _base.copyWith(fontSize: 14, fontWeight: FontWeight.w700, height: 1.5);
  static final sm = _base.copyWith(fontSize: 14, fontWeight: FontWeight.w500, height: 1.5);
  static final s = _base.copyWith(fontSize: 14, fontWeight: FontWeight.w400, height: 1.6);
  static final xb = _base.copyWith(fontSize: 12, fontWeight: FontWeight.w700, height: 1.45);
  static final xm = _base.copyWith(fontSize: 12, fontWeight: FontWeight.w500, height: 1.45);
  static final x = _base.copyWith(fontSize: 12, fontWeight: FontWeight.w400, height: 1.5);
}

RoundedSuperellipseBorder kShape(double r, {Color? side, double width = 1}) => RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(r),
      side: side == null ? BorderSide.none : BorderSide(color: side, width: width),
    );

/// لمس با فشردگی ملایم و لرزش ریز
class KTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final double scale;
  final bool haptic;
  const KTap({super.key, required this.child, this.onTap, this.label, this.scale = 0.97, this.haptic = true});

  @override
  State<KTap> createState() => _KTapState();
}

class _KTapState extends State<KTap> {
  bool _down = false;
  void _set(bool v) {
    if (widget.onTap == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      button: widget.onTap != null,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) => _set(false),
        onTap: widget.onTap == null
            ? null
            : () {
                if (widget.haptic) HapticFeedback.lightImpact();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: _down && !reduced ? widget.scale : 1,
          duration: _down ? Motion.fast : Motion.medium,
          curve: _down ? Curves.easeOut : Motion.spring,
          child: widget.child,
        ),
      ),
    );
  }
}

// ───────────── دکمه‌ها ─────────────

enum KVariant { primary, secondary, outline, ghost, destructive, light }

enum KSize { xl, lg, md, sm }

class KButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final KVariant variant;
  final KSize size;
  final IconData? icon;
  final bool expand;
  final bool loading;
  const KButton(this.label, this.onTap,
      {super.key, this.variant = KVariant.primary, this.size = KSize.xl, this.icon, this.expand = true, this.loading = false});

  @override
  Widget build(BuildContext context) {
    final h = switch (size) { KSize.xl => 52.0, KSize.lg => 44.0, KSize.md => 38.0, KSize.sm => 32.0 };
    final (bg, fg, side) = switch (variant) {
      KVariant.primary => (K.primary, K.onPrimary, null),
      KVariant.secondary => (K.secondary, K.onSecondary, null),
      KVariant.outline => (Colors.white.withOpacity(0.7), K.fg, K.border),
      KVariant.ghost => (Colors.transparent, K.fgAlt, null),
      KVariant.destructive => (K.destructive, Colors.white, null),
      KVariant.light => (K.cream, K.night, null),
    };
    final enabled = onTap != null && !loading;
    final text = size == KSize.xl ? KT.pb.copyWith(fontSize: 15) : size == KSize.sm ? KT.xb : KT.sb;
    final child = Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      if (loading)
        SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
      else ...[
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.copyWith(color: fg, height: 1.2))),
        if (icon != null) ...[const SizedBox(width: 8), Icon(icon, size: size == KSize.sm ? 14 : 18, color: fg)],
      ],
    ]);
    return KTap(
      label: label,
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: Motion.d(context, Motion.fast),
        opacity: onTap == null ? 0.5 : 1,
        child: Container(
          height: h,
          padding: EdgeInsets.symmetric(horizontal: size == KSize.sm ? 12 : 20),
          decoration: ShapeDecoration(color: bg, shape: StadiumBorder(side: side == null ? BorderSide.none : BorderSide(color: side))),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class KIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String label;
  final KVariant variant;
  final double size;
  final Color? color;
  final bool mirror;
  const KIconButton(this.icon, this.label, this.onTap, {super.key, this.variant = KVariant.ghost, this.size = 44, this.color, this.mirror = false});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (variant) {
      KVariant.primary => (K.primary, K.onPrimary, null),
      KVariant.secondary => (K.secondary, K.onSecondary, null),
      KVariant.outline => (Colors.white, K.fg, K.border),
      KVariant.light => (K.cream, K.night, null),
      _ => (Colors.transparent, K.fg, null),
    };
    return KTap(
      label: label,
      onTap: onTap,
      scale: 0.9,
      child: Container(
        width: size,
        height: size,
        decoration: ShapeDecoration(color: bg, shape: CircleBorder(side: side == null ? BorderSide.none : BorderSide(color: side))),
        child: Transform.scale(scaleX: mirror ? -1 : 1, child: Icon(icon, size: size * 0.45, color: color ?? fg)),
      ),
    );
  }
}

// ───────────── برگشت به خانه از هر جای اپ ─────────────

/// Shell این را تنظیم می‌کند تا بعد از بستن همه‌ی صفحه‌ها، تب «امروز» انتخاب شود
class KNav {
  static VoidCallback? onHome;
}

void kGoHome(BuildContext context) {
  Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
  KNav.onHome?.call();
}

/// دکمه‌ی خانه (همان آیکن تب «امروز») — گوشه‌ی بالا چپ همه‌ی صفحه‌های داخلی.
/// روی صفحه‌های اصلی (وقتی صفحه‌ای برای بستن نیست) چیزی نشان نمی‌دهد.
class KHomeButton extends StatelessWidget {
  final bool glass;
  const KHomeButton({super.key, this.glass = false});

  @override
  Widget build(BuildContext context) {
    if (!(ModalRoute.of(context)?.canPop ?? false)) return const SizedBox.shrink();
    final fg = glass ? Colors.white : K.fg;
    return KTap(
      label: 'خانه',
      onTap: () => kGoHome(context),
      scale: 0.9,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: glass ? Colors.white.withOpacity(0.14) : Colors.white,
          shape: CircleBorder(side: BorderSide(color: glass ? Colors.white.withOpacity(0.22) : K.border)),
        ),
        child: SvgPicture.asset('assets/icons/home-2.svg', width: 20, height: 20, colorFilter: ColorFilter.mode(fg, BlendMode.srcIn)),
      ),
    );
  }
}

/// برای AppBarهای قدیمی‌تر: دکمه‌ی خانه در انتهای actions (سمت چپ)
List<Widget> kHomeActions(BuildContext context) => const [KHomeButton(), SizedBox(width: 12)];

// ───────────── ساختار صفحه ─────────────

/// سرصفحه‌ی راست‌به‌چپ: بازگشت در راست، عنوان، کار اضافه در چپ
class KHeader extends StatelessWidget {
  final String title;
  final bool back;
  final Widget? action;
  final VoidCallback? onBack;
  final Color color;
  const KHeader({super.key, this.title = '', this.back = true, this.action, this.onBack, this.color = K.fg});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Row(children: [
        if (back)
          KIconButton(Ph.caretLeft, 'بازگشت', onBack ?? () => Navigator.of(context).maybePop(), color: color, mirror: true)
        else
          const SizedBox(width: 8),
        Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KT.h3.copyWith(color: color))),
        if (action != null) ...[action!, const SizedBox(width: 8)],
        if (back) const KHomeButton() else if (action == null) const SizedBox(width: 44),
      ]),
    );
  }
}

/// اسکفولد ساده: زمینه‌ی کاغذی، سرصفحه، محتوای اسکرولی و دکمه‌های پایین ثابت
class KPage extends StatelessWidget {
  final String title;
  final bool back;
  final Widget? action;
  final List<Widget> children;
  final List<Widget> footer;
  final EdgeInsets padding;
  final Color background;
  const KPage({
    super.key,
    this.title = '',
    this.back = true,
    this.action,
    required this.children,
    this.footer = const [],
    this.padding = const EdgeInsets.fromLTRB(20, 4, 20, 24),
    this.background = K.bg,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: background,
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: KHeader(title: title, back: back, action: action)),
            Expanded(
              child: ListView(padding: padding, children: children),
            ),
            if (footer.isNotEmpty)
              Container(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + (bottom > 0 ? bottom : 12)),
                color: background,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 0; i < footer.length; i++) ...[if (i > 0) const SizedBox(height: 8), footer[i]],
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

/// عنوان بزرگ صفحه + زیرعنوان
class KTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final TextAlign align;
  final Color color;
  const KTitle(this.title, {super.key, this.subtitle, this.align = TextAlign.start, this.color = K.fg});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: align == TextAlign.center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Text(title, textAlign: align, style: KT.title.copyWith(color: color)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, textAlign: align, style: KT.p.copyWith(color: color == K.fg ? K.mutedFg : color.withOpacity(0.75))),
          ],
        ],
      );
}

class KSection extends StatelessWidget {
  final String title;
  final String? meta;
  final VoidCallback? onMeta;
  const KSection(this.title, {super.key, this.meta, this.onMeta});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 2),
        child: Row(children: [
          Expanded(child: Text(title, style: KT.pb)),
          if (meta != null)
            GestureDetector(
              onTap: onMeta,
              child: Text(meta!, style: KT.xm.copyWith(color: onMeta == null ? K.mutedFg : K.leaf)),
            ),
        ]),
      );
}

// ───────────── سطح‌ها ─────────────

class KCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color? border;
  final double radius;
  final VoidCallback? onTap;
  final String? label;
  const KCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = K.card, this.border = K.border, this.radius = 22, this.onTap, this.label});

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: ShapeDecoration(color: color, shape: kShape(radius, side: border)),
      child: child,
    );
    return onTap == null ? box : KTap(onTap: onTap, label: label, scale: 0.98, haptic: false, child: box);
  }
}

/// کاشی آیکون (مربع گرد) با رنگ تن
class KGlyph extends StatelessWidget {
  final IconData icon;
  final Tone tone;
  final double size;
  final Color? bg;
  const KGlyph(this.icon, {super.key, this.tone = Tone.leaf, this.size = 44, this.bg});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: ShapeDecoration(color: bg ?? tone.bg, shape: kShape(size * 0.3)),
        child: Icon(icon, size: size * 0.5, color: tone.fg),
      );
}

/// برچسب کپسولی وضعیت (رنگ + آیکون + متن، هیچ‌وقت فقط رنگ)
class KTag extends StatelessWidget {
  final String label;
  final Tone tone;
  final IconData? icon;
  final bool solid;
  const KTag(this.label, {super.key, this.tone = Tone.leaf, this.icon, this.solid = false});

  // آیکن پیش‌فرض هر رنگ، مطابق کامپوننت Tag در فیگما
  static const _toneSvg = {
    Tone.water: 'assets/icons/droplet.svg',
    Tone.sun: 'assets/icons/sun.svg',
    Tone.leaf: 'assets/icons/leaf.svg',
    Tone.clay: 'assets/icons/triangle-alert.svg',
    Tone.neutral: 'assets/icons/info.svg',
    Tone.primary: 'assets/icons/leaf.svg',
  };
  static const _generic = [Ph.leaf, Ph.sunDim, Ph.drop, Ph.dropFill];

  @override
  Widget build(BuildContext context) {
    final fg = solid ? (tone == Tone.neutral ? K.fg : (tone == Tone.primary ? K.onPrimary : K.cream)) : tone.fg;
    final bg = solid ? tone.fg : tone.bg;
    final Widget glyph = icon == null || _generic.contains(icon)
        ? SvgPicture.asset(_toneSvg[tone]!, width: 14, height: 14, colorFilter: ColorFilter.mode(fg, BlendMode.srcIn))
        : Icon(icon, size: 14, color: fg);
    return Container(
      height: 24,
      padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 10, 0),
      decoration: ShapeDecoration(color: bg, shape: const StadiumBorder()),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: KT.x.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: fg, height: 16 / 12)),
        const SizedBox(width: 4),
        glyph,
      ]),
    );
  }
}

/// کارت گزینه با دایره‌ی انتخاب (رادیویی) — آنبوردینگ، چک خاک، …
class KOption extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Tone tone;
  final bool selected;
  final VoidCallback onTap;
  final bool check;
  const KOption({super.key, required this.title, this.subtitle, this.icon, this.tone = Tone.leaf, required this.selected, required this.onTap, this.check = false});

  @override
  Widget build(BuildContext context) {
    return KTap(
      label: title,
      onTap: onTap,
      scale: 0.98,
      child: AnimatedContainer(
        duration: Motion.d(context, Motion.fast),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: ShapeDecoration(color: K.card, shape: kShape(20, side: selected ? K.primary : K.border, width: selected ? 2 : 1)),
        child: Row(children: [
          if (icon != null) ...[KGlyph(icon!, tone: tone, size: 44), const SizedBox(width: 14)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: KT.pb),
              if (subtitle != null) Text(subtitle!, style: KT.x.copyWith(color: K.mutedFg)),
            ]),
          ),
          const SizedBox(width: 12),
          KRadio(selected, check: check),
        ]),
      ),
    );
  }
}

class KRadio extends StatelessWidget {
  final bool on;
  final bool check;
  const KRadio(this.on, {super.key, this.check = false});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: Motion.d(context, Motion.fast),
        width: 22,
        height: 22,
        decoration: ShapeDecoration(
          color: on ? K.primary : Colors.transparent,
          shape: check ? kShape(7, side: on ? null : K.border, width: 2) : CircleBorder(side: on ? BorderSide.none : const BorderSide(color: K.border, width: 2)),
        ),
        child: on ? const Icon(Ph.check, size: 14, color: K.onPrimary) : null,
      );
}

/// تراشه‌ی انتخابی
class KChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? dot;
  const KChip(this.label, {super.key, this.selected = false, this.onTap, this.icon, this.dot});

  @override
  Widget build(BuildContext context) => KTap(
        label: label,
        onTap: onTap,
        scale: 0.95,
        child: AnimatedContainer(
          duration: Motion.d(context, Motion.fast),
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: ShapeDecoration(color: selected ? K.primary : K.card, shape: StadiumBorder(side: selected ? BorderSide.none : const BorderSide(color: K.border))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (dot != null) ...[Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)), const SizedBox(width: 6)],
            if (icon != null) ...[Icon(icon, size: 16, color: selected ? K.onPrimary : K.mutedFg), const SizedBox(width: 6)],
            Text(label, style: (selected ? KT.sb : KT.sm).copyWith(color: selected ? K.onPrimary : K.fg, height: 1.2)),
          ]),
        ),
      );
}

/// سگمنت (زبانه‌های داخل صفحه)
class KSegmented extends StatelessWidget {
  final List<String> items;
  final int index;
  final ValueChanged<int> onChanged;
  const KSegmented(this.items, {super.key, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: ShapeDecoration(color: K.muted, shape: kShape(16)),
        child: Row(children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: KTap(
                label: items[i],
                onTap: () => onChanged(i),
                scale: 0.97,
                child: AnimatedContainer(
                  duration: Motion.d(context, Motion.fast),
                  height: 36,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(color: i == index ? K.card : Colors.transparent, shape: kShape(12), shadows: i == index ? K.shadow : null),
                  child: Text(items[i], style: (i == index ? KT.sb : KT.sm).copyWith(color: i == index ? K.fg : K.mutedFg, height: 1.2)),
                ),
              ),
            ),
        ]),
      );
}

/// گام‌شمار (پیشرفت از راست پر می‌شود)
class KSteps extends StatelessWidget {
  final int step, of;
  const KSteps(this.step, this.of, {super.key});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= of; i++)
          AnimatedContainer(
            duration: Motion.d(context, Motion.medium),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == step ? 28 : 14,
            height: 6,
            decoration: ShapeDecoration(color: i <= step ? K.primary : K.muted, shape: const StadiumBorder()),
          ),
      ]);
}

/// فیلد متنی کیت
class KField extends StatelessWidget {
  final String? label, hint, helper, error;
  final TextEditingController? controller;
  final TextInputType? keyboard;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final int? maxLength;
  final TextDirection? textDirection;
  final bool autofocus;
  final Widget? suffix;
  const KField({super.key, this.label, this.hint, this.helper, this.error, this.controller, this.keyboard, this.onChanged, this.maxLines = 1, this.maxLength, this.textDirection, this.autofocus = false, this.suffix});

  @override
  Widget build(BuildContext context) {
    final err = error != null;
    OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(maxLines > 1 ? 18 : 26),
          borderSide: BorderSide(color: c, width: w),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (label != null) ...[Text(label!, style: KT.sm), const SizedBox(height: 8)],
      TextField(
        controller: controller,
        keyboardType: keyboard,
        onChanged: onChanged,
        maxLines: maxLines,
        maxLength: maxLength,
        autofocus: autofocus,
        textDirection: textDirection,
        style: KT.p.copyWith(height: 1.4),
        cursorColor: K.primary,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: KT.p.copyWith(color: K.mutedFg, height: 1.4),
          filled: true,
          fillColor: K.card,
          counterText: '',
          suffixIcon: suffix,
          contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: maxLines > 1 ? 14 : 14),
          enabledBorder: b(err ? K.clayAccent : K.border),
          focusedBorder: b(err ? K.clay : K.ring, 2),
          border: b(K.border),
        ),
      ),
      if (error != null || helper != null) ...[
        const SizedBox(height: 6),
        Row(children: [
          if (err) ...[const Icon(Ph.warningCircle, size: 14, color: K.clay), const SizedBox(width: 4)],
          Expanded(child: Text(error ?? helper!, style: KT.x.copyWith(color: err ? K.clay : K.mutedFg))),
        ]),
      ],
    ]);
  }
}

/// پیام راهنما در کادر رنگی
class KNote extends StatelessWidget {
  final String text;
  final IconData icon;
  final Tone tone;
  final String? action;
  final VoidCallback? onAction;
  const KNote(this.text, {super.key, this.icon = Ph.info, this.tone = Tone.neutral, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: ShapeDecoration(color: tone.bg, shape: kShape(16)),
        child: Row(children: [
          Icon(icon, size: 18, color: tone.fg),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: KT.x.copyWith(color: tone == Tone.neutral ? K.mutedFg : tone.fg, height: 1.6))),
          if (action != null) ...[
            const SizedBox(width: 8),
            GestureDetector(onTap: onAction, child: Text(action!, style: KT.xb.copyWith(color: tone == Tone.neutral ? K.leaf : tone.fg))),
          ],
        ]),
      );
}

/// ردیف لیست کیت: کاشی، متن، مقدار و فلش
class KRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final String? value;
  final VoidCallback? onTap;
  final bool chevron;
  final Color? titleColor;
  const KRow({super.key, required this.title, this.subtitle, this.leading, this.trailing, this.value, this.onTap, this.chevron = true, this.titleColor});

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        if (leading != null) ...[leading!, const SizedBox(width: 12)],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: KT.sb.copyWith(color: titleColor ?? K.fg)),
            if (subtitle != null) Text(subtitle!, style: KT.x.copyWith(color: K.mutedFg)),
          ]),
        ),
        if (value != null) Text(value!, style: KT.s.copyWith(color: K.mutedFg)),
        if (trailing != null) trailing! else if (onTap != null && chevron) ...[const SizedBox(width: 4), const Icon(Ph.caretLeft, size: 18, color: K.mutedFg)],
      ]),
    );
    return onTap == null ? row : KTap(onTap: onTap, label: title, scale: 0.99, haptic: false, child: row);
  }
}

/// گروه ردیف‌ها در یک کارت با جداکننده
class KGroup extends StatelessWidget {
  final String? title;
  final List<Widget> rows;
  const KGroup({super.key, this.title, required this.rows});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title != null) Padding(padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6), child: Text(title!, style: KT.xb.copyWith(color: K.mutedFg))),
        KCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Column(children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, thickness: 1, color: K.border),
              rows[i],
            ],
          ]),
        ),
      ]);
}

/// برگه‌ی پایین با دستگیره
Future<T?> showKSheet<T>(BuildContext context, Widget Function(BuildContext) builder, {bool scroll = true}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: K.bg,
    barrierColor: const Color(0x8C0F2A1F),
    shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (c) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.9),
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SizedBox(height: 10),
              Center(child: Container(width: 40, height: 5, decoration: ShapeDecoration(color: K.border, shape: const StadiumBorder()))),
              const SizedBox(height: 10),
              Flexible(
                child: scroll
                    ? SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 20), child: builder(c))
                    : Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 20), child: builder(c)),
              ),
            ]),
          ),
        ),
      ),
    ),
  );
}

/// حالت خالی/خطا در وسط صفحه
class KEmpty extends StatelessWidget {
  final IconData icon;
  final Tone tone;
  final String title;
  final String? body;
  final List<Widget> actions;
  const KEmpty({super.key, required this.icon, this.tone = Tone.neutral, required this.title, this.body, this.actions = const []});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          KGlyph(icon, tone: tone, size: 80),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: KT.h2),
          if (body != null) ...[
            const SizedBox(height: 6),
            Text(body!, textAlign: TextAlign.center, style: KT.s.copyWith(color: K.mutedFg)),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 20),
            for (var i = 0; i < actions.length; i++) ...[if (i > 0) const SizedBox(height: 8), actions[i]],
          ],
        ]),
      );
}

/// حلقه‌ی روزهای مانده تا آب (۵۲) — موعد رسیده = سفالی و متن «امروز»
class KWaterRing extends StatelessWidget {
  final double fraction;
  final int daysLeft;
  final double size;
  const KWaterRing({super.key, required this.fraction, required this.daysLeft, this.size = 52});

  @override
  Widget build(BuildContext context) {
    final due = daysLeft <= 0;
    final low = !due && fraction < 0.25;
    final c = due || low ? K.clay : K.water;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox.expand(
          child: CircularProgressIndicator(
            value: due ? 1 : fraction.clamp(0.02, 1),
            strokeWidth: size * 0.07,
            color: c,
            backgroundColor: K.muted,
            strokeCap: StrokeCap.butt,
          ),
        ),
        if (due)
          Text('امروز', style: KT.x.copyWith(color: K.clay, fontSize: 12, fontWeight: FontWeight.w600))
        else
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_fa(daysLeft), style: KT.x.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: K.fg, height: 1.15)),
            Text('روز', style: KT.x.copyWith(fontSize: 10, fontWeight: FontWeight.w400, color: K.mutedFg, height: 1.1)),
          ]),
      ]),
    );
  }

  static String _fa(int n) => n.toString().replaceAllMapped(RegExp(r'\d'), (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)]);
}
