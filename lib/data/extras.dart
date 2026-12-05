import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../util/fa.dart';
import 'db.dart';
import 'plant.dart';
import 'watering.dart';

/*
 * داده‌ها و منطق امکان‌های فاز ۲ تا ۴ (بدون وابستگی به فلاتر تا تست‌پذیر باشد):
 *  - مشاور خرید و «تو خونه‌م زنده می‌مونه؟» (حکم نور از بازه‌ی لوکس هر گیاه)
 *  - دو هفته‌ی اول گیاه تازه‌خرید
 *  - حالت سفر
 *  - قلمه
 *  - «چشه؟» با متن آزاد (فقط انتخاب از بین مشکل‌های داخل اپ)
 */

// ───────────── حکم نور ─────────────

enum LightVerdict { no, hard, good, tooBright }

/// حکم نور یک جا برای یک گیاه:
/// زیر حداقل «اینجا نه»، بین حداقل و بازه‌ی مناسب «سخت»، داخل بازه «مناسب»،
/// بالای بازه برای گیاهی که آفتاب مستقیم نمی‌خواد «نور زیاد» (و برای بقیه مناسب).
LightVerdict lightVerdict(Plant p, double lux) {
  if (lux < p.luxMin) return LightVerdict.no;
  if (lux < p.luxTargetMin) return LightVerdict.hard;
  if (lux <= p.luxTargetMax) return LightVerdict.good;
  return p.directSun == 'NONE' ? LightVerdict.tooBright : LightVerdict.good;
}

String verdictFa(LightVerdict v) => switch (v) {
      LightVerdict.no => 'اینجا نه',
      LightVerdict.hard => 'سخت',
      LightVerdict.good => 'مناسب',
      LightVerdict.tooBright => 'نور زیاد',
    };

/// جایی که نورش معلوم است: یا سنجیده شده، یا تخمین کاربر («نزدیک پنجره» و…)
class Place {
  final String name;
  final double lux;
  final bool estimated;
  final int? measuredAt;
  const Place(this.name, this.lux, {this.estimated = false, this.measuredAt});
}

/// تخمین بدون سنجش؛ همان سه دسته‌ی نورسنج (کم‌نور ۵۰۰–۲٬۵۰۰، متوسط ۲٬۵۰۰–۱۰٬۰۰۰، پرنور ۱۰٬۰۰۰–۲۰٬۰۰۰)
/// و برای هر دسته میانه‌ی هندسی بازه.
const estimatePlaces = [
  Place('دور از پنجره', 1100, estimated: true),
  Place('نزدیک پنجره', 5000, estimated: true),
  Place('پشت پنجره‌ی آفتابی', 14000, estimated: true),
];

/// آخرین نور سنجیده‌ی هر اتاق، از گیاه‌های من
List<Place> measuredPlaces(List<MyPlant> mine) {
  final best = <String, MyPlant>{};
  for (final m in mine) {
    if (m.lastLux == null) continue;
    final b = best[m.room];
    if (b == null || (m.lastLuxAt ?? 0) > (b.lastLuxAt ?? 0)) best[m.room] = m;
  }
  return [for (final m in best.values) Place(m.room, m.lastLux!, estimated: m.lastLuxEstimated, measuredAt: m.lastLuxAt)];
}

// ───────────── مشاور خرید ─────────────

enum Purpose { home, gift, office, sunny }

class AdvisorInput {
  final Purpose purpose;
  final Place place;
  final bool pets;
  final bool weekly; // فقط هفته‌ای یه بار سر می‌زنم
  const AdvisorInput({required this.purpose, required this.place, required this.pets, required this.weekly});
}

class Suggestion {
  final Plant plant;
  final double score;
  final LightVerdict light;
  final List<String> reasons;
  final String? caveat;
  const Suggestion(this.plant, this.score, this.light, this.reasons, this.caveat);
}

int seasonDays(Plant p, {int? month}) => isWinterMonth(month ?? DateTime.now().month) ? p.waterDaysWinter : p.waterDaysSummer;

