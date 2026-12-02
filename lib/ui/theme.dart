import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// رنگ‌های Liquid Glass: رنگ‌های سیستمی iOS و فقط یک رنگ تأکید (سبز) برای کار اصلی هر صفحه.
class G {
  final Color ground, card, mint, tint, ink, muted, line, skeleton;
  final Color warnBg, warnFg, dangerBg, dangerFg, waterBg, waterFg, fill;
  final bool dark;
  const G({
    required this.ground,
    required this.card,
    required this.mint,
    required this.tint,
    required this.ink,
    required this.muted,
    required this.line,
    required this.skeleton,
    required this.warnBg,
    required this.warnFg,
    required this.dangerBg,
    required this.dangerFg,
    required this.waterBg,
    required this.waterFg,
    required this.fill,
    required this.dark,
  });

  static const light = G(
    ground: Color(0xFFF2F2F7),
    card: Colors.white,
    mint: Color(0xFFE3F3E8),
    tint: Color(0xFF1F8A4C),
    ink: Colors.black,
    muted: Color(0x993C3C43),
    line: Color(0x2E3C3C43),
    skeleton: Color(0xFFE5E5EA),
    warnBg: Color(0xFFFFF2DE),
    warnFg: Color(0xFF8A4B00),
    dangerBg: Color(0xFFFFE6E4),
    dangerFg: Color(0xFFC4161C),
    waterBg: Color(0xFFE2EFFF),
    waterFg: Color(0xFF0A5DC2),
    fill: Color(0x1F787880),
    dark: false,
  );

  /// «گلخانه‌ی شب»: پالت اصلی اپ از نسخه‌ی ۰٫۶
  static const darkMode = G(
    ground: Color(0xFF0B110E),
    card: Color(0xFF141C18),
    mint: Color(0xFF12291C),
    tint: Color(0xFF3CF58C),
    ink: Color(0xFFEEF5F0),
    muted: Color(0xFF9DAAA2),
    line: Color(0xFF26332C),
    skeleton: Color(0xFF1C2621),
    warnBg: Color(0xFF2E2410),
    warnFg: Color(0xFFFFB547),
    dangerBg: Color(0xFF331618),
    dangerFg: Color(0xFFFF7B7B),
    waterBg: Color(0xFF0F2533),
    waterFg: Color(0xFF5CC8FF),
    fill: Color(0xFF1C2621),
    dark: true,
  );

  /// متن روی سبز درخشان
  Color get onTint => dark ? const Color(0xFF04160C) : Colors.white;

  /// فعلاً کل اپ با پالت شب نمایش داده می‌شود
  static G of(BuildContext context) => darkMode;
}

/// شکل امضای گلدون: برگ — دو گوشه‌ی مقابل خیلی گرد، دو گوشه‌ی دیگر کم‌انحنا
BorderRadius leafRadius(double big, double small, {bool flip = false}) => flip
    ? BorderRadius.only(
        topLeft: Radius.circular(small), topRight: Radius.circular(big),
        bottomRight: Radius.circular(small), bottomLeft: Radius.circular(big))
    : BorderRadius.only(
        topLeft: Radius.circular(big), topRight: Radius.circular(small),
        bottomRight: Radius.circular(big), bottomLeft: Radius.circular(small));

/// زمان‌بندی مشترک حرکت‌ها
class Motion {
  static const fast = Duration(milliseconds: 160);
  static const medium = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 650);
  static const spring = Cubic(0.2, 0.9, 0.3, 1.2);
  static const out = Curves.easeOutCubic;

  /// «کاهش حرکت» سیستم
  static bool reduced(BuildContext c) => MediaQuery.maybeOf(c)?.disableAnimations ?? false;
  static Duration d(BuildContext c, Duration x) => reduced(c) ? Duration.zero : x;
}
/// پالت ثابت تیره‌ی لوکس‌متر
class LuxPalette {
  static const bg = Color(0xFF0B110E);
  static const card = Color(0xFF141C18);
  static const track = Color(0xFF26332C);
  static const muted = Color(0xFF9DAAA2);
  static const green = Color(0xFF3CF58C);
  static const goodBg = Color(0xFF12291C);
  static const lowBg = Color(0xFF2E2410);
  static const lowFg = Color(0xFFFFB547);
  static const lowNum = Color(0xFFFFB547);
  static const highBg = Color(0xFF331618);
  static const highFg = Color(0xFFFF7B7B);
}

/// مقیاس تایپوگرافی شبیه iOS: Large Title ۳۲، Title ۲۲، Body ۱۶
class T {
  static const largeTitle = TextStyle(fontSize: 32, fontWeight: FontWeight.w900, height: 1.3);
  static const title1 = TextStyle(fontSize: 28, fontWeight: FontWeight.w900, height: 1.35);
  static const display = TextStyle(fontSize: 96, fontWeight: FontWeight.w900, height: 1.0);
  static const title2 = TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.5);
  static const headline = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.6);
  static const body = TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.7);
  static const bodyMedium = TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.6);
  static const callout = TextStyle(fontSize: 15, fontWeight: FontWeight.w400, height: 1.7);
  static const footnote = TextStyle(fontSize: 13, fontWeight: FontWeight.w400, height: 1.6);
  static const caption = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1.5);
  static const tab = TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, height: 1.3);
}

ThemeData buildTheme(Brightness b) {
  const g = G.darkMode;
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'Vazirmatn',
    scaffoldBackgroundColor: g.ground,
    colorScheme: ColorScheme.fromSeed(
      seedColor: g.tint,
      brightness: Brightness.dark,
      primary: g.tint,
      onPrimary: const Color(0xFF04160C),
      surface: g.card,
      onSurface: g.ink,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Vazirmatn', bodyColor: g.ink, displayColor: g.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: g.ground,
      foregroundColor: g.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: g.card,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: g.line,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: g.card, surfaceTintColor: Colors.transparent),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? const Color(0xFF04160C) : g.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? g.tint : g.fill),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: g.tint),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1C2621),
      contentTextStyle: TextStyle(fontFamily: 'Vazirmatn', color: g.ink, fontSize: 15),
      actionTextColor: g.tint,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}
