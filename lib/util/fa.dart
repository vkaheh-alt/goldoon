// ابزارهای فارسی: ارقام، تاریخ شمسی، «۳ روز دیگه»

const _faDigits = '۰۱۲۳۴۵۶۷۸۹';
const dayMs = 24 * 60 * 60 * 1000;

/// تبدیل ارقام لاتین به فارسی
String toFa(String s) {
  final b = StringBuffer();
  for (final ch in s.runes) {
    if (ch >= 48 && ch <= 57) {
      b.write(_faDigits[ch - 48]);
    } else {
      b.writeCharCode(ch);
    }
  }
  return b.toString();
}

/// تبدیل ارقام فارسی/عربی ورودی کاربر به لاتین برای پارس کردن
String toLatin(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final f = _faDigits.indexOf(ch);
    final a = ar.indexOf(ch);
    if (f >= 0) {
      b.write(f);
    } else if (a >= 0) {
      b.write(a);
    } else if (ch == '٫') {
      b.write('.');
    } else if (ch == '٬' || ch == ',' || ch == ' ') {
      // جداکننده‌ی هزارگان نادیده گرفته می‌شود
    } else {
      b.write(ch);
    }
  }
  return b.toString();
}

/// ۱,۲۴۰
String fa(num n) {
  final v = n.round();
  final neg = v < 0;
  final digits = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(',');
    b.write(digits[i]);
  }
  return toFa((neg ? '-' : '') + b.toString());
}

String faFactor(double f) => toFa(f.toStringAsFixed(2)).replaceAll('.', '٫');

int nowMs() => DateTime.now().millisecondsSinceEpoch;

int startOfDay(int t) {
  final d = DateTime.fromMillisecondsSinceEpoch(t);
  return DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
}

int endOfToday() {
  final d = DateTime.now();
  return DateTime(d.year, d.month, d.day, 23, 59, 59).millisecondsSinceEpoch;
}

/// «امروز»، «فردا»، «۳ روز دیگه»، «۲ روز پیش»
String relativeDayFa(int target) {
  final today = DateTime.fromMillisecondsSinceEpoch(startOfDay(nowMs()));
  final t = DateTime.fromMillisecondsSinceEpoch(startOfDay(target));
  final days = DateTime.utc(t.year, t.month, t.day).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  if (days < -1) return '${fa(-days)} روز پیش';
  if (days == -1) return 'دیروز';
  if (days == 0) return 'امروز';
  if (days == 1) return 'فردا';
  return '${fa(days)} روز دیگه';
}

/// تبدیل تاریخ میلادی به شمسی → [سال، ماه، روز]
List<int> gregorianToJalali(int gy, int gm, int gd) {
  const gdm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
  final gy2 = gm > 2 ? gy + 1 : gy;
  var days = 355666 + 365 * gy + (gy2 + 3) ~/ 4 - (gy2 + 99) ~/ 100 + (gy2 + 399) ~/ 400 + gd + gdm[gm - 1];
  var jy = -1595 + 33 * (days ~/ 12053);
  days %= 12053;
  jy += 4 * (days ~/ 1461);
  days %= 1461;
  if (days > 365) {
    jy += (days - 1) ~/ 365;
    days = (days - 1) % 365;
  }
  final jm = days < 186 ? 1 + days ~/ 31 : 7 + (days - 186) ~/ 30;
  final jd = 1 + (days < 186 ? days % 31 : (days - 186) % 30);
  return [jy, jm, jd];
}

const _jMonths = ['فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', 'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'];

/// «۱۱ آبان»
String shortDateFa(int t) {
  final d = DateTime.fromMillisecondsSinceEpoch(t);
  final j = gregorianToJalali(d.year, d.month, d.day);
  return '${fa(j[2])} ${_jMonths[j[1] - 1]}';
}

/// «دوشنبه، ۱۱ آبان»
String todayFa() {
  const days = ['دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه', 'یکشنبه'];
  final d = DateTime.now();
  return '${days[d.weekday - 1]}، ${shortDateFa(d.millisecondsSinceEpoch)}';
}