/// ترتیب نتیجه: اول تناسب نور، بعد فاصله‌ی آبیاری، بعد هشدار رطوبت.
/// گیاه با سمیت نامشخص برای کسی که حیوان دارد پیشنهاد نمی‌شود. هدیه همیشه بی‌خطر برای حیوان.
List<Suggestion> advise(List<Plant> all, AdvisorInput q, {int? month, bool relaxed = false}) {
  final safeOnly = q.pets || q.purpose == Purpose.gift;
  final out = <Suggestion>[];
  for (final p in all) {
    if (safeOnly && p.petToxicity != 'NON_TOXIC') continue;
    final v = lightVerdict(p, q.place.lux);
    if (v == LightVerdict.no || v == LightVerdict.tooBright) continue;
    if (v == LightVerdict.hard && !relaxed) continue;
    final days = seasonDays(p, month: month);
    if (days <= 0) continue;
    var s = v == LightVerdict.good ? 10.0 : 4.0;
    final reasons = <String>[
      v == LightVerdict.good ? 'نور ${q.place.name} براش مناسبه' : 'نور ${q.place.name} براش کمه، ولی دووم میاره',
    ];
    if (q.pets || q.purpose == Purpose.gift) reasons.add('برای سگ و گربه بی‌خطر (ASPCA)');
    final needEarly = q.weekly || q.purpose == Purpose.office;
    if (needEarly) {
      if (days >= 7) {
        s += 4;
        reasons.add('هر ${fa(days)} روز آب؛ با هفته‌ای یه بار جوره');
      } else if (!relaxed) {
        continue;
      } else {
        s -= 3;
      }
    } else {
      s += math.min(days, 14) / 7; // کم‌آب‌خواه‌تر کمی بالاتر
      reasons.add('${isWinterMonth(month ?? DateTime.now().month) ? 'زمستون' : 'تابستون'} هر ${fa(days)} روز آب');
    }
    if (q.purpose == Purpose.sunny && p.directSun != 'NONE') s += 3;
    String? caveat;
    if (p.humidity == 'HIGH') {
      s -= 2;
      caveat = 'رطوبت زیاد می‌خواد؛ زمستون از بخاری دورش کن';
    }
    if (p.waterClass == 'CUSTOM') caveat ??= 'آبیاری‌ش روش خودش رو داره؛ راهنما رو بخون';
    out.add(Suggestion(p, s, v, reasons, caveat));
  }
  out.sort((a, b) => b.score.compareTo(a.score));
  return out;
}

// ───────────── دو هفته‌ی اول ─────────────

class NewPlantTask {
  final String title, when;
  const NewPlantTask(this.title, this.when);
}

/// کارهای دو هفته‌ی اول (منبع: دانشگاه ایالتی واشنگتن و RHS). عدد قرنطینه را اختراع نمی‌کنیم: «چند هفته».
const newPlantTasks = [
  NewPlantTask('زیر برگ‌ها رو برای آفت چک کن', 'روز ۱ · زیر برگ و جای اتصال برگ به ساقه'),
  NewPlantTask('یه آب کامل توی سینک بده', 'روز ۱ · نمک کود اضافه شسته می‌شه'),
  NewPlantTask('چند روز دور از آفتاب تند', 'روز ۱ تا ۳ · تا به جای تازه عادت کنه'),
  NewPlantTask('جدا از بقیه‌ی گیاه‌ها', 'چند هفته · اگه آفتی جا مونده باشه، پخش نمی‌شه'),
  NewPlantTask('فعلاً گلدونش رو عوض نکن', 'تا جا بیفته · بهترین وقت تعویض: بهار'),
];
const newPlantDays = 14;

// ───────────── سفر ─────────────

enum TripAction { fine, waterBefore, midTrip }

class TripItem {
  final MyPlant plant;
  final TripAction action;
  final int? waterOn; // روز آب وسط سفر
  const TripItem(this.plant, this.action, this.waterOn);
}

/// برای هر گیاه با فاصله‌ی یادگرفته و آخرین آب: وسط سفر آب لازم دارد یا نه.
/// سفر بالای ۳۰ روز ← برای همه همسایه.
List<TripItem> tripPlan(List<MyPlant> mine, {required int leaveAt, required int days}) {
  final back = leaveAt + days * dayMs;
  return [
    for (final m in mine)
      if (days > 30)
        TripItem(m, TripAction.midTrip, m.nextWaterAt < leaveAt ? leaveAt + m.interval * dayMs : m.nextWaterAt)
      else if (m.nextWaterAt <= leaveAt + dayMs)
        // نوبتش همین حالاست: قبل رفتن آب بده؛ اگه فاصله‌اش از سفر کوتاه‌تره، وسط سفر هم لازم داره
        (needsWaterDuringTrip(nextWaterAfterLeavingDays: m.interval, tripDays: days)
            ? TripItem(m, TripAction.midTrip, leaveAt + m.interval * dayMs)
            : TripItem(m, TripAction.waterBefore, null))
      else if (m.nextWaterAt < back)
        TripItem(m, TripAction.midTrip, m.nextWaterAt)
      else
        TripItem(m, TripAction.fine, null),
  ];
}

