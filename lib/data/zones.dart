import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../util/fa.dart';
import 'plant.dart';

/// زون سرمایی USDA: میانگین «سردترین دمای هر سال» در ۳۰ سال.
/// هر زون ۱۰ درجه‌ی فارنهایت (≈۵٫۶ درجه‌ی سانتی‌گراد) است و هر نیمه (a/b) ۵ درجه‌ی فارنهایت.
/// در کد زون به‌صورت عدد نیم‌زونی نگه داشته می‌شود: 9a = ۹٫۰ و 9b = ۹٫۵
class Zones {
  Zones._();

  /// میانگین کمینه‌ی سالانه (سانتی‌گراد) ← زون
  static double fromMinC(double c) {
    final f = c * 9 / 5 + 32;
    final z = (f + 60) / 10 + 1; // زون 1a از ‎-60°F شروع می‌شود
    final whole = z.floor();
    final half = (z - whole) >= 0.5 ? 0.5 : 0.0;
    return (whole + half).clamp(1.0, 13.5);
  }

  /// پایین‌ترین دمای هر نیم‌زون (سانتی‌گراد) برای توضیح به کاربر
  static double lowC(double zone) {
    final f = -60 + (zone - 1) * 10;
    return (f - 32) * 5 / 9;
  }

  /// «9b» با رقم فارسی: «۹b»
  static String label(double z) => '${toFa(z.floor().toString())}${(z - z.floor()) >= 0.5 ? 'b' : 'a'}';

  static String rangeLabel(double min, double max) => min == max ? label(min) : '${label(min)} تا ${label(max)}';

  /// بازه‌ی دمایی نیم‌زون، مثل «‎-۱۲ تا ‎-۹ درجه»
  static String tempRangeFa(double z) {
    final lo = lowC(z).round(), hi = lowC(z + 0.5).round();
    return '${_c(lo)} تا ${_c(hi)} درجه';
  }

  /// منفی با علامت منهای یونیکد و نشانه‌ی چپ‌به‌راست تا در متن فارسی «‎−۱۲» دیده شود، نه «۱۲−»
  static String _c(int c) => c < 0 ? '\u200E\u2212${toFa((-c).toString())}' : toFa(c.toString());

  static String tempFa(double c) => _c(c.round());

  /// همه‌ی نیم‌زون‌هایی که در ایران پیدا می‌شوند (از کوهستان‌های سرد تا ساحل خلیج فارس)
  static const choices = [4.0, 4.5, 5.0, 5.5, 6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0, 9.5, 10.0, 10.5, 11.0, 11.5, 12.0, 12.5];
}

/// نتیجه‌ی مقایسه‌ی زون گیاه با زون شهر کاربر (برای کاشتن در حیاط یا بالکن باز)
enum ZoneFit {
  /// منبع زون نداشت
  unknown,

  /// زمستان شهر را بیرون تحمل می‌کند
  outdoor,

  /// نیم‌زون سردتر از تحملش؛ فقط در جای گرم و محفوظ و با پوشش
  borderline,

  /// زمستان باید داخل خانه باشد
  indoorWinter,

  /// سرما مشکلی نیست، ولی زمستان شهر برایش زیادی گرم است (سرمای کافی برای خواب زمستانه ندارد)
  tooWarm,
}

extension PlantZone on Plant {
  bool get hasZone => zoneMin != null && zoneMax != null;

  ZoneFit fitFor(double? userZone) {
    if (userZone == null || !hasZone) return ZoneFit.unknown;
    if (userZone < zoneMin! - 0.5) return ZoneFit.indoorWinter;
    if (userZone < zoneMin!) return ZoneFit.borderline;
    if (userZone > zoneMax! + 0.5) return ZoneFit.tooWarm;
    return ZoneFit.outdoor;
  }
}

