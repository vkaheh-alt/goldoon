import 'diseases.dart';
import 'extras.dart';

/// پرسش‌های پرتکرار باغچه‌دارها. جوابِ هر سؤال از همان راهنمای منبع‌دارِ بیماری‌ها و مشکلات
/// (assets/diseases.json، با منابع ترویجی دانشگاه‌ها) ساخته می‌شود؛ متن جواب اینجا نوشته نمی‌شود.
class Faq {
  final String id, q;
  /// شناسه‌ی مشکل‌های مرتبط در diseases.json، به ترتیب رایج‌تر
  final List<String> problems;
  /// کلمه‌هایی که در متن سؤال کاربر یعنی همین پرسش
  final List<String> words;
  const Faq(this.id, this.q, this.problems, this.words);
}

const faqs = [
  Faq('yellow', 'چرا برگ‌های گیاهم زرد می‌شه؟', ['overwatering', 'nitrogen_def', 'low_light', 'underwatering'], ['زرد']),
  Faq('brown_tips', 'چرا نوک و لبه‌ی برگ‌ها قهوه‌ای و خشک شده؟', ['low_humidity', 'salt_buildup', 'underwatering'], ['نوک', 'لبه', 'قهوه']),
  Faq('gnats', 'پشه‌های ریز دور خاک گلدون از کجا اومدن؟', ['fungus_gnats', 'springtails'], ['پشه', 'مگس']),
  Faq('wilt_wet', 'گیاهم پژمرده‌ست ولی خاکش خیسه؛ چرا؟', ['root_rot', 'overwatering'], ['پژمرد', 'خیس']),
  Faq('wilt_dry', 'برگ‌ها آویزون شدن و خاک خشکه؛ چی‌کار کنم؟', ['underwatering'], ['آویز', 'خشک']),
  Faq('leggy', 'چرا ساقه‌ها دراز و کم‌برگ شدن و به سمت پنجره خم شدن؟', ['low_light'], ['دراز', 'کشیده', 'خم']),
  Faq('cotton', 'این توده‌های سفید پنبه‌ای روی ساقه چیه؟', ['mealybug'], ['پنبه', 'سفید']),
  Faq('webs', 'روی برگ‌ها تار ریز و نقطه‌های کم‌رنگ افتاده؛ چیه؟', ['spider_mites'], ['تار', 'نقطه']),
  Faq('powder', 'یه لایه‌ی سفید پودری روی برگ‌ها نشسته؛ چیه؟', ['powdery_mildew'], ['پودر', 'سفیدک']),
  Faq('sticky', 'چرا برگ‌ها چسبناک شدن؟', ['scale', 'aphids', 'mealybug', 'whiteflies', 'sooty_mold'], ['چسب']),
  Faq('green_bugs', 'حشره‌های ریز سبز یا سیاه روی جوونه‌ها جمع شدن؛ چی‌کار کنم؟', ['aphids'], ['شته', 'جوونه', 'جوانه']),
  Faq('white_fly', 'با تکون دادن برگ، پشه‌های ریز سفید پرواز می‌کنن؛ چیه؟', ['whiteflies'], ['سفیدبالک', 'پرواز']),
  Faq('spots', 'لکه‌های قهوه‌ای یا سوخته روی برگ افتاده؛ چرا؟', ['sunburn', 'fungal_leaf_spot', 'bacterial_leaf_spot'], ['لکه', 'سوخت']),
  Faq('repot_drop', 'بعد از عوض کردن گلدون برگ‌ها ریختن؛ طبیعیه؟', ['transplant_shock'], ['گلدون', 'گلدان', 'ریخت']),
  Faq('roots_out', 'ریشه‌ها از ته گلدون بیرون زدن؛ باید گلدون رو عوض کنم؟', ['pot_bound'], ['ریشه']),
  Faq('white_crust', 'یه لایه‌ی سفید روی خاک و لبه‌ی گلدون نشسته؛ چیه؟', ['salt_buildup'], ['لایه', 'نمک']),
  Faq('young_yellow', 'برگ‌های تازه زرد شدن ولی رگبرگ‌ها سبز موندن؛ چرا؟', ['iron_def'], ['رگبرگ']),
  Faq('cold', 'بعد از باز کردن پنجره برگ‌ها سیاه یا شفاف شدن؛ چی شده؟', ['cold_injury'], ['سرما', 'سیاه', 'شفاف']),
  Faq('mushy', 'ساقه نرم و بدبو شده؛ هنوز نجات پیدا می‌کنه؟', ['bacterial_rot', 'root_rot'], ['نرم', 'بو', 'پوسید']),
];

/// پرسش‌های پرتکرار مرتبط با متن کاربر: اول از روی نشانه‌هایی که در متن پیدا می‌شود، بعد کلمه‌ها
List<Faq> faqsFor(String text, DiseaseRepository repo, {int max = 3}) {
  if (text.trim().isEmpty) return const [];
  final t = normalizeFa(text);
  final top = repo.diagnose(signsFromText(text)).take(3).map((m) => m.problem.id).toSet();
  final scored = <(Faq, int)>[];
  for (final f in faqs) {
    var s = 0;
    for (final p in f.problems) {
      if (top.contains(p)) s += 3;
    }
    for (final w in f.words) {
      if (t.contains(normalizeFa(w))) s += 1;
    }
    if (s > 0) scored.add((f, s));
  }
  scored.sort((a, b) => b.$2.compareTo(a.$2));
  return [for (final x in scored.take(max)) x.$1];
}