String neighborMessage({required int leaveAt, required int days, required List<TripItem> items}) {
  final mid = items.where((t) => t.action == TripAction.midTrip).toList();
  if (mid.isEmpty) return '';
  final b = StringBuffer('سلام! ${shortDateFa(leaveAt)} تا ${shortDateFa(leaveAt + days * dayMs)} نیستم. لطفاً');
  for (final t in mid) {
    b.write(' ${shortDateFa(t.waterOn ?? leaveAt)} به گلدون ${t.plant.nickname}${t.plant.room.isEmpty ? '' : ' توی ${t.plant.room}'}');
    b.write(t == mid.last ? ' یه لیوان آب بده.' : '،');
  }
  if (mid.length < items.length) b.write(' بقیه آب نمی‌خوان.');
  b.write(' ممنونم!');
  return b.toString();
}

// ───────────── قلمه ─────────────

class Cutting {
  final String id, speciesId, parentName;
  final int startedAt, lastAnswerAt;
  const Cutting(this.id, this.speciesId, this.parentName, this.startedAt, this.lastAnswerAt);

  Map<String, Object> toJson() => {'id': id, 's': speciesId, 'p': parentName, 'at': startedAt, 'ask': lastAnswerAt};
  static Cutting fromJson(Map<String, dynamic> j) =>
      Cutting(j['id'] as String, j['s'] as String, j['p'] as String, (j['at'] as num).toInt(), (j['ask'] as num).toInt());

  int get days => ((nowMs() - startedAt) / dayMs).floor();
  bool get askDue => nowMs() - lastAnswerAt >= 7 * dayMs;
}

/// روش تکثیر از داده؛ فقط قلمه‌ی ساقه راهنمای قدم‌به‌قدم دارد.
bool isStemCutting(Plant p) => (p.propagationFa ?? '').contains('قلمه‌ی ساقه') || (p.propagationFa ?? '').contains('قلمه‌ی نرم');
bool summerOnly(Plant p) => (p.propagationFa ?? '').contains('تابستان');
bool isSummerMonth(int m) => m >= 6 && m <= 9;

/// قدم‌های قلمه‌ی ساقه (منبع: دانشگاه ایالتی آیووا)
const stemCuttingSteps = [
  ('یه ساقه‌ی ۸ تا ۱۵ سانتی ببر', 'حداقل دو گره داشته باشه (جایی که برگ از ساقه درمیاد).'),
  ('برگ‌های پایینی رو بکن', 'حداقل یه گره بی‌برگ بمونه که بره زیر خاک. گل‌ها رو هم بچین.'),
  ('توی پرلیت یا خاک نم بکار', 'یه گره زیر خاک، هیچ برگی زیر خاک نره.'),
  ('۳ تا ۶ هفته صبر کن', 'ریشه که حدود ۲ سانت شد، ببرش توی گلدون با خاک معمولی.'),
];

// ───────────── «چشه؟» با متن آزاد ─────────────

