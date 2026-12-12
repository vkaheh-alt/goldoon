import 'dart:math' as math;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app.dart';
import '../data/plant.dart';
import 'ph.dart';
import 'kit.dart';
import 'theme.dart';

/*
 * اجزای مشترک به سبک iOS 26: بخش‌های گروه‌بندی‌شده با گوشه‌ی ۲۶، ردیف‌های حداقل ۵۶،
 * جداکننده‌ی باریک، تیتر بخش درشت، برچسب‌ها، عکس گیاه.
 */

const sectionRadius = BorderRadius.all(Radius.circular(24));

/// هر چیز قابل لمس: موقع فشار کمی کوچک می‌شود و لرزش ریز می‌دهد (با «کاهش حرکت» بدون انیمیشن)
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;
  final String? label;
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.95, this.haptic = true, this.label});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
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

/// فاصله‌ی ته محتوای صفحه‌های تب‌دار تا زیر تب‌بار شناور نماند
double tabBarSpace(BuildContext context) => 112 + MediaQuery.of(context).padding.bottom;

Future<void> openUrl(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionTitle(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Row(children: [
          Expanded(child: Text(title, style: KT.pb)),
          if (action != null) GestureDetector(onTap: onAction, child: Text(action!, style: KT.xm.copyWith(color: K.leaf))),
        ]),
      );
}

/// یک بخش سفید که ردیف‌ها را با جداکننده کنار هم می‌گذارد
class GroupedSection extends StatelessWidget {
  final List<Widget> rows;
  final double dividerInset;
  final Color? color;
  const GroupedSection({super.key, required this.rows, this.dividerInset = 60, this.color});

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < rows.length; i++) {
      items.add(rows[i]);
      if (i < rows.length - 1) {
        items.add(Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Container(height: 1, color: K.border)));
      }
    }
    return Container(
      decoration: ShapeDecoration(color: color ?? K.card, shape: kShape(22, side: color == null ? K.border : null)),
      clipBehavior: Clip.antiAlias,
      child: Material(color: Colors.transparent, child: Column(children: items)),
    );
  }
}

/// آیکون رنگی کوچک ردیف (مثل Settings اپل)
class RowIcon extends StatelessWidget {
  final IconData icon;
  final Color bg;
  const RowIcon(this.icon, this.bg, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        decoration: ShapeDecoration(color: bg.withOpacity(0.13), shape: kShape(12)),
        child: Icon(icon, size: 20, color: Color.lerp(bg, Colors.black, 0.3)),
      );
}

/// ردیف استاندارد: leading + عنوان/زیرعنوان + مقدار یا trailing (شِورون اگر قابل لمس است)
class ListRow extends StatelessWidget {
  final String title;
  final String? subtitle, value;
  final Color? valueColor;
  final Widget? leading, trailing;
  final VoidCallback? onTap;
  final bool? chevron;

  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.valueColor,
    this.leading,
    this.trailing,
    this.onTap,
    this.chevron,
  });

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: KT.sb, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Text(subtitle!, style: KT.x.copyWith(color: K.mutedFg), maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
            // مقدار و فلش به لبه‌ی انتهایی (چپ) می‌چسبند؛ عنوان بقیه‌ی جا را می‌گیرد
            if (value != null) ...[
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.36),
                child: Text(value!,
                    style: KT.s.copyWith(color: valueColor ?? K.mutedFg),
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
            ],
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
            if ((chevron ?? onTap != null) && trailing == null) ...[
              const SizedBox(width: 2),
              ForwardChevron(color: g.muted.withOpacity(0.6)),
            ],
          ]),
        ),
      ),
    );
  }
}

/// دکمه‌ی کپسولی کوچک داخل ردیف (پرشده با خاکستری سیستمی، متن سبز)
class RowCapsule extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const RowCapsule(this.text, this.onTap, {super.key});

  @override
  Widget build(BuildContext context) => KButton(text, onTap, variant: KVariant.secondary, size: KSize.sm, expand: false);
}

