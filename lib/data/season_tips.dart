import 'db.dart';
import 'plant.dart';
import 'watering.dart';

/// نکته‌ی فصلی. فقط وقتی نشان داده می‌شود که به گیاه‌های خود کاربر ربط داشته باشد.
/// متن‌ها خلاصه‌ی بازنویسی‌شده‌ی منبع‌اند، نه ترجمه‌ی کلمه‌به‌کلمه.
class SeasonTip {
  final String id, badge, title, summary, body;
  final List<String> steps;
  final List<PlantSource> sources;

  /// این نکته الان فصلش است؟
  final bool Function(int month) inSeason;

  /// این گیاه مشمول نکته است؟ (null یعنی نکته‌ی عمومی، برای همه)
  final bool Function(Plant p)? applies;

  const SeasonTip({
    required this.id,
    required this.badge,
    required this.title,
    required this.summary,
    required this.body,
    required this.steps,
    required this.sources,
    required this.inSeason,
    this.applies,
  });

  /// کلید «انجامش دادم» برای همین فصلِ همین سال (فصل بعد دوباره نشان داده می‌شود)
  String doneKey(DateTime now) {
    // زمستان آبان تا بهمن دو سال میلادی را می‌گیرد؛ ژانویه و فوریه مال زمستانِ سال قبل‌اند
    final y = now.month <= 2 ? now.year - 1 : now.year;
    return '${id}_$y';
  }
}

const _rhs = PlantSource('RHS – How to grow houseplants', 'https://www.rhs.org.uk/plants/types/houseplants/growing-guide');
const _umd = PlantSource('University of Maryland Extension – Excess light on indoor plants',
    'https://extension.umd.edu/resource/excess-light-indoor-plants');
const _csu1 = PlantSource('Colorado State University – Whitish crust on potting mixes',
    'https://planttalk.colostate.edu/topics/houseplants/1338-whitish-crust-potting-mixes/');
const _csu2 = PlantSource('Colorado State University – Leaching salts from potting mixes',
    'https://planttalk.colostate.edu/topics/houseplants/1339-leaching-salts-potting-mixes/');

final seasonTips = <SeasonTip>[
  SeasonTip(
    id: 'winter_dry_air',
    badge: 'نکته‌ی فصل · زمستون',
    title: 'گرمایش خونه هوا رو خشک می‌کنه',
    summary: 'گلدونشون رو از کنار بخاری و شوفاژ دور کن.',
    body: 'گرمای بخاری و شوفاژ رطوبت هوا رو پایین میاره و خاک زودتر خشک می‌شه. گلدونی که نزدیکشون باشه، برگ‌هاش از لبه قهوه‌ای و خشک می‌شه.',
    steps: [
      'گلدون رو از کنار بخاری، شوفاژ و دریچه‌ی گرما دور کن.',
      'گیاه‌ها رو کنار هم بذار؛ با هم هوای اطرافشون رو مرطوب‌تر می‌کنن.',
      'گلدون رو روی یه زیرگلدونی بذار که توی یه سینی پر از سنگریزه‌ی خیس باشه؛ ته گلدون توی آب نره.',
    ],
    sources: [_rhs],
    inSeason: isWinterMonth,
    applies: (p) => p.humidity == 'HIGH',
  ),
  SeasonTip(
    id: 'summer_sun',
    badge: 'نکته‌ی فصل · تابستون',
    title: 'آفتاب تابستون پشت شیشه برگ رو می‌سوزونه',
    summary: 'گیاه‌هایی که آفتاب مستقیم نمی‌خوان رو کمی از پنجره‌ی آفتابی دور کن.',
    body: 'آفتاب تند تابستون حتی از پشت شیشه هم برگ گیاه‌های سایه‌دوست رو می‌سوزونه: لکه‌های رنگ‌پریده که بعد قهوه‌ای و شکننده می‌شن. اگه خاک هم خشک باشه، آسیب بیشتره.',
    steps: [
      'گیاه‌هایی که آفتاب مستقیم نمی‌خوان رو از جلوی پنجره‌ی آفتابی عقب‌تر بکش.',
      'اگه جای دیگه‌ای نداری، پرده‌ی نازک بکش.',
      'نذار خاکشون توی گرما خیلی خشک بشه.',
    ],
    sources: [_rhs, _umd],
    inSeason: (m) => m >= 6 && m <= 8,
    applies: (p) => p.directSun == 'NONE',
  ),
  SeasonTip(
    id: 'salt_crust',
    badge: 'نکته‌ی همیشگی',
    title: 'لایه‌ی سفید روی خاک؟',
    summary: 'نمکِ آب و کوده؛ با شستن خاک برطرف می‌شه.',
    body: 'لایه‌ی سفید یا زرد روی خاک یا لبه‌ی گلدون، نمکیه که از خاک گلدون، کود یا آب جمع می‌شه.',
    steps: [
      'لایه‌ی سفید و حدود یک و نیم تا دو و نیم سانت از خاک رویی رو بردار.',
      'گلدون رو بدون زیرگلدونی توی سینک بذار و چند بار تا لبه آب ولرم بریز تا از ته گلدون بیرون بیاد.',
      'مطمئن شو سوراخ‌های ته گلدون بسته نیستن.',
    ],
    sources: [_csu1, _csu2],
    inSeason: (_) => false, // خودش کارت نمی‌شود؛ فقط در فهرست نکته‌ها
  ),
];

/// نکته‌ی فعال برای صفحه‌ی امروز: اولین نکته‌ای که فصلش است، به گیاه‌های کاربر ربط دارد و «انجامش دادم» نخورده.
(SeasonTip, List<MyPlant>)? activeTip({
  required DateTime now,
  required List<MyPlant> mine,
  required Plant? Function(String id) species,
  required bool Function(String key) isDone,
}) {
  for (final t in seasonTips) {
    if (!t.inSeason(now.month) || isDone(t.doneKey(now))) continue;
    bool fits(MyPlant m) {
      if (t.applies == null) return true;
      final p = species(m.speciesId);
      return p != null && t.applies!(p);
    }

    final hit = mine.where(fits).toList();
    if (hit.isNotEmpty) return (t, hit);
  }
  return null;
}