extension ZoneFitText on ZoneFit {
  String get shortFa => switch (this) {
        ZoneFit.outdoor => 'زمستان بیرون می‌مونه',
        ZoneFit.borderline => 'مرزی؛ با محافظت',
        ZoneFit.indoorWinter => 'زمستان داخل خونه',
        ZoneFit.tooWarm => 'زمستان شهرت براش گرمه',
        ZoneFit.unknown => 'اطلاعات زون نداریم',
      };

  String longFa(String plant, String where) => switch (this) {
        ZoneFit.outdoor => '$plant سرمای زمستان $where رو تحمل می‌کنه و می‌تونه کل سال توی حیاط یا بالکن باز بمونه.',
        ZoneFit.borderline =>
          'زمستان $where کمی سردتر از تحمل $plant است. اگه بیرون می‌مونه، کنار دیوار رو به جنوب و دور از باد بذارش و شب‌های یخبندان بپوشونش؛ مطمئن‌ترش اینه که زمستون بیاد داخل.',
        ZoneFit.indoorWinter => 'زمستان $where برای $plant خیلی سرده. تابستون می‌تونه بیرون باشه، ولی قبل از اولین سرمای پاییز باید بیاد داخل خونه.',
        ZoneFit.tooWarm => 'سرمای $where برای $plant مشکلی نیست، ولی زمستانش برای این گیاه زیادی گرمه و ممکنه خواب زمستانه و گل‌دهی‌اش خوب نباشه.',
        ZoneFit.unknown => 'منبع معتبری برای زون سرمایی $plant پیدا نکردیم.',
      };
}

class IranCity {
  final String name;
  final double lat, lon;
  const IranCity(this.name, this.lat, this.lon);
}

/// مراکز استان‌ها و چند شهر پرجمعیت دیگر
const iranCities = [
  IranCity('تهران', 35.69, 51.39),
  IranCity('مشهد', 36.30, 59.61),
  IranCity('اصفهان', 32.65, 51.67),
  IranCity('کرج', 35.84, 50.94),
  IranCity('شیراز', 29.59, 52.58),
  IranCity('تبریز', 38.08, 46.29),
  IranCity('قم', 34.64, 50.88),
  IranCity('اهواز', 31.32, 48.67),
  IranCity('کرمانشاه', 34.31, 47.07),
  IranCity('ارومیه', 37.55, 45.08),
  IranCity('رشت', 37.28, 49.58),
  IranCity('زاهدان', 29.50, 60.86),
  IranCity('همدان', 34.80, 48.51),
  IranCity('کرمان', 30.28, 57.08),
  IranCity('یزد', 31.90, 54.37),
  IranCity('اردبیل', 38.25, 48.29),
  IranCity('بندرعباس', 27.18, 56.27),
  IranCity('اراک', 34.09, 49.69),
  IranCity('زنجان', 36.67, 48.48),
  IranCity('سنندج', 35.31, 47.00),
  IranCity('قزوین', 36.27, 50.00),
  IranCity('خرم‌آباد', 33.49, 48.36),
  IranCity('گرگان', 36.84, 54.43),
  IranCity('ساری', 36.56, 53.06),
  IranCity('بوشهر', 28.97, 50.84),
  IranCity('بیرجند', 32.87, 59.22),
  IranCity('ایلام', 33.64, 46.42),
  IranCity('شهرکرد', 32.33, 50.86),
  IranCity('سمنان', 35.58, 53.39),
  IranCity('یاسوج', 30.67, 51.59),
  IranCity('بجنورد', 37.47, 57.33),
  IranCity('شهریار', 35.66, 51.06),
  IranCity('ورامین', 35.32, 51.65),
  IranCity('کاشان', 33.98, 51.43),
  IranCity('نجف‌آباد', 32.63, 51.37),
  IranCity('آبادان', 30.34, 48.30),
  IranCity('دزفول', 32.38, 48.40),
  IranCity('بابل', 36.54, 52.68),
  IranCity('آمل', 36.47, 52.35),
  IranCity('نوشهر', 36.65, 51.50),
  IranCity('رامسر', 36.90, 50.66),
  IranCity('لاهیجان', 37.21, 50.00),
  IranCity('بندر انزلی', 37.47, 49.46),
  IranCity('نیشابور', 36.21, 58.80),
  IranCity('سبزوار', 36.21, 57.68),
  IranCity('شاهرود', 36.42, 54.98),
  IranCity('مراغه', 37.39, 46.24),
  IranCity('خوی', 38.55, 44.95),
  IranCity('ملایر', 34.30, 48.82),
  IranCity('بروجرد', 33.90, 48.75),
  IranCity('جیرفت', 28.68, 57.74),
  IranCity('بم', 29.11, 58.36),
  IranCity('زابل', 31.03, 61.49),
  IranCity('چابهار', 25.29, 60.64),
  IranCity('کیش', 26.53, 53.98),
  IranCity('قشم', 26.95, 56.27),
];