class Tag extends StatelessWidget {
  final String text;
  final Color bg, fg;
  const Tag(this.text, this.bg, this.fg, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: ShapeDecoration(color: bg, shape: const StadiumBorder()),
        child: Text(text, style: KT.xb.copyWith(color: fg, height: 1.3)),
      );
}

/// برچسب‌های نور و سمیت یک گیاه
List<Widget> plantTags(BuildContext context, Plant p, {bool long = false}) {
  final g = G.of(context);
  return [
    Tag(p.lightFa, g.warnBg, g.warnFg),
    switch (p.petToxicity) {
      'TOXIC' => Tag(long ? p.toxicityFa : 'سمی', g.dangerBg, g.dangerFg),
      'NON_TOXIC' => Tag(long ? p.toxicityFa : 'ایمن', g.mint, g.tint),
      _ => Tag(long ? p.toxicityFa : 'سمیت نامشخص', g.fill, g.muted),
    },
  ];
}

/// عکس واقعی گیاه (از ویکی‌مدیا کامنز)؛ اگر عکسی نیست، آیکون گیاه روی زمینه‌ی سبز روشن
class PlantPhoto extends StatelessWidget {
  final String? speciesId;
  final BorderRadius radius;
  final double? width, height;

  /// عکس شخصی کاربر از گیاه خودش (اگر باشد و فایلش هنوز موجود باشد، به‌جای عکس دانشنامه)
  final String? file;
  const PlantPhoto(this.speciesId, {super.key, this.radius = BorderRadius.zero, this.width, this.height, this.file});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final has = App.I.plants.hasPhoto(speciesId);
    final fallback = Container(
      width: width,
      height: height,
      color: g.mint,
      alignment: Alignment.center,
      child: LayoutBuilder(builder: (c, box) {
        final s = (box.maxHeight.isFinite ? box.maxHeight : 80) * 0.45;
        return Icon(Ph.flowerFill, size: s.clamp(16, 120).toDouble(), color: g.tint.withOpacity(0.55));
      }),
    );
    if (file != null && File(file!).existsSync()) {
      return ClipRSuperellipse(
        borderRadius: radius,
        child: Image.file(File(file!), width: width, height: height, fit: BoxFit.cover, cacheWidth: 720,
            errorBuilder: (_, __, ___) => fallback),
      );
    }
    return ClipRSuperellipse(
      borderRadius: radius,
      child: has
          ? Image.asset(
              PlantRepository.photoAsset(speciesId!),
              width: width,
              height: height,
              fit: BoxFit.cover,
              cacheWidth: 720,
              errorBuilder: (_, __, ___) => fallback,
            )
          : fallback,
    );
  }
}

/// عکس گرد گیاه
class PlantBubble extends StatelessWidget {
  final String? speciesId;
  final double size;
  final double? radius;
  const PlantBubble(this.speciesId, this.size, {super.key, this.radius});

  @override
  Widget build(BuildContext context) => PlantPhoto(
        speciesId,
        width: size,
        height: size,
        radius: BorderRadius.circular(radius ?? size / 2),
      );
}

enum BannerKind { neutral, warning, danger }

class BannerBox extends StatelessWidget {
  final String text;
  final IconData icon;
  final BannerKind kind;
  final String? action;
  final VoidCallback? onAction;
  const BannerBox(this.text, this.icon, this.kind, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      BannerKind.neutral => (K.muted, K.fgAlt),
      BannerKind.warning => (K.sunSubtle, K.sun),
      BannerKind.danger => (K.claySubtle, K.clay),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: ShapeDecoration(color: bg, shape: kShape(16)),
      child: Row(children: [
        Icon(icon, size: 18, color: fg),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: KT.x.copyWith(color: fg, height: 1.6))),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!, style: T.footnote.copyWith(color: fg, fontWeight: FontWeight.w700))),
      ]),
    );
  }
}

/// حالت خالی/خطای تمام‌صفحه
class StateMessage extends StatelessWidget {
  final IconData icon;
  final String title, body;
  const StateMessage(this.icon, this.title, this.body, {super.key});

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        KGlyph(icon, tone: Tone.leaf, size: 88),
        const SizedBox(height: 16),
        Text(title, style: KT.h2, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(body, style: KT.s.copyWith(color: K.mutedFg), textAlign: TextAlign.center),
        ),
      ]);
}

