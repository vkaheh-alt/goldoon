import 'dart:math' as math;

enum LuxStatus { dark, low, good, high }

/// هدف نوری یک گیاه (بازه‌ی «مناسب»)
class LuxTarget {
  final int min;
  final int max;
  const LuxTarget(this.min, this.max);
}

class LuxMath {
  static const darkThreshold = 10.0;

  static LuxStatus status(double lux, LuxTarget t) {
    if (lux < darkThreshold) return LuxStatus.dark;
    if (lux < t.min) return LuxStatus.low;
    if (lux > t.max) return LuxStatus.high;
    return LuxStatus.good;
  }

  /// دسته‌ی کلی نور برای حالت بدون هدف
  static String categoryFa(double lux) {
    if (lux < 10) return 'تاریک';
    if (lux < 500) return 'نور کم خانه';
    if (lux < 2500) return 'نور متوسط';
    if (lux < 10000) return 'نور زیاد غیرمستقیم';
    if (lux < 25000) return 'روشنایی روز';
    return 'آفتاب مستقیم';
  }

  /// جای عدد روی نوار (۰ تا ۱) با مقیاس لگاریتمی از ۱۰ تا ۱۰۰٬۰۰۰ لوکس
  static double barPosition(double lux) {
    final lo = math.log(10), hi = math.log(100000);
    final v = math.log(lux.clamp(10, 100000).toDouble());
    return (v - lo) / (hi - lo);
  }

  /// خوانش پایدار است اگر در پنجره‌ی اخیر نوسان کمتر از ۸٪ میانگین باشد.
  static bool isStable(List<double> w, {int minSamples = 8}) {
    if (w.length < minSamples) return false;
    final avg = w.reduce((a, b) => a + b) / w.length;
    if (avg < 1) return true;
    final mx = w.reduce(math.max), mn = w.reduce(math.min);
    return (mx - mn) / avg < 0.08 || w.every((x) => (x - avg).abs() < 2);
  }

  /// ضریب کالیبراسیون معقول بین ۰٫۲ و ۵ است.
  static double? validCalibration(double reference, double raw) {
    if (reference <= 0 || raw <= 0) return null;
    final f = reference / raw;
    return (f >= 0.2 && f <= 5) ? f : null;
  }
}
