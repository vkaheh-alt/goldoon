// منطق آبیاری هوشمند (بدون وابستگی به فلاتر، تا تست‌پذیر باشد)
//
// ایده: داده‌ی هر گیاه یک فاصله‌ی آبیاری تابستانی و یک زمستانی دارد (راهنما).
// برای گیاه کاربر فقط یک «ضریب» نگه می‌داریم: فاصله‌ی واقعی = راهنمای فصل × ضریب.
// پس با عوض شدن فصل، فاصله خودش عوض می‌شود و چیزی که یاد گرفته‌ایم از بین نمی‌رود.

/// جواب کاربر بعد از لمس خاک
enum Soil { dry, damp, wet }

/// همان تعریف داده‌ها: آبان تا بهمن (نوامبر تا فوریه) زمستان حساب می‌شود.
bool isWinterMonth(int month) => month == 11 || month == 12 || month == 1 || month == 2;

const double minFactor = 0.5, maxFactor = 2.0;

double clampFactor(double f) => f.isNaN ? 1.0 : f.clamp(minFactor, maxFactor).toDouble();

/// فاصله‌ی شخصی تابستان و زمستان از روی راهنما و ضریب
(int summer, int winter) personalDays(int guideSummer, int guideWinter, double factor) {
  final f = clampFactor(factor);
  int r(int g) => (g * f).round().clamp(1, 90);
  return (r(guideSummer), r(guideWinter));
}

/// ضریب اولیه برای گیاه‌هایی که قبل از نسخه‌ی ۰٫۸ اضافه شده‌اند: فاصله‌ی فعلی کاربر حفظ می‌شود.
double factorFromInterval(int currentInterval, int guideNow) =>
    guideNow <= 0 ? 1.0 : clampFactor(currentInterval / guideNow);

/// نتیجه‌ی یک بار چک کردن خاک
class SoilResult {
  /// ضریب جدید (اگر یادگیری خاموش باشد همان قبلی)
  final double factor;

  /// فاصله‌ی فصل فعلی، قبل و بعد
  final int before, after;

  /// برای «کمی نمه» و «خیسه»: چند روز بعد دوباره بپرسیم (۰ یعنی آب داده شد)
  final int askAgainInDays;

  const SoilResult(this.factor, this.before, this.after, this.askAgainInDays);

  bool get watered => askAgainInDays == 0;
  bool get changed => after != before;
}

/// چند روز بعد دوباره بپرسیم؛ گیاه‌هایی که باید همیشه کمی نم باشند زودتر.
int askAgainDays(String waterClass, Soil s) => switch (s) {
      Soil.dry => 0,
      Soil.damp => waterClass == 'MOIST' ? 1 : 2,
      Soil.wet => waterClass == 'MOIST' ? 2 : 4,
    };

/// یادگیری از جواب کاربر.
///
/// - «خشکه» قبل از موعد: خاک زودتر خشک شده؛ فاصله کوتاه‌تر می‌شود (حداکثر ۲ روز در هر بار).
/// - «خشکه» سر موعد یا بعدش: فقط می‌دانیم تا الان خشک شده، نه از کی؛ پس فاصله را بلند نمی‌کنیم.
/// - «کمی نمه»: یک روز بلندتر. «خیسه»: دو روز بلندتر.
/// ضریب همیشه بین نصف تا دو برابر راهنما می‌ماند.
SoilResult learnFromSoil({
  required Soil soil,
  required double factor,
  required int guideNow,
  required int currentInterval,
  required double daysSinceWater,
  required String waterClass,
  required bool learning,
}) {
  final again = askAgainDays(waterClass, soil);
  if (!learning || guideNow <= 0) return SoilResult(factor, currentInterval, currentInterval, again);
  var target = currentInterval;
  switch (soil) {
    case Soil.dry:
      if (daysSinceWater < currentInterval - 0.5) {
        final early = (currentInterval - daysSinceWater).round();
        target = currentInterval - (early / 2).ceil().clamp(1, 2);
      }
    case Soil.damp:
      target = currentInterval + 1;
    case Soil.wet:
      target = currentInterval + 2;
  }
  if (target < 1) target = 1;
  final f = clampFactor(target / guideNow);
  final after = (guideNow * f).round().clamp(1, 90);
  return SoilResult(f, currentInterval, after, again);
}

/// برنامه‌ی سفر برای یک گیاه (فاز ۳ هم از همین استفاده می‌کند)
bool needsWaterDuringTrip({required int nextWaterAfterLeavingDays, required int tripDays}) =>
    nextWaterAfterLeavingDays < tripDays;