/// دکمه‌ی اصلی تمام‌عرض (برای صفحه‌هایی که نوار شیشه‌ای ندارند)
/// رنگ‌ها و سایه‌های مشترک دکمه‌های «دانه»
class Seed {
  static const top = Color(0xFF8AA864);
  static const mid = Color(0xFF1B4332);
  static const bottom = Color(0xFF0F2E22);
  static const core = Colors.white;
  /// (قدیمی) لبه‌ی زیرین؛ در طراحی ۳ دکمه‌ها تخت‌اند
  static const edge = Color(0xFF0F2E22);

  static const gradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF86A55E), Color(0xFF2D6A4F)],
  );

  /// دکمه‌ی گرد اصلی
  static const orb = RadialGradient(
    center: Alignment(-0.3, -0.4),
    radius: 0.9,
    colors: [Color(0xFF8DAA66), Color(0xFF2D6A4F)],
  );

  static List<BoxShadow> glow({double strength = 1}) => [
        BoxShadow(color: const Color(0xFF2D6A4F).withOpacity(0.55 * strength), blurRadius: 26, offset: const Offset(0, 12), spreadRadius: -10),
      ];
}

/// پایه‌ی دکمه‌ها در طراحی ۳: سطح تخت با گوشه‌ی گرد؛ با فشار نرم کوچک می‌شود و فنری برمی‌گردد.
/// (پارامترهای lip و edge از نسخه‌ی قبلی مانده‌اند و دیگر اثری ندارند.)
class Tactile extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double height;
  final double? width;
  final double lip;
  final BorderRadius radius;
  final Color face, edge;
  final bool glow;
  final String? label;
  final TapFeel haptic;
  final BoxBorder? border;

  const Tactile({
    super.key,
    required this.child,
    required this.onTap,
    this.height = 62,
    this.width,
    this.lip = 0,
    this.radius = const BorderRadius.all(Radius.circular(22)),
    this.face = Seed.mid,
    this.edge = Seed.edge,
    this.glow = true,
    this.label,
    this.haptic = TapFeel.light,
    this.border,
  });

  @override
  State<Tactile> createState() => _TactileState();
}

enum TapFeel { light, medium }

class _TactileState extends State<Tactile> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final reduced = Motion.reduced(context);
    final face = enabled ? widget.face : const Color(0xFFE9E4DA);
    final showGlow = enabled && widget.glow && !_down && face.computeLuminance() < 0.6;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) => _set(false),
        onTap: !enabled
            ? null
            : () {
                widget.haptic == TapFeel.medium ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: _down && !reduced ? 0.96 : 1,
          duration: _down ? Motion.fast : Motion.medium,
          curve: _down ? Curves.easeOut : Motion.spring,
          child: AnimatedContainer(
            duration: reduced ? Duration.zero : Motion.medium,
            curve: Motion.out,
            width: widget.width,
            height: widget.height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _down ? Color.lerp(face, Colors.black, 0.06) : face,
              borderRadius: widget.radius,
              border: widget.border,
              boxShadow: showGlow
                  ? [BoxShadow(color: face.withOpacity(0.45), blurRadius: 22, offset: const Offset(0, 10), spreadRadius: -10)]
                  : const [],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// دکمه‌ی اصلی (کیت بَرگا)
class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool loading;
  const PrimaryButton(this.text, this.onTap, {super.key, this.icon, this.loading = false});

  @override
  Widget build(BuildContext context) => KButton(text, onTap, icon: icon, loading: loading);
}

/// دکمه‌ی دوم (کیت بَرگا: حاشیه‌دار)
class SecondaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  const SecondaryButton(this.text, this.onTap, {super.key, this.icon});

  @override
  Widget build(BuildContext context) => KButton(text, onTap, icon: icon, variant: KVariant.outline);
}