class ZoneResult {
  final double zone;

  /// میانگین سردترین دمای سال (سانتی‌گراد)، بعد از اصلاح با ایستگاه هواشناسی
  final double avgMinC;

  /// سردترین دمای کل دوره (داده‌ی خام ERA5)
  final double recordMinC;
  final int years;

  /// میانگین کمینه‌ی روزانه‌ی ژانویه در داده‌ی خام؛ برای اصلاح خطای ERA5 با ایستگاه
  final double janMeanMinC;

  /// ایستگاهی که اصلاح با آن انجام شد، و اندازه‌ی اصلاح (درجه)
  final String? station;
  final double correctionC;
  const ZoneResult(this.zone, this.avgMinC, this.recordMinC, this.years,
      {this.janMeanMinC = 0, this.station, this.correctionC = 0});
}

/// ایستگاه هواشناسی با میانگین کمینه‌ی روزانه‌ی ژانویه (نرمال‌های سازمان هواشناسی، بیشترشان ۱۹۹۱–۲۰۲۰، از جدول‌های اقلیم ویکی‌پدیا)
class WeatherStation {
  final String name;
  final double lat, lon, janMinC;
  const WeatherStation(this.name, this.lat, this.lon, this.janMinC);
}

/// ERA5 شب‌های صاف زمستان در دشت‌های خشک ایران را چند درجه سردتر از ایستگاه نشان می‌دهد؛
/// اختلاف میانگین کمینه‌ی ژانویه‌ی نزدیک‌ترین ایستگاه با ERA5 به عدد اضافه می‌شود.
const weatherStations = [
  WeatherStation('تهران', 35.69, 51.31, 1.3),
  WeatherStation('کرج', 35.84, 50.94, -2.5),
  WeatherStation('ورامین', 35.32, 51.65, 1.0),
  WeatherStation('مشهد', 36.30, 59.61, -1.8),
  WeatherStation('تبریز', 38.08, 46.29, -5.7),
  WeatherStation('ارومیه', 37.55, 45.08, -6.4),
  WeatherStation('رشت', 37.28, 49.58, 3.8),
  WeatherStation('کرمانشاه', 34.31, 47.07, -2.9),
  WeatherStation('شهرکرد', 32.33, 50.86, -9.4),
  WeatherStation('نجف‌آباد', 32.63, 51.37, -5.5),
  WeatherStation('یزد', 31.90, 54.37, 1.3),
  WeatherStation('کرمان', 30.28, 57.08, -2.6),
  WeatherStation('زاهدان', 29.50, 60.86, 0.8),
  WeatherStation('اهواز', 31.32, 48.67, 8.0),
  WeatherStation('چابهار', 25.29, 60.64, 16.6),
];

