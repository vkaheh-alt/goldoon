import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:goldoon/data/plant.dart';
import 'package:goldoon/data/zones.dart';

Plant zoned(double? min, double? max) => Plant.fromJson({
      'id': 'x',
      'scientificName': 'x',
      'nameFa': 'x',
      'lightLevel': 'MEDIUM',
      'luxMin': 500,
      'luxTargetMin': 1000,
      'luxTargetMax': 5000,
      'waterDaysSummer': 7,
      'waterDaysWinter': 14,
      if (min != null) 'zoneMin': min,
      if (max != null) 'zoneMax': max,
    });

void main() {
  test('دما به زون USDA (مرزهای فارنهایت)', () {
    // 8b = ۱۵ تا ۲۰ درجه‌ی فارنهایت (≈ ‎-۹٫۴ تا ‎-۶٫۷ سانتی‌گراد)
    expect(Zones.fromMinC(-7), 8.5);
    expect(Zones.fromMinC(-9.5), 8.0);
    expect(Zones.fromMinC(-1.0), 10.0); // 30–35°F
    expect(Zones.fromMinC(5.0), 11.0); // 40–45°F
    expect(Zones.fromMinC(-20.0), 6.5); // ‎-4°F → 6b
    expect(Zones.label(9.5), '۹b');
    expect(Zones.label(10.0), '۱۰a');
  });

  test('میانگین سردترین دمای هر سال زمستانی', () {
    final times = <String>[];
    final mins = <double?>[];
    for (var y = 2000; y < 2012; y++) {
      for (var d = DateTime(y, 7, 1); d.isBefore(DateTime(y + 1, 7, 1)); d = d.add(const Duration(days: 1))) {
        times.add('${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}');
        // سردترین روز هر زمستان ۱۵ ژانویه است: یک سال در میان ‎-۸ و ‎-۱۰ درجه
        mins.add(d.month == 1 && d.day == 15 ? (y.isEven ? -8.0 : -10.0) : 2.0);
      }
    }
    final r = ZoneService.fromDaily(times, mins);
    expect(r.years, 12);
    expect(r.avgMinC, closeTo(-9.0, 0.001));
    expect(r.recordMinC, -10.0);
    expect(r.zone, 8.5); // ‎-9°C = 15.8°F → 8b
    expect(r.janMeanMinC, lessThan(2.0));
  });

  test('اصلاح ERA5 با ایستگاه: اختلاف کمینه‌ی ژانویه به زون اضافه می‌شود', () {
    // ERA5 تهران ‎-۱۵ میانگین سردترین شب و ‎-۳٫۷ میانگین کمینه‌ی ژانویه؛ ایستگاه ‎+۱٫۳
    const raw = ZoneResult(7.5, -15, -20, 30, janMeanMinC: -3.7);
    final st = nearestStation(35.69, 51.39);
    expect(st.name, 'تهران');
    final c = ZoneService.corrected(raw, st, -3.7);
    expect(c.correctionC, closeTo(5.0, 0.001));
    expect(c.avgMinC, closeTo(-10.0, 0.001));
    expect(c.zone, 8.0);
  });

  test('تطبیق زون گیاه با زون شهر', () {
    final p = zoned(8.0, 10.5); // 8a تا 10b
    expect(p.fitFor(null), ZoneFit.unknown);
    expect(p.fitFor(8.0), ZoneFit.outdoor);
    expect(p.fitFor(10.5), ZoneFit.outdoor);
    expect(p.fitFor(7.5), ZoneFit.borderline);
    expect(p.fitFor(7.0), ZoneFit.indoorWinter);
    expect(p.fitFor(11.5), ZoneFit.tooWarm);
    expect(zoned(null, null).fitFor(8.0), ZoneFit.unknown);
  });

  test('داده‌ی زون در دانشنامه معتبر است', () {
    final j = jsonDecode(File('assets/plants.json').readAsStringSync()) as Map<String, dynamic>;
    var withZone = 0;
    for (final p in (j['plants'] as List).cast<Map<String, dynamic>>()) {
      if (p['zoneMin'] == null) {
        expect(p['zoneMax'], isNull, reason: p['id'] as String);
        continue;
      }
      withZone++;
      final min = (p['zoneMin'] as num).toDouble(), max = (p['zoneMax'] as num).toDouble();
      expect(min <= max, isTrue, reason: p['id'] as String);
      expect(min >= 1 && max <= 13.5, isTrue, reason: p['id'] as String);
      expect((min * 2) % 1, 0, reason: 'نیم‌زون ${p['id']}');
      expect((p['zoneSource'] as Map)['url'], startsWith('https://'), reason: p['id'] as String);
    }
    expect(withZone, greaterThan(250));
  });
}
