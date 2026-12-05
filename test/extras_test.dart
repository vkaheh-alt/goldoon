import 'package:flutter_test/flutter_test.dart';
import 'package:goldoon/data/db.dart';
import 'package:goldoon/data/extras.dart';
import 'package:goldoon/data/plant.dart';
import 'package:goldoon/util/fa.dart';

Plant plant(String id,
        {int luxMin = 500,
        int tMin = 1000,
        int tMax = 10000,
        String sun = 'NONE',
        String tox = 'NON_TOXIC',
        int summer = 7,
        int winter = 14,
        String? humidity,
        String wc = 'TOP_DRY'}) =>
    Plant.fromJson({
      'id': id,
      'scientificName': id,
      'nameFa': id,
      'lightLevel': 'MEDIUM',
      'directSun': sun,
      'luxMin': luxMin,
      'luxTargetMin': tMin,
      'luxTargetMax': tMax,
      'waterClass': wc,
      'waterDaysSummer': summer,
      'waterDaysWinter': winter,
      'humidity': humidity,
      'petToxicity': tox,
    });

MyPlant mine(int id, {required int lastWater, int days = 7}) => MyPlant(
      id: id,
      speciesId: 'x',
      nickname: 'گیاه $id',
      room: 'پذیرایی',
      createdAt: lastWater,
      waterEveryDays: days,
      lastWateredAt: lastWater,
      autoWater: false,
    );

void main() {
  group('حکم نور', () {
    final p = plant('a', luxMin: 500, tMin: 2000, tMax: 8000);
    test('زیر حداقل: اینجا نه', () => expect(lightVerdict(p, 300), LightVerdict.no));
    test('بین حداقل و بازه: سخت', () => expect(lightVerdict(p, 1000), LightVerdict.hard));
    test('داخل بازه: مناسب', () => expect(lightVerdict(p, 5000), LightVerdict.good));
    test('بالای بازه بدون آفتاب مستقیم: نور زیاد', () => expect(lightVerdict(p, 20000), LightVerdict.tooBright));
    test('بالای بازه با تحمل آفتاب: مناسب',
        () => expect(lightVerdict(plant('b', tMax: 8000, sun: 'FULL'), 20000), LightVerdict.good));
  });

  group('مشاور خرید', () {
    final all = [
      plant('safe', tox: 'NON_TOXIC'),
      plant('toxic', tox: 'TOXIC'),
      plant('unknown', tox: 'UNKNOWN'),
      plant('thirsty', summer: 3, winter: 5),
      plant('dark', luxMin: 3000, tMin: 6000, tMax: 20000),
    ];
    const room = Place('پذیرایی', 4000);

    test('با حیوان فقط غیرسمی‌ها؛ سمیت نامشخص هم نه', () {
      final r = advise(all, const AdvisorInput(purpose: Purpose.home, place: room, pets: true, weekly: false), month: 7);
      expect(r.map((s) => s.plant.id), isNot(contains('toxic')));
      expect(r.map((s) => s.plant.id), isNot(contains('unknown')));
    });

    test('هدیه همیشه بی‌خطر برای حیوان', () {
      final r = advise(all, const AdvisorInput(purpose: Purpose.gift, place: room, pets: false, weekly: false), month: 7);
      expect(r.every((s) => s.plant.petToxicity == 'NON_TOXIC'), isTrue);
    });

    test('هفته‌ای یه بار: گیاه پرآب کنار می‌ره', () {
      final r = advise(all, const AdvisorInput(purpose: Purpose.home, place: room, pets: false, weekly: true), month: 7);
      expect(r.map((s) => s.plant.id), isNot(contains('thirsty')));
    });

    test('نور ناکافی پیشنهاد نمی‌شه', () {
      final r = advise(all, const AdvisorInput(purpose: Purpose.home, place: room, pets: false, weekly: false), month: 7);
      expect(r.map((s) => s.plant.id), isNot(contains('dark')));
    });
  });

  group('سفر', () {
    final leave = startOfDay(nowMs()) + dayMs;

    test('آب بعدی بعد از برگشت: مشکلی نداره', () {
      final m = mine(1, lastWater: leave, days: 20);
      expect(tripPlan([m], leaveAt: leave, days: 10).single.action, TripAction.fine);
    });

    test('آب بعدی وسط سفر: همسایه یا فتیله', () {
      final m = mine(2, lastWater: leave - 3 * dayMs, days: 7);
      final t = tripPlan([m], leaveAt: leave, days: 10).single;
      expect(t.action, TripAction.midTrip);
      expect(t.waterOn, m.nextWaterAt);
    });

    test('سفر بالای ۳۰ روز: همه همسایه', () {
      final m = mine(3, lastWater: leave, days: 20);
      expect(tripPlan([m], leaveAt: leave, days: 40).single.action, TripAction.midTrip);
    });

    test('پیام همسایه فقط وقتی کسی آب لازم داره', () {
      final ok = tripPlan([mine(4, lastWater: leave, days: 30)], leaveAt: leave, days: 7);
      expect(neighborMessage(leaveAt: leave, days: 7, items: ok), isEmpty);
    });
  });

  group('چشه؟ با متن آزاد', () {
    test('نوک برگ قهوه‌ای کنار بخاری', () {
      final s = signsFromText('نوک برگاش قهوه‌ای و خشک شده، از وقتی بخاری رو روشن کردیم');
      expect(s, containsAll(['L_brown_tips', 'C_dry_air']));
    });

    test('برگ‌های پایینی زرد', () => expect(signsFromText('برگ های پایینیش زرد شده'), contains('L_yellow_old')));

    test('پشه‌ی ریز دور خاک', () => expect(signsFromText('پشه های ریز دور خاک گلدون میچرخن'), contains('B_gnats')));

    test('پژمرده با خاک خیس', () => expect(signsFromText('پژمرده شده ولی خاکش خیسه'), contains('W_wet')));

    test('حروف عربی و نیم‌فاصله یکسان دیده می‌شن', () {
      expect(signsFromText('برگ‌هاي پايينی زرد شده'), contains('L_yellow_old'));
    });

    test('خوردن گیاه توسط حیوان', () {
      expect(mentionsEating('گربه‌م برگش رو خورد'), isTrue);
      expect(mentionsEating('برگش زرد شده'), isFalse);
    });
  });
}
