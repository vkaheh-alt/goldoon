import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app.dart';
import '../data/plant.dart';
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
double tabBarSpace(BuildContext context) => 126 + MediaQuery.of(context).padding.bottom;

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
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(children: [
        Expanded(child: Text(title, style: T.title2)),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!, style: T.callout.copyWith(color: g.tint, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

/// یک بخش سفید که ردیف‌ها را با جداکننده کنار هم می‌گذارد
class GroupedSection extends StatelessWidget {
  final List<Widget> rows;
  final double dividerInset;
  final Color? color;
  const GroupedSection({super.key, required this.rows, this.dividerInset = 60, this.color});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final items = <Widget>[];
    for (var i = 0; i < rows.length; i++) {
      items.add(rows[i]);
      if (i < rows.length - 1) {
        items.add(Padding(
          padding: EdgeInsetsDirectional.only(start: dividerInset),
          child: Container(height: 0.5, color: g.line),
        ));
      }
    }
    return ClipRRect(
      borderRadius: sectionRadius,
      child: Material(color: color ?? g.card, child: Column(children: items)),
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
        decoration: BoxDecoration(color: bg.withOpacity(0.16), borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, size: 21, color: Color.lerp(bg, Colors.white, 0.15)),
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
                Text(title, style: T.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Text(subtitle!, style: T.footnote.copyWith(color: g.muted), maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
            // مقدار و فلش به لبه‌ی انتهایی (چپ) می‌چسبند؛ عنوان بقیه‌ی جا را می‌گیرد
            if (value != null) ...[
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.36),
                child: Text(value!,
                    style: T.callout.copyWith(color: valueColor ?? g.muted),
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
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Material(
      color: g.fill,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(text, style: T.callout.copyWith(color: g.tint, fontWeight: FontWeight.w600, height: 1.3)),
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  final String text;
  final Color bg, fg;
  const Tag(this.text, this.bg, this.fg, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: T.caption.copyWith(color: fg, fontWeight: FontWeight.w600)),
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
        return Icon(Icons.local_florist_rounded, size: s.clamp(16, 120).toDouble(), color: g.tint.withOpacity(0.55));
      }),
    );
    if (file != null && File(file!).existsSync()) {
      return ClipRRect(
        borderRadius: radius,
        child: Image.file(File(file!), width: width, height: height, fit: BoxFit.cover, cacheWidth: 720,
            errorBuilder: (_, __, ___) => fallback),
      );
    }
    return ClipRRect(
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
    final g = G.of(context);
    final (bg, fg) = switch (kind) {
      BannerKind.neutral => (g.fill, g.ink),
      BannerKind.warning => (g.warnBg, g.warnFg),
      BannerKind.danger => (g.dangerBg, g.dangerFg),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Icon(icon, size: 18, color: fg),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: T.footnote.copyWith(color: fg))),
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
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          color: g.mint,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: g.tint.withOpacity(0.18), blurRadius: 40)],
        ),
        child: Icon(icon, size: 56, color: g.tint),
      ),
      const SizedBox(height: 16),
      Text(title, style: T.title2, textAlign: TextAlign.center),
      const SizedBox(height: 6),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Text(body, style: T.callout.copyWith(color: g.muted), textAlign: TextAlign.center),
      ),
    ]);
  }
}

/// دکمه‌ی اصلی تمام‌عرض (برای صفحه‌هایی که نوار شیشه‌ای ندارند)
/// رنگ‌ها و سایه‌های مشترک دکمه‌های «دانه»
class Seed {
  static const top = Color(0xFF6BFFAA);
  static const mid = Color(0xFF3CF58C);
  static const bottom = Color(0xFF1FD070);
  static const core = Color(0xFF04160C);
  /// لبه‌ی زیرین دکمه‌های برجسته
  static const edge = Color(0xFF17A955);

  static const gradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.45, 1],
    colors: [top, mid, bottom],
  );

  /// گوی سبز (دکمه‌ی گرد اصلی)
  static const orb = RadialGradient(
    center: Alignment(-0.3, -0.4),
    radius: 0.9,
    stops: [0, 0.45, 1],
    colors: [Color(0xFF9BFFC6), mid, Color(0xFF14B85E)],
  );

  static List<BoxShadow> glow({double strength = 1}) => [
        BoxShadow(color: mid.withOpacity(0.7 * strength), blurRadius: 32, offset: const Offset(0, 14), spreadRadius: -12),
      ];
}