double distanceKm(double la1, double lo1, double la2, double lo2) {
  const r = 6371.0;
  final dLa = (la2 - la1) * math.pi / 180, dLo = (lo2 - lo1) * math.pi / 180;
  final a = math.pow(math.sin(dLa / 2), 2) +
      math.cos(la1 * math.pi / 180) * math.cos(la2 * math.pi / 180) * math.pow(math.sin(dLo / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

WeatherStation nearestStation(double lat, double lon) => weatherStations
    .reduce((a, b) => distanceKm(lat, lon, a.lat, a.lon) <= distanceKm(lat, lon, b.lat, b.lon) ? a : b);

/// زون از داده‌ی روزانه‌ی بازتحلیل اقلیمی ERA5 (کوپرنیکوس) از طریق Open-Meteo، دوره‌ی ۱۹۹۱ تا ۲۰۲۰
/// (همان دوره‌ی نقشه‌ی ۲۰۲۳ وزارت کشاورزی آمریکا)، اصلاح‌شده با نزدیک‌ترین ایستگاه هواشناسی.
class ZoneService {
  static const source = 'داده‌ی روزانه‌ی ERA5 کوپرنیکوس (Open-Meteo) در سال‌های ۱۹۹۱ تا ۲۰۲۰، اصلاح‌شده با نرمال ایستگاه‌های سازمان هواشناسی';

  static Future<ZoneResult> _raw(double lat, double lon) async {
    final uri = Uri.https('archive-api.open-meteo.com', '/v1/archive', {
      'latitude': lat.toStringAsFixed(3),
      'longitude': lon.toStringAsFixed(3),
      'start_date': '1990-07-01',
      'end_date': '2020-06-30',
      'daily': 'temperature_2m_min',
      'timezone': 'Asia/Tehran',
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 40));
    if (res.statusCode != 200) throw ZoneError('سرور داده‌ی اقلیمی جواب نداد (${res.statusCode})');
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final d = j['daily'] as Map<String, dynamic>;
    return fromDaily((d['time'] as List).cast<String>(), d['temperature_2m_min'] as List);
  }

  static Future<ZoneResult> compute(double lat, double lon) async {
    final city = await _raw(lat, lon);
    final st = nearestStation(lat, lon);
    final atStation = distanceKm(lat, lon, st.lat, st.lon) < 15 ? city : await _raw(st.lat, st.lon);
    return corrected(city, st, atStation.janMeanMinC);
  }

  static ZoneResult corrected(ZoneResult city, WeatherStation st, double era5JanAtStation) {
    final delta = (st.janMinC - era5JanAtStation).clamp(-3.0, 8.0).toDouble();
    final avg = city.avgMinC + delta;
    return ZoneResult(Zones.fromMinC(avg), avg, city.recordMinC, city.years,
        janMeanMinC: city.janMeanMinC, station: st.name, correctionC: delta);
  }

  /// کمینه‌ی هر «سال زمستانی» (تیر تا خرداد) و میانگینشان. سال‌هایی که بیش از ۱۰٪ داده کم دارند حساب نمی‌شوند.
  static ZoneResult fromDaily(List<String> times, List mins) {
    final byYear = <int, double>{};
    final count = <int, int>{};
    var janSum = 0.0;
    var janN = 0;
    for (var i = 0; i < times.length; i++) {
      final v = mins[i];
      if (v == null) continue;
      final y = int.parse(times[i].substring(0, 4));
      final m = int.parse(times[i].substring(5, 7));
      final season = m >= 7 ? y : y - 1;
      final t = (v as num).toDouble();
      byYear[season] = math.min(byYear[season] ?? t, t);
      count[season] = (count[season] ?? 0) + 1;
      if (m == 1) {
        janSum += t;
        janN++;
      }
    }
    final good = [for (final e in byYear.entries) if ((count[e.key] ?? 0) >= 329) e.value];
    if (good.length < 10) throw ZoneError('داده‌ی کافی برای این نقطه نبود');
    final avg = good.reduce((a, b) => a + b) / good.length;
    return ZoneResult(Zones.fromMinC(avg), avg, good.reduce(math.min), good.length, janMeanMinC: janN == 0 ? 0 : janSum / janN);
  }
}

class ZoneError implements Exception {
  final String message;
  ZoneError(this.message);
  @override
  String toString() => message;
}
