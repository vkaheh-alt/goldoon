import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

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

  /// طراحی ۳: خاکستری گرم روشن، کارت سفید، زیتونی
  static const light = G(
    ground: Color(0xFFECECEA),
    card: Colors.white,
    mint: Color(0xFFE3EBD7),
    tint: Color(0xFF5E7A3E),
    ink: Color(0xFF1B1B1B),
    muted: Color(0xFF6E6E6A),
    line: Color(0xFFE6E6E2),
    skeleton: Color(0xFFE2E2DE),
    warnBg: Color(0xFFF3EBDC),
    warnFg: Color(0xFF8A6420),
    dangerBg: Color(0xFFF6E3E0),
    dangerFg: Color(0xFFB4483A),
    waterBg: Color(0xFFE2EEF6),
    waterFg: Color(0xFF2A6F9F),
    fill: Color(0xFFF1F1EE),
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

  /// از نسخه‌ی ۰٫۹ کل اپ روشن است (طراحی ۳)
  static G of(BuildContext context) => light;

  /// زیتونی روشن برای سطح‌های بزرگ و تزئینی (پنل پایین، کمان نورسنج، دکمه‌ی دوربین)
  static const leaf = Color(0xFF7C9A55);
  /// زیتونی تیره‌تر برای دکمه‌ی داخل پنل سبز
  static const leafDeep = Color(0xFF4B6431);
  /// کارت دوم (فیلد جستجو، ردیف‌های داخل کارت)
  static const card2 = Color(0xFFF7F7F5);
  /// متن کم‌رنگ‌تر (فقط برای متن درشت یا کمکی)
  static const faint = Color(0xFF8C8C88);
  /// آب
  static const water = Color(0xFF2F7FB8);
  static const waterLight = Color(0xFF5FA8D8);
  /// سایه‌ی نرم کارت‌ها روی زمینه‌ی روشن
  static const softShadow = [BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 10), spreadRadius: -12)];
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
/// پالت نورسنج (طراحی ۳، روشن)
class LuxPalette {
  static const bg = Color(0xFFECECEA);
  static const card = Colors.white;
  static const track = Color(0xFFF1F1EE);
  static const band = Color(0xFFE3EBD7);
  static const muted = Color(0xFF6E6E6A);
  static const green = Color(0xFF7C9A55);
  static const goodBg = Color(0xFFE3EBD7);
  static const goodFg = Color(0xFF4E6B2E);
  static const lowBg = Color(0xFFF3EBDC);
  static const lowFg = Color(0xFF8A6420);
  static const lowNum = Color(0xFFB07B2C);
  static const highBg = Color(0xFFF6E3E0);
  static const highFg = Color(0xFFB4483A);
}

/// مقیاس تایپوگرافی شبیه iOS: Large Title ۳۲، Title ۲۲، Body ۱۶
class T {
  static const largeTitle = TextStyle(fontSize: 32, fontWeight: FontWeight.w900, height: 1.3, leadingDistribution: TextLeadingDistribution.even);
  static const title1 = TextStyle(fontSize: 28, fontWeight: FontWeight.w900, height: 1.35, leadingDistribution: TextLeadingDistribution.even);
  static const display = TextStyle(fontSize: 96, fontWeight: FontWeight.w900, height: 1.0, leadingDistribution: TextLeadingDistribution.even);
  static const title2 = TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.5, leadingDistribution: TextLeadingDistribution.even);
  static const headline = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.6, leadingDistribution: TextLeadingDistribution.even);
  static const body = TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.7, leadingDistribution: TextLeadingDistribution.even);
  static const bodyMedium = TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.6, leadingDistribution: TextLeadingDistribution.even);
  static const callout = TextStyle(fontSize: 15, fontWeight: FontWeight.w400, height: 1.7, leadingDistribution: TextLeadingDistribution.even);
  static const footnote = TextStyle(fontSize: 13, fontWeight: FontWeight.w400, height: 1.6, leadingDistribution: TextLeadingDistribution.even);
  static const caption = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1.5, leadingDistribution: TextLeadingDistribution.even);
  static const tab = TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, height: 1.3, leadingDistribution: TextLeadingDistribution.even);

  /// تیتر نازک طراحی ۳ (یک کلمه‌اش پررنگ می‌شود؛ ببین [TwoWeight])
  static const thin = TextStyle(fontSize: 30, fontWeight: FontWeight.w200, height: 1.3, leadingDistribution: TextLeadingDistribution.even);
  /// عدد درشت (روز، لوکس)
  static const number = TextStyle(fontSize: 52, fontWeight: FontWeight.w900, height: 1.0, leadingDistribution: TextLeadingDistribution.even);
  /// برچسب کوچک بخش‌ها
  static const overline = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.4, leadingDistribution: TextLeadingDistribution.even);
}

/// تیتر دووزنه: بخش نازک + یک کلمه‌ی پررنگ (کلمه‌ی پررنگ کامل است تا اتصال حروف نشکند)
class TwoWeight extends StatelessWidget {
  final String light, bold;
  final bool boldFirst;
  final double size;
  final Color? color;
  final TextAlign? align;
  const TwoWeight(this.light, this.bold, {super.key, this.boldFirst = false, this.size = 30, this.color, this.align});

  @override
  Widget build(BuildContext context) {
    final base = T.thin.copyWith(fontSize: size, color: color ?? G.of(context).ink);
    final b = TextSpan(text: bold, style: base.copyWith(fontWeight: FontWeight.w900));
    final l = TextSpan(text: light);
    return Text.rich(TextSpan(style: base, children: boldFirst ? [b, const TextSpan(text: ' '), l] : [l, const TextSpan(text: ' '), b]),
        textAlign: align);
  }
}

ThemeData buildTheme(Brightness b) {
  const g = G.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: 'Vazirmatn',
    scaffoldBackgroundColor: g.ground,
    colorScheme: ColorScheme.fromSeed(
      seedColor: g.tint,
      brightness: Brightness.light,
      primary: g.tint,
      onPrimary: Colors.white,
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
      systemOverlayStyle: SystemUiOverlayStyle.dark,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: g.card,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: const Color(0xFFDADAD6),
      shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: g.card, surfaceTintColor: Colors.transparent),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? G.leaf : const Color(0xFFD9D9D4)),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: g.tint),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1B1B1B),
      contentTextStyle: const TextStyle(fontFamily: 'Vazirmatn', color: Colors.white, fontSize: 15),
      actionTextColor: const Color(0xFFB9D38F),
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}
