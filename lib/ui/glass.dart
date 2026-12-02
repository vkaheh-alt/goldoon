import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'theme.dart';
import 'widgets.dart' show Pressable, Seed, Tactile;

/*
 * Liquid Glass روی فلاتر
 * ----------------------
 * قواعد از راهنمای طراحی اپل (HIG › Materials و «Adopting Liquid Glass»):
 *  - شیشه فقط برای لایه‌ی ناوبری و کنترل‌ها (تب‌بار، دکمه‌های شناور، نوار پایین)، هرگز روی محتوا.
 *  - شیشه روی شیشه نمی‌آید.
 *  - regular پیش‌فرض است؛ clear فقط روی عکس/مدیا و همیشه با لایه‌ی تیره‌کننده‌ی زیرش.
 *  - رنگ (tint) فقط برای کار اصلی صفحه.
 * بلور با BackdropFilter خود فلاتر ساخته می‌شود. اگر کاربر «کنتراست بالا» را روشن کرده باشد
 * شیشه پررنگ و تقریباً مات می‌شود (معادل Reduce Transparency).
 */

enum GlassVariant { regular, clear }

class Glass extends StatelessWidget {
  final Widget child;
  final BorderRadius radius;
  final GlassVariant variant;
  final bool? dark;
  final EdgeInsetsGeometry padding;

  const Glass({
    super.key,
    required this.child,
    this.radius = const BorderRadius.all(Radius.circular(999)),
    this.variant = GlassVariant.regular,
    this.dark,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = dark ?? G.of(context).dark;
    final solid = MediaQuery.of(context).highContrast;
    final clear = variant == GlassVariant.clear;
    final tint = clear
        ? const Color(0x29FFFFFF)
        : isDark
            ? const Color(0xD9161E1A)
            : const Color(0x94FFFFFF);
    final solidColor = clear ? const Color(0xB3000000) : (isDark ? const Color(0xFA161E1A) : const Color(0xF5F9F9F9));
    final rim = clear ? const Color(0x40FFFFFF) : (isDark ? const Color(0xFF26332C) : const Color(0xE6FFFFFF));

    Widget content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: solid ? solidColor : null,
        borderRadius: radius,
        border: Border.all(color: rim, width: 1),
        gradient: solid
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [tint, Color.alphaBlend(const Color(0x08000000), tint)],
              ),
      ),
      child: child,
    );
    if (!solid) {
      content = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: clear ? 10 : 18, sigmaY: clear ? 10 : 18),
        child: content,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: clear
            ? const []
            : const [BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, 10), spreadRadius: -6)],
      ),
      child: ClipRRect(borderRadius: radius, child: content),
    );
  }
}

/// دکمه‌ی گرد شیشه‌ای ۴۴ (حداقل ناحیه‌ی لمس اپل) — برای دکمه‌های شناور روی محتوا.
class GlassIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final GlassVariant variant;
  final bool? dark;
  final double size;

  const GlassIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.variant = GlassVariant.regular,
    this.dark,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = dark ?? G.of(context).dark;
    final fg = (variant == GlassVariant.clear || isDark) ? Colors.white : Colors.black;
    return Semantics(
      button: true,
      label: label,
      child: Glass(
        variant: variant,
        dark: dark,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: size, height: size, child: Icon(icon, size: 21, color: fg)),
          ),
        ),
      ),
    );
  }
}

/// نوار پایین شناور شیشه‌ای (برای کار اصلی صفحه)
class GlassBottomBar extends StatelessWidget {
  final List<Widget> children;
  final bool? dark;
  const GlassBottomBar({super.key, required this.children, this.dark});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Glass(
        dark: dark,
        radius: BorderRadius.circular(34),
        padding: const EdgeInsets.all(8),
        child: Row(children: children),
      ),
    );
  }
}

/// دکمه‌ی اصلی رنگی (تنها عنصر tint شده‌ی صفحه)
class TintedCapsule extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color, textColor;
  final bool expand;

  const TintedCapsule({
    super.key,
    required this.text,
    required this.onTap,
    this.icon,
    this.color,
    this.textColor,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final enabled = onTap != null;
    final bg = enabled ? (color ?? g.tint) : g.skeleton;
    final fg = enabled ? (textColor ?? g.onTint) : g.muted;
    final row = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 20, color: fg), const SizedBox(width: 8)],
        Flexible(
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.headline.copyWith(color: fg, height: 1.2)),
        ),
      ],
    );
    return Tactile(
      onTap: onTap,
      width: expand ? double.infinity : null,
      height: 56,
      radius: BorderRadius.circular(20),
      face: enabled && color != null ? color! : Seed.mid,
      edge: enabled && color != null ? Color.lerp(color!, Colors.black, 0.35)! : Seed.edge,
      label: text,
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 22), child: row),
    );
  }
}

/// دکمه‌ی گرد خنثی (پرشده با خاکستری سیستمی) داخل نوار شیشه‌ای
class FillCircleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool? dark;
  const FillCircleButton({super.key, required this.icon, required this.label, required this.onTap, this.dark});

  @override
  Widget build(BuildContext context) {
    final isDark = dark ?? G.of(context).dark;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: isDark ? const Color(0xFF1C2621) : const Color(0x29787880),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(width: 52, height: 52, child: Icon(icon, color: isDark ? Colors.white : Colors.black)),
        ),
      ),
    );
  }
}