String normalizeFa(String s) => s
    .replaceAll('ي', 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll('‌', '')
    .replaceAll('ـ', '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .toLowerCase();

/// هر قاعده: همه‌ی گروه‌ها باید جور باشند؛ در هر گروه یکی از کلمه‌ها کافی است.
const _rules = <(String, List<List<String>>)>[
  ('L_yellow_veins', [['زرد'], ['رگ']]),
  ('L_yellow_all', [['زرد'], ['همه', 'کل برگ', 'تمام']]),
  ('L_yellow_new', [['زرد'], ['جوان', 'بالایی', 'تازه', 'نو']]),
  ('L_yellow_old', [['زرد'], ['پایین', 'قدیمی', 'زیری']]),
  ('L_brown_tips', [['نوک', 'لبه', 'سر برگ', 'کناره'], ['قهوه', 'خشک', 'سوخت', 'سیاه']]),
  ('L_spots_dark', [['لکه', 'خال'], ['قهوه', 'سیاه', 'تیره']]),
  ('L_spots_water', [['لکه'], ['آب', 'روغن', 'هاله']]),
  ('L_bleached', [['سوخت', 'رنگ پریده', 'رنگپریده', 'سفید شده', 'بی رنگ'], ['آفتاب', 'نور', 'پنجره', 'برگ']]),
  ('L_white_powder', [['پودر', 'سفیدک', 'گرد سفید', 'آرد']]),
  ('L_gray_fuzz', [['کپک', 'کرک']]),
  ('L_sticky', [['چسب', 'دوده', 'شیره']]),
  ('L_stipple', [['نقطه', 'خالخال', 'ریز ریز'], ['برگ']]),
  ('L_silver', [['نقره']]),
  ('L_curl_new', [['پیچ', 'بدشکل', 'جمع شده', 'لوله', 'چروک', 'مچاله']]),
  ('L_drop', [['برگ'], ['ریخت', 'میریزه', 'میریزن', 'ریزش', 'افتاد']]),
  ('B_cotton', [['پنبه', 'آردی', 'سفید کرکی']]),
  ('B_bumps', [['برجستگی', 'سپر', 'دونه های قهوه', 'دانه های قهوه']]),
  ('B_web', [['تار']]),
  ('B_whitefly', [['سفید'], ['پرواز', 'میپرن', 'پرید', 'پشه']]),
  ('B_clusters', [['شته', 'حشره'], ['سبز', 'سیاه', 'جوانه', 'ریز']]),
  ('B_slender', [['باریک'], ['حشره', 'میدون', 'سریع']]),
  ('B_gnats', [['مگس', 'پشه'], ['خاک', 'گلدون', 'گلدان', 'ریز']]),
  ('B_jumpers', [['میپرن', 'جهش', 'میجهن'], ['خاک']]),
  ('S_soft_base', [['ساقه', 'تنه', 'پایه'], ['نرم', 'سیاه', 'آبکی', 'له', 'پوسید']]),
  ('S_smell', [['بو']]),
  ('S_leggy', [['دراز', 'کشیده', 'قد کشیده', 'بلند شده'], ['ساقه', 'شاخه', 'فاصله']]),
  ('R_wet_long', [['خیس', 'نم'], ['مونده', 'هنوز', 'چند روز', 'خشک نمیشه']]),
  ('R_dry_hard', [['خاک'], ['سفت', 'جدا شده', 'ترک', 'خیلی خشک']]),
  ('R_crust', [['نمک', 'لایه سفید', 'سفیدی روی خاک', 'رسوب']]),
  ('R_roots_brown', [['ریشه'], ['قهوه', 'له', 'نرم', 'پوسید', 'سیاه']]),
  ('R_roots_circling', [['ریشه'], ['بیرون', 'پیچید', 'سوراخ']]),
  ('W_wet', [['پژمرد', 'افتاده', 'بیحال', 'آویزون', 'خم شده'], ['خیس', 'نم داره']]),
  ('W_dry', [['پژمرد', 'افتاده', 'بیحال', 'آویزون', 'خم شده'], ['خشک']]),
  ('W_sudden', [['جابجا', 'جابه جا', 'جای جدید', 'آوردمش', 'خریدم']]),
  ('W_stunted', [['رشد نمی', 'رشد نکرده', 'برگ جدید نمی', 'برگ نمیده', 'رشدش']]),
  ('C_overwater', [['زیاد آب', 'هر روز آب', 'آب زیاد', 'زیرگلدونی']]),
  ('C_underwater', [['یادم رفت', 'آب ندادم', 'کم آب', 'دیر آب']]),
  ('C_lowlight', [['تاریک', 'کم نور', 'کمنور', 'دور از پنجره', 'نور نداره']]),
  ('C_sun_new', [['آفتاب'], ['تازه', 'گذاشتم', 'بردم']]),
  ('C_cold', [['سرما', 'سرد', 'کولر', 'باد', 'یخ']]),
  ('C_dry_air', [['بخاری', 'شوفاژ', 'هوای خشک', 'هوا خشک']]),
  ('C_humid', [['مرطوب', 'رطوبت زیاد', 'حموم', 'حمام']]),
  ('C_fert_much', [['کود'], ['زیاد', 'غلیظ', 'زیادی']]),
  ('C_fert_none', [['کود'], ['ندادم', 'نداده', 'هیچوقت']]),
  ('C_old_pot', [['گلدون', 'گلدان', 'خاک'], ['عوض نکرد', 'چند ساله', 'سال']]),
  ('C_new_plant', [['تازه خرید', 'تازه آوردم', 'تازه گرفتم']]),
];

/// نشانه‌هایی که از متن کاربر فهمیده می‌شود (شناسه‌های داده‌ی diseases.json)
Set<String> signsFromText(String text) {
  final t = normalizeFa(text);
  final out = <String>{};
  for (final (id, groups) in _rules) {
    if (groups.every((g) => g.any((w) => t.contains(normalizeFa(w))))) out.add(id);
  }
  // زرد ساده بدون جزئیات: برگ‌های پایینی (رایج‌ترین)
  if (t.contains('زرد') && !out.any((s) => s.startsWith('L_yellow'))) out.add('L_yellow_old');
  // «خاک خشک» با پژمردگی همان W_dry است؛ R_dry_hard فقط با سفت/جدا
  return out;
}

/// کسی نوشته حیوان یا بچه گیاه را خورده؟ اول هشدار سمیت.
bool mentionsEating(String text) {
  final t = normalizeFa(text);
  final ate = ['خورد', 'جوید', 'گاز زد', 'لیس', 'دهن'].any(t.contains);
  final who = ['گربه', 'سگ', 'بچه', 'حیوون', 'حیوان', 'پیشی', 'کودک'].any(t.contains);
  return ate && who;
}

// ───────────── ذخیره‌ها ─────────────

/// داده‌های کوچک این امکان‌ها در SharedPreferences (با پشتیبان‌گیری کاری ندارند)
class Extras {
  final SharedPreferences sp;
  Extras(this.sp);

  List<String> get wishlist => sp.getStringList('wishlist') ?? const [];
  set wishlist(List<String> v) => sp.setStringList('wishlist', v);
  void toggleWish(String id) {
    final l = [...wishlist];
    l.contains(id) ? l.remove(id) : l.add(id);
    wishlist = l;
  }

  // دو هفته‌ی اول: شناسه‌ی گیاه ← {شروع، کارهای انجام‌شده}
  Map<String, dynamic> _map(String k) {
    try {
      return Map<String, dynamic>.from(jsonDecode(sp.getString(k) ?? '{}') as Map);
    } catch (_) {
      return {};
    }
  }

  void startNewPlant(int plantId) {
    final m = _map('new_plants');
    m['$plantId'] = {'at': nowMs(), 'done': <int>[]};
    sp.setString('new_plants', jsonEncode(m));
  }

  /// (روز چندم، کارهای انجام‌شده) یا null اگر دو هفته تمام شده/نیست
  (int, Set<int>)? newPlant(int plantId) {
    final e = _map('new_plants')['$plantId'];
    if (e is! Map) return null;
    final day = ((startOfDay(nowMs()) - startOfDay((e['at'] as num).toInt())) / dayMs).floor() + 1;
    if (day > newPlantDays) return null;
    return (day, {for (final d in (e['done'] as List? ?? const [])) (d as num).toInt()});
  }

  void toggleNewTask(int plantId, int i) {
    final m = _map('new_plants');
    final e = m['$plantId'];
    if (e is! Map) return;
    final done = {for (final d in (e['done'] as List? ?? const [])) (d as num).toInt()};
    done.contains(i) ? done.remove(i) : done.add(i);
    m['$plantId'] = {'at': e['at'], 'done': done.toList()};
    sp.setString('new_plants', jsonEncode(m));
  }

  void endNewPlant(int plantId) {
    final m = _map('new_plants')..remove('$plantId');
    sp.setString('new_plants', jsonEncode(m));
  }

  // سفر
  int get tripFrom => sp.getInt('trip_from') ?? 0;
  int get tripDays => sp.getInt('trip_days') ?? 0;
  int get tripBack => tripFrom + tripDays * dayMs;
  bool get onTrip => tripDays > 0 && nowMs() < tripBack + dayMs;
  void setTrip(int from, int days) {
    sp.setInt('trip_from', from);
    sp.setInt('trip_days', days);
  }

  void clearTrip() {
    sp.remove('trip_from');
    sp.remove('trip_days');
  }

  // قلمه‌ها
  List<Cutting> get cuttings {
    try {
      return [for (final j in jsonDecode(sp.getString('cuttings') ?? '[]') as List) Cutting.fromJson(Map<String, dynamic>.from(j as Map))];
    } catch (_) {
      return const [];
    }
  }

  set cuttings(List<Cutting> v) => sp.setString('cuttings', jsonEncode([for (final c in v) c.toJson()]));

  void addCutting(String speciesId, String parentName) {
    final now = nowMs();
    cuttings = [...cuttings, Cutting('$now', speciesId, parentName, now, now)];
  }

  void answeredCutting(String id) =>
      cuttings = [for (final c in cuttings) c.id == id ? Cutting(c.id, c.speciesId, c.parentName, c.startedAt, nowMs()) : c];
  void removeCutting(String id) => cuttings = [for (final c in cuttings) if (c.id != id) c];

  // یادم بنداز (قلمه در فصلش)
  List<String> get propReminders => sp.getStringList('prop_remind') ?? const [];
  set propReminders(List<String> v) => sp.setStringList('prop_remind', v);
}