/// دکمه‌ی گرد سربرگ
class FillIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const FillIconButton(this.icon, this.label, this.onTap, {super.key});

  @override
  Widget build(BuildContext context) => KIconButton(icon, label, onTap, variant: KVariant.outline);
}

/// پیام کوتاه پایین صفحه، با دکمه‌ی اختیاری (مثلاً «برگرداندن»)
/// شل (صفحه‌ی تب‌دار) وقتی روی صفحه است true می‌شود
bool shellMounted = false;

/// جای پیام: همیشه پایین صفحه؛ اگر تب‌بار پایین دیده می‌شود (صفحه‌ی اصلی، بدون صفحه‌ی بازشده روی آن) درست بالای آن.
/// [bottom] فقط برای صفحه‌هایی است که دکمه‌ی ثابت پایین دارند (ارتفاع آن دکمه).
double toastBottomMargin(BuildContext context, {double bottom = 0}) {
  final nav = Navigator.maybeOf(context, rootNavigator: true);
  final tabBarVisible = shellMounted && !(nav?.canPop() ?? false);
  final safe = MediaQuery.of(context).viewPadding.bottom;
  // اسنک‌بار شناور خودش بالای ناحیه‌ی امن می‌نشیند؛ تب‌بار ۶۶ بلندی دارد و حداقل ۱۸ از پایین فاصله
  final tab = tabBarVisible ? 66 + math.max(safe, 18) - safe + 10 : 0.0;
  return 12 + tab + bottom;
}

void showToast(BuildContext context, String text, {String? action, VoidCallback? onAction, double bottom = 0}) {
  final m = ScaffoldMessenger.of(context);
  final margin = toastBottomMargin(context, bottom: bottom);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Row(children: [
      const Icon(Ph.checkCircleFill, size: 20, color: K.leafBright),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: KT.sm.copyWith(color: K.onPrimary, height: 1.4))),
    ]),
    duration: const Duration(seconds: 4),
    // پیام‌های دکمه‌دار در فلاتر جدید به‌طور پیش‌فرض ماندگارند؛ این‌جا باید خودش برود
    persist: false,
    margin: EdgeInsets.fromLTRB(16, 0, 16, margin),
    padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 4, 6),
    backgroundColor: K.night,
    elevation: 0,
    shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22)),
    dismissDirection: DismissDirection.down,
    showCloseIcon: true,
    closeIconColor: const Color(0xFFBDBDB8),
    action: action == null ? null : SnackBarAction(label: action, textColor: K.leafBright, onPressed: onAction ?? () {}),
  ));
}

Future<bool> confirmDialog(BuildContext context, String title, String body, String confirm, {bool destructive = false}) async {
  final r = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x8C0F2A1F),
    builder: (c) => Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: K.card,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: kShape(28),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            KGlyph(destructive ? Ph.warning : Ph.question, tone: destructive ? Tone.clay : Tone.leaf, size: 48),
            const SizedBox(height: 14),
            Text(title, style: KT.h3.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(body, style: KT.s.copyWith(color: K.mutedFg)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: KButton('انصراف', () => Navigator.pop(c, false), variant: KVariant.outline, size: KSize.lg)),
              const SizedBox(width: 8),
              Expanded(child: KButton(confirm, () => Navigator.pop(c, true), variant: destructive ? KVariant.destructive : KVariant.primary, size: KSize.lg)),
            ]),
          ]),
        ),
      ),
    ),
  );
  return r ?? false;
}

/// متن چپ‌به‌راست (نام علمی)
class LtrText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  const LtrText(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Text(text, style: style, textAlign: TextAlign.right),
      );
}


/// فلش «برو جلو» که در فارسی همیشه رو به چپ است.
/// آیکون‌های فلش متریال در راست‌به‌چپ خودشان برعکس می‌شوند؛ این‌جا جهت ثابت می‌ماند.
class ForwardChevron extends StatelessWidget {
  final Color? color;
  final double size;
  const ForwardChevron({super.key, this.color, this.size = 22});

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Icon(Ph.caretLeft, size: size, color: color ?? G.of(context).muted),
      );
}
