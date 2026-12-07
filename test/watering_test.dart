import 'package:flutter_test/flutter_test.dart';
import 'package:goldoon/data/app.dart';
import 'package:goldoon/data/db.dart';
import 'package:goldoon/data/watering.dart';

void main() {
  group('فاصله‌ی شخصی', () {
    test('ضریب ۱ همان راهنماست', () {
      expect(personalDays(14, 28, 1.0), (14, 28));
    });
    test('ضریب بین نصف و دو برابر می‌ماند', () {
      expect(personalDays(14, 28, 5.0), (28, 56));
      expect(personalDays(14, 28, 0.1), (7, 14));
    });
    test('گیاه قدیمی: فاصله‌ی فعلی حفظ می‌شود', () {
      final f = factorFromInterval(10, 14);
      expect(personalDays(7, 14, f).$2, 10);
    });
    test('زمستان آبان تا بهمن', () {
      expect([for (var m = 1; m <= 12; m++) isWinterMonth(m)],
          [true, true, false, false, false, false, false, false, false, false, true, true]);
    });
  });

  group('یادگیری از خاک', () {
    SoilResult run(Soil s, {double since = 28, int current = 28, int guide = 28, String wc = 'MOSTLY_DRY', bool learning = true}) =>
        learnFromSoil(
          soil: s,
          factor: current / guide,
          guideNow: guide,
          currentInterval: current,
          daysSinceWater: since,
          waterClass: wc,
          learning: learning,
        );

    test('خشک سر موعد: فاصله عوض نمی‌شود', () {
      final r = run(Soil.dry);
      expect(r.watered, isTrue);
      expect(r.after, 28);
    });
    test('خشک خیلی دیرتر از موعد هم فاصله را بلند نمی‌کند', () {
      expect(run(Soil.dry, since: 60).after, 28);
    });
    test('خشک زودتر از موعد: حداکثر ۲ روز کوتاه‌تر', () {
      expect(run(Soil.dry, since: 27).after, 27);
      expect(run(Soil.dry, since: 20).after, 26);
    });
    test('کمی نم: ۱ روز بلندتر و ۲ روز بعد دوباره', () {
      final r = run(Soil.damp);
      expect(r.after, 29);
      expect(r.askAgainInDays, 2);
    });
    test('خیس: ۲ روز بلندتر و ۴ روز بعد دوباره', () {
      final r = run(Soil.wet);
      expect(r.after, 30);
      expect(r.askAgainInDays, 4);
    });
    test('گیاه همیشه‌نم زودتر دوباره پرسیده می‌شود', () {
      expect(run(Soil.damp, wc: 'MOIST', current: 7, guide: 7, since: 7).askAgainInDays, 1);
      expect(run(Soil.wet, wc: 'MOIST', current: 7, guide: 7, since: 7).askAgainInDays, 2);
    });
    test('سقف دو برابر راهنما', () {
      expect(run(Soil.wet, current: 56, guide: 28, since: 56).after, 56);
    });
    test('یادگیری خاموش: فاصله ثابت', () {
      final r = run(Soil.wet, learning: false);
      expect(r.after, 28);
      expect(r.changed, isFalse);
    });
  });

  group('اعلان‌های آیفون', () {
    MyPlant plant(String name, DateTime lastWater, int every) => MyPlant(
          id: name.length,
          speciesId: 'x',
          nickname: name,
          room: 'پذیرایی',
          createdAt: lastWater.millisecondsSinceEpoch,
          waterEveryDays: every,
          lastWateredAt: lastWater.millisecondsSinceEpoch,
          autoWater: false,
        );

    test('فقط روزهایی که گیاهی نوبتش است، در ساعت انتخابی', () {
      final now = DateTime(2026, 12, 2, 8, 0);
      final plan = iosReminderPlan(
        plants: [plant('مونی', DateTime(2026, 11, 30, 10), 5)],
        now: now,
        hour: 9,
        minute: 30,
        askSoil: true,
      );
      final first = DateTime.fromMillisecondsSinceEpoch(plan.first['at'] as int);
      expect(first, DateTime(2026, 12, 5, 9, 30));
      expect(plan.length, 14 - 3);
      expect(plan.first['title'], 'مونی عزیزت شاید تشنه باشه');
      expect(plan.first['body'], contains('خاکش'));
    });

    test('ساعت امروز گذشته باشد، امروز اعلان ندارد', () {
      final now = DateTime(2026, 12, 2, 10, 0);
      final plan = iosReminderPlan(
        plants: [plant('سانسوریا', DateTime(2026, 11, 1), 7)],
        now: now,
        hour: 9,
        minute: 0,
        askSoil: false,
      );
      expect(DateTime.fromMillisecondsSinceEpoch(plan.first['at'] as int), DateTime(2026, 12, 3, 9, 0));
      expect(plan.first['title'], 'سانسوریا عزیزت تشنه‌ست!');
    });
  });
}