/// پایه‌ی دکمه‌های «برجسته»: یک رویه که روی لبه‌ی تیره‌تر زیرینش نشسته؛
/// با فشار، رویه واقعاً پایین می‌رود و لبه پنهان می‌شود (لمسی و به‌یادماندنی).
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

  const Tactile({
    super.key,
    required this.child,
    required this.onTap,
    this.height = 60,
    this.width,
    this.lip = 5,
    this.radius = const BorderRadius.all(Radius.circular(20)),
    this.face = Seed.mid,
    this.edge = Seed.edge,
    this.glow = true,
    this.label,
    this.haptic = TapFeel.light,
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
    final lip = widget.lip;
    final pressed = _down || !enabled;
    final dur = Motion.reduced(context) ? Duration.zero : const Duration(milliseconds: 80);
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
        child: Stack(children: [
          // لبه‌ی زیرین
          Positioned(
            left: 0,
            right: 0,
            top: lip,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: enabled ? widget.edge : const Color(0xFF151C18),
                borderRadius: widget.radius,
                boxShadow: enabled && widget.glow && !_down
                    ? [BoxShadow(color: widget.face.withOpacity(0.55), blurRadius: 24, offset: const Offset(0, 8), spreadRadius: -10)]
                    : const [],
              ),
            ),
          ),
          // رویه: با فشار به اندازه‌ی لبه پایین می‌رود
          AnimatedPadding(
            duration: dur,
            curve: Curves.easeOut,
            padding: EdgeInsets.only(top: pressed ? lip : 0, bottom: pressed ? 0 : lip),
            child: Container(
              width: widget.width,
              height: widget.height,
              decoration: BoxDecoration(color: enabled ? widget.face : const Color(0xFF1C2621), borderRadius: widget.radius),
              alignment: Alignment.center,
              child: widget.child,
            ),
          ),
        ]),
      ),
    );
  }
}

/// دکمه‌ی اصلی «برجسته»: سبز درخشان روی لبه‌ی سبز تیره
class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool loading;
  const PrimaryButton(this.text, this.onTap, {super.key, this.icon, this.loading = false});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final enabled = onTap != null && !loading;
    final fg = enabled ? Seed.core : g.muted;
    return Tactile(
      onTap: enabled ? onTap : null,
      width: double.infinity,
      haptic: TapFeel.medium,
      label: text,
      child: loading
          ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: g.ink))
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 22, color: fg), const SizedBox(width: 10)],
                Flexible(
                  child: Text(text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.headline.copyWith(height: 1.2, color: fg, fontWeight: FontWeight.w900)),
                ),
              ]),
            ),
    );
  }
}

/// دکمه‌ی دوم «برجسته»: تیره روی لبه‌ی تیره‌تر
class SecondaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  const SecondaryButton(this.text, this.onTap, {super.key, this.icon});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Tactile(
      onTap: onTap,
      height: 54,
      lip: 4,
      radius: BorderRadius.circular(18),
      width: double.infinity,
      face: const Color(0xFF1C2621),
      edge: const Color(0xFF0E1512),
      glow: false,
      label: text,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 20, color: g.tint), const SizedBox(width: 8)],
          Flexible(
            child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.headline.copyWith(height: 1.2, color: g.ink, fontSize: 15, fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }
}

/// دکمه‌ی گرد پرشده (مثل تنظیمات در سربرگ)
class FillIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const FillIconButton(this.icon, this.label, this.onTap, {super.key});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Pressable(
      onTap: onTap,
      label: label,
      scale: 0.9,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1E2823), Color(0xFF121915)]),
          border: Border.all(color: g.line),
          boxShadow: const [BoxShadow(color: Color(0xCC000000), blurRadius: 18, offset: Offset(0, 8), spreadRadius: -10)],
        ),
        child: Icon(icon, size: 22, color: g.ink),
      ),
    );
  }
}

/// پیام کوتاه پایین صفحه، با دکمه‌ی اختیاری (مثلاً «برگرداندن»)
void showToast(BuildContext context, String text, {String? action, VoidCallback? onAction, double bottom = 0}) {
  final g = G.of(context);
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Row(children: [
      Icon(Icons.check_circle_rounded, size: 20, color: g.tint),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: T.callout.copyWith(color: g.ink, height: 1.4))),
    ]),
    duration: const Duration(seconds: 4),
    // پیام‌های دکمه‌دار در فلاتر جدید به‌طور پیش‌فرض ماندگارند؛ این‌جا باید خودش برود
    persist: false,
    // بالاتر از تب‌بار یا نوار پایین صفحه، تا روی دکمه‌ها نیفتد
    margin: EdgeInsets.fromLTRB(16, 0, 16, bottom > 0 ? bottom + 28 : 16),
    padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 4, 6),
    backgroundColor: const Color(0xFF1C2621),
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: g.line)),
    dismissDirection: DismissDirection.down,
    showCloseIcon: true,
    closeIconColor: g.muted,
    action: action == null ? null : SnackBarAction(label: action, textColor: g.tint, onPressed: onAction ?? () {}),
  ));
}

Future<bool> confirmDialog(BuildContext context, String title, String body, String confirm, {bool destructive = false}) async {
  final g = G.of(context);
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: g.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text(title, style: T.headline),
      content: Text(body, style: T.callout.copyWith(color: g.muted)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text('انصراف', style: TextStyle(color: g.ink))),
        FilledButton(
          onPressed: () => Navigator.pop(c, true),
          style: FilledButton.styleFrom(backgroundColor: destructive ? g.dangerFg : g.tint, foregroundColor: destructive ? Colors.black : g.onTint),
          child: Text(confirm),
        ),
      ],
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
        child: Icon(Icons.chevron_left_rounded, size: size, color: color ?? G.of(context).muted),
      );
}
