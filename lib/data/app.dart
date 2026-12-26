import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../account.dart';
import '../community.dart';
import '../config.dart';
import '../health.dart';
import '../identify.dart';
import '../native.dart';
import '../util/fa.dart';
import 'db.dart';
import 'diseases.dart';
import 'extras.dart';
import 'plant.dart';
import 'watering.dart';

/// تنظیمات کوچک محلی (بدون حساب کاربری).
class Prefs {
  final SharedPreferences sp;
  Prefs(this.sp);

  bool get onboarded => sp.getBool('onboarded') ?? false;
  set onboarded(bool v) => sp.setBool('onboarded', v);

  /// ضریب کالیبراسیون لوکس‌متر: عدد نمایش = خام × ضریب
  double get calibration => sp.getDouble('calibration') ?? 1.0;
  set calibration(double v) => sp.setDouble('calibration', v);

  int get reminderHour => sp.getInt('reminder_hour') ?? 9;
  set reminderHour(int v) => sp.setInt('reminder_hour', v);

  int get reminderMinute => sp.getInt('reminder_minute') ?? 0;
  set reminderMinute(int v) => sp.setInt('reminder_minute', v);

  /// قبل از «آب دادم» اول خاک رو بپرسیم (آبیاری هوشمند)
  bool get askSoil => sp.getBool('ask_soil') ?? true;
  set askSoil(bool v) => sp.setBool('ask_soil', v);

  /// کارت نکته‌ی فصل در صفحه‌ی امروز
  bool get seasonTips => sp.getBool('season_tips') ?? true;
  set seasonTips(bool v) => sp.setBool('season_tips', v);

  bool tipDone(String key) => sp.getBool('tip_done_$key') ?? false;
  void markTipDone(String key) => sp.setBool('tip_done_$key', true);

  bool get hasPets => sp.getBool('has_pets') ?? false;
  set hasPets(bool v) => sp.setBool('has_pets', v);

  /// زون سرمایی شهر کاربر (نیم‌زون، 9b = ۹٫۵)؛ null یعنی هنوز انتخاب نشده
  double? get zone => sp.getDouble('zone');

  /// اسم شهر؛ خالی یعنی زون دستی انتخاب شده
  String get zoneCity => sp.getString('zone_city') ?? '';

  /// میانگین سردترین دمای سال که زون از آن حساب شده (فقط وقتی از شهر حساب شده)
  double? get zoneAvgMinC => sp.getDouble('zone_avg_min');

  /// نسخه‌ی روش محاسبه؛ ۲ = اصلاح‌شده با ایستگاه هواشناسی (از ۰٫۲۶)
  static const zoneMethod = 2;
  bool get zoneStale => zoneCity.isNotEmpty && (sp.getInt('zone_method') ?? 1) < zoneMethod;

  void setZone(double z, {String city = '', double? avgMinC}) {
    sp.setDouble('zone', z);
    sp.setString('zone_city', city);
    sp.setInt('zone_method', zoneMethod);
    if (avgMinC == null) {
      sp.remove('zone_avg_min');
    } else {
      sp.setDouble('zone_avg_min', avgMinC);
    }
  }

  void clearZone() {
    sp.remove('zone');
    sp.remove('zone_city');
    sp.remove('zone_avg_min');
    sp.remove('zone_method');
  }

  /// «حیاط تهران» یا «حیاط شما» برای جمله‌ها
  String get zoneWhereFa => zoneCity.isEmpty ? 'شهر شما' : zoneCity;

  /// کلید Pl@ntNet برای تست شناسایی واقعی (از my.plantnet.org، رایگان)
  String get plantNetKey => sp.getString('plantnet_key') ?? '';
  set plantNetKey(String v) => sp.setString('plantnet_key', v.trim());

  /// کلید Plant.id برای تست تشخیص بیماری با عکس (از admin.kindwise.com)
  String get plantIdKey => sp.getString('plantid_key') ?? '';
  set plantIdKey(String v) {
    sp.setString('plantid_key', v.trim());
    HealthService.testKey = v;
  }

  bool get subscribed => sp.getBool('subscribed') ?? false;
  set subscribed(bool v) => sp.setBool('subscribed', v);

  /// عکس‌هایی که بدون اینترنت گرفته شده و در صف شناسایی‌اند.
  List<String> get pendingPhotos => sp.getStringList('pending_photos') ?? const [];
  set pendingPhotos(List<String> v) => sp.setStringList('pending_photos', v);

  int _today() {
    final d = DateTime.now();
    return d.year * 1000 + d.difference(DateTime(d.year)).inDays;
  }

  int scansToday() => sp.getInt('scan_day') == _today() ? (sp.getInt('scan_count') ?? 0) : 0;

  int questionsToday() => sp.getInt('q_day') == _today() ? (sp.getInt('q_count') ?? 0) : 0;

  void registerQuestion() {
    final c = questionsToday() + 1;
    sp.setInt('q_day', _today());
    sp.setInt('q_count', c);
  }

  void registerScan() {
    final c = scansToday() + 1;
    sp.setInt('scan_day', _today());
    sp.setInt('scan_count', c);
  }
}

/// وضعیت سراسری اپ: دانشنامه، گیاه‌های من، تنظیمات. صفحه‌ها با ListenableBuilder به آن گوش می‌دهند.
class App extends ChangeNotifier {
  App._();
  static final App I = App._();

  late Prefs prefs;
  late Extras extras;
  final plants = PlantRepository();
  final diseases = DiseaseRepository();
  final db = Db();
  late final DemoIdentifier _demo = DemoIdentifier(plants);

  /// سرویس شناسایی: سرور واسط (برای انتشار) ← Pl@ntNet با کلید (برای تست) ← حالت نمایشی
  Identifier get identifier {
    if (serverUrl.isNotEmpty) return ProxyIdentifier('$serverUrl/identify', plants);
    final key = prefs.plantNetKey.isNotEmpty ? prefs.plantNetKey : plantNetApiKey;
    if (key.isNotEmpty) return PlantNetIdentifier(key, plants);
    return _demo;
  }
  List<MyPlant> myPlants = const [];
  bool lightSensorAvailable = false;
  double lightSensorMax = 0;

  Future<void> init() async {
    prefs = Prefs(await SharedPreferences.getInstance());
    extras = Extras(prefs.sp);
    await plants.load();
    await diseases.load();
    HealthService.testKey = prefs.plantIdKey;
    await Account.I.init(prefs.sp);
    await Community.I.init(prefs.sp);
    Account.I.exportData = _export;
    Account.I.importData = _import;
    await db.open();
    myPlants = await db.all();
    await syncSeason();
    final info = await NativeBridge.lightInfo();
    lightSensorAvailable = info.$1;
    lightSensorMax = info.$2;
    unawaited(scheduleReminders());
  }

  Future<void> _reload({bool backup = true}) async {
    myPlants = await db.all();
    notifyListeners();
    if (backup) Account.I.scheduleBackup();
    if (Platform.isIOS) {
      _iosTimer?.cancel();
      _iosTimer = Timer(const Duration(seconds: 2), _scheduleIos);
    }
  }

  Timer? _iosTimer;

  Future<Map<String, Object?>> _export() async => {
        'v': 1,
        ...await db.export(),
        'prefs': {
          'hasPets': prefs.hasPets,
          'reminderHour': prefs.reminderHour,
          'reminderMinute': prefs.reminderMinute,
          'askSoil': prefs.askSoil,
          'calibration': prefs.calibration,
          if (prefs.zone != null) 'zone': prefs.zone,
          'zoneCity': prefs.zoneCity,
          if (prefs.zoneAvgMinC != null) 'zoneAvgMinC': prefs.zoneAvgMinC,
        },
      };

  Future<void> _import(Map<String, Object?> d) async {
    List<Map<String, Object?>> rows(Object? x) =>
        [for (final r in (x as List?) ?? const []) (r as Map).cast<String, Object?>()];
    await db.replaceAll(rows(d['plants']), rows(d['logs']));
    final p = (d['prefs'] as Map?) ?? const {};
    if (p['hasPets'] is bool) prefs.hasPets = p['hasPets'] as bool;
    if (p['reminderHour'] is num) prefs.reminderHour = (p['reminderHour'] as num).toInt();
    if (p['reminderMinute'] is num) prefs.reminderMinute = (p['reminderMinute'] as num).toInt();
    if (p['askSoil'] is bool) prefs.askSoil = p['askSoil'] as bool;
    if (p['calibration'] is num) prefs.calibration = (p['calibration'] as num).toDouble();
    if (p['zone'] is num) {
      prefs.setZone((p['zone'] as num).toDouble(),
          city: (p['zoneCity'] as String?) ?? '', avgMinC: (p['zoneAvgMinC'] as num?)?.toDouble());
    }
    myPlants = await db.all();
    await syncSeason();
    await _reload(backup: false);
    unawaited(scheduleReminders());
  }

  void touch() => notifyListeners();

  /// بعد از برگشتن به اپ: داده‌ای که یادآور بومی عوض کرده («فردا» از اعلان) و تغییر فصل
  Future<void> reloadFromDisk() async {
    myPlants = await db.all();
    await syncSeason();
    notifyListeners();
  }

  MyPlant? myPlant(int id) {
    for (final m in myPlants) {
      if (m.id == id) return m;
    }
    return null;
  }

  Future<int> addPlant(MyPlant m) async {
    final id = await db.insert(m);
    await _reload();
    return id;
  }

  Future<void> updatePlant(MyPlant m) async {
    await db.update(m);
    await _reload();
  }

  Future<void> deletePlant(int id) async {
    await db.delete(id);
    await _reload();
  }

  /// حذف گیاه با امکان برگرداندن (عکس شخصی هم دست نمی‌خورد تا برگرداندن کار کند)
  Future<Undo?> deletePlantUndoable(int id) async {
    final snap = await db.snapshot(id);
    if (snap == null) return null;
    await db.delete(id);
    await _reload();
    return Undo._snapshot(snap);
  }

  // ───────────── آبیاری ─────────────

  /// گیاه از داده‌ی منبع‌دار راهنمای فصلی دارد و یادگیری برایش معنی دارد؟
  bool canLearn(MyPlant m) {
    final p = plants.byId(m.speciesId);
    return p != null && p.waterClass != 'CUSTOM' && p.waterDaysSummer > 0 && p.waterDaysWinter > 0;
  }

  /// فاصله‌ی شخصی تابستان/زمستان را از روی ضریب پر می‌کند (گیاه تازه یا قدیمی)
  MyPlant withPersonalDays(MyPlant m, {double? factor}) {
    final p = plants.byId(m.speciesId);
    if (p == null || !canLearn(m)) return m.copyWith(daysSummer: 0, daysWinter: 0);
    final f = clampFactor(factor ?? m.learnFactor);
    final (s, w) = personalDays(p.waterDaysSummer, p.waterDaysWinter, f);
    return m.copyWith(learnFactor: f, daysSummer: s, daysWinter: w);
  }

  /// گیاه‌های نسخه‌های قبل: فاصله‌ی فعلی‌شان به ضریب تبدیل می‌شود تا چیزی عوض نشود.
  /// هر بار باز شدن اپ هم waterEveryDays با فصل هم‌سو می‌شود (برای یادآور بومی).
  Future<void> syncSeason() async {
    var changed = false;
    final winter = isWinterMonth(DateTime.now().month);
    for (final m in myPlants) {
      var n = m;
      if (m.autoWater && m.daysSummer == 0 && canLearn(m)) {
        final p = plants.byId(m.speciesId)!;
        final guide = winter ? p.waterDaysWinter : p.waterDaysSummer;
        n = withPersonalDays(m, factor: factorFromInterval(m.waterEveryDays, guide));
      }
      if (n != m || n.interval != m.waterEveryDays) {
        await db.update(n);
        changed = true;
      }
    }
    if (changed) myPlants = await db.all();
  }

  /// «آب دادم» (امروز یا یک روز گذشته). برای برگرداندن، Undo برمی‌گرداند.
  Future<Undo> water(MyPlant m, {int? at}) async {
    final t = at ?? nowMs();
    final next = m.copyWith(
      lastWateredAt: t > m.lastWateredAt ? t : m.lastWateredAt,
      snoozedUntil: t >= startOfDay(nowMs()) ? 0 : m.snoozedUntil,
    );
    await db.update(next);
    final logId = await db.log(m.id, 'WATER', at: t);
    await _reload();
    return Undo._(m, [logId]);
  }

  /// نتیجه‌ی «خاک رو لمس کن»
  /// نتیجه‌ی یک جواب خاک، بدون ثبت (برای پیش‌نمایش در برگه‌ی خاک)
  SoilResult previewSoil(MyPlant m, Soil soil) {
    final p = plants.byId(m.speciesId);
    final winter = isWinterMonth(DateTime.now().month);
    final guide = p == null ? 0 : (winter ? p.waterDaysWinter : p.waterDaysSummer);
    return learnFromSoil(
      soil: soil,
      factor: m.learnFactor,
      guideNow: guide,
      currentInterval: m.interval,
      daysSinceWater: (nowMs() - m.lastWateredAt) / dayMs,
      waterClass: p?.waterClass ?? 'CUSTOM',
      learning: m.autoWater && canLearn(m),
    );
  }

  Future<(Undo, SoilResult)> soilCheck(MyPlant m, Soil soil) async {
    final learning = m.autoWater && canLearn(m);
    final r = previewSoil(m, soil);
    var next = learning ? withPersonalDays(m, factor: r.factor) : m;
    final logIds = <int>[];
    logIds.add(await db.log(m.id, 'SOIL', value: soil.index.toDouble()));
    if (r.watered) {
      next = next.copyWith(lastWateredAt: nowMs(), snoozedUntil: 0);
      logIds.add(await db.log(m.id, 'WATER'));
    } else {
      next = next.copyWith(snoozedUntil: startOfDay(nowMs()) + r.askAgainInDays * dayMs);
    }
    await db.update(next);
    await _reload();
    return (Undo._(m, logIds), r);
  }

  /// «فردا»
  Future<Undo> snoozeOneDay(MyPlant m) async {
    await db.update(m.copyWith(snoozedUntil: startOfDay(nowMs()) + dayMs));
    final id = await db.log(m.id, 'SNOOZE');
    await _reload();
    return Undo._(m, [id]);
  }

  /// برگرداندن آخرین کار: ردیف گیاه به حالت قبل و ثبت‌های تاریخچه‌اش پاک می‌شوند.
  Future<void> undo(Undo u) async {
    if (u.snapshot != null) {
      await db.restoreSnapshot(u.snapshot!);
    } else {
      for (final id in u.logIds) {
        await db.deleteLog(id);
      }
      await db.update(u.plant!);
    }
    await _reload();
  }

  /// حذف یک ثبت اشتباه از تاریخچه. اگر آب‌دهی بود، «آخرین آب» از روی بقیه‌ی ثبت‌ها دوباره حساب می‌شود.
  Future<void> deleteLog(MyPlant m, CareLog l) async {
    await db.deleteLog(l.id);
    if (l.type == 'WATER') {
      final last = await db.lastWaterAt(m.id);
      await db.update(m.copyWith(lastWateredAt: last ?? m.createdAt));
    } else if (l.type == 'LUX') {
      // آخرین نور ثبت‌شده‌ی گیاه دست نمی‌خورد مگر همین ثبت آخرین بوده باشد
      if (m.lastLuxAt == l.at) await db.update(_withoutLux(m));
    }
    await _reload();
  }

  MyPlant _withoutLux(MyPlant m) => MyPlant(
        id: m.id,
        speciesId: m.speciesId,
        nickname: m.nickname,
        room: m.room,
        photoPath: m.photoPath,
        createdAt: m.createdAt,
        waterEveryDays: m.waterEveryDays,
        lastWateredAt: m.lastWateredAt,
        daysSummer: m.daysSummer,
        daysWinter: m.daysWinter,
        learnFactor: m.learnFactor,
        autoWater: m.autoWater,
        snoozedUntil: m.snoozedUntil,
      );

  /// جابه‌جا کردن روز یک آب‌دهی ثبت‌شده
  Future<void> moveWaterLog(MyPlant m, CareLog l, int newAt) async {
    await db.deleteLog(l.id);
    await db.log(m.id, 'WATER', at: newAt);
    final last = await db.lastWaterAt(m.id);
    await db.update(m.copyWith(lastWateredAt: last ?? m.createdAt));
    await _reload();
  }

  /// روشن/خاموش کردن یادگیری؛ در حالت دستی فاصله ثابت می‌ماند.
  Future<void> setWatering(MyPlant m, {required bool auto, int? manualDays}) async {
    if (auto && canLearn(m)) {
      await updatePlant(withPersonalDays(m.copyWith(autoWater: true)));
    } else {
      await updatePlant(m.copyWith(autoWater: false, waterEveryDays: manualDays ?? m.interval));
    }
  }

  Future<void> scheduleReminders() async {
    if (Platform.isIOS) return _scheduleIos();
    await NativeBridge.scheduleReminders(prefs.reminderHour, prefs.reminderMinute, prefs.askSoil);
  }

  /// آیفون کد پس‌زمینه‌ی روزانه ندارد؛ پس اعلان‌های ۱۴ روز آینده از همین‌جا حساب و یک‌جا ثبت می‌شوند
  /// و با هر تغییر (آب دادن، چک خاک، تنظیمات) دوباره ساخته می‌شوند.
  Future<void> _scheduleIos() async {
    final items = iosReminderPlan(
      plants: myPlants,
      now: DateTime.now(),
      hour: prefs.reminderHour,
      minute: prefs.reminderMinute,
      askSoil: prefs.askSoil,
    );
    await NativeBridge.scheduleIosReminders(items);
  }

  /// «فردا» از اعلان آیفون: همه‌ی گیاه‌های امروز یک روز عقب می‌افتند (مثل اندروید)
  Future<void> snoozeAllDue() async {
    final tomorrow = startOfDay(nowMs()) + dayMs;
    for (final m in myPlants.where((m) => m.isDueToday)) {
      await db.update(m.copyWith(snoozedUntil: tomorrow));
      await db.log(m.id, 'SNOOZE');
    }
    await _reload();
  }


  Future<void> saveLux(int plantId, double lux, bool estimated) async {
    final m = myPlant(plantId);
    if (m == null) return;
    await db.update(m.copyWith(lastLux: lux, lastLuxAt: nowMs(), lastLuxEstimated: estimated));
    await db.log(plantId, 'LUX', value: lux);
    await _reload();
  }
}

/// اطلاعات لازم برای «برگرداندن»
class Undo {
  final MyPlant? plant;
  final List<int> logIds;
  final (Map<String, Object?>, List<Map<String, Object?>>)? snapshot;
  Undo._(this.plant, this.logIds) : snapshot = null;
  Undo._snapshot(this.snapshot)
      : plant = null,
        logIds = const [];
}

/// برنامه‌ی اعلان‌های آیفون برای ۱۴ روز آینده: هر روز در ساعت انتخابی، فقط اگر گیاهی نوبتش باشد.
/// گیاهی که امروز آب نخورد فردا هم در فهرست می‌ماند (مثل اندروید که هر روز دوباره یادآوری می‌کند).
List<Map<String, Object>> iosReminderPlan({
  required List<MyPlant> plants,
  required DateTime now,
  required int hour,
  required int minute,
  required bool askSoil,
  int days = 14,
}) {
  final out = <Map<String, Object>>[];
  for (var d = 0; d < days; d++) {
    final day = DateTime(now.year, now.month, now.day + d);
    final at = DateTime(day.year, day.month, day.day, hour, minute);
    if (!at.isAfter(now)) continue;
    final end = DateTime(day.year, day.month, day.day, 23, 59, 59).millisecondsSinceEpoch;
    final due = [for (final m in plants) if (m.nextWaterAt <= end) m.nickname];
    if (due.isEmpty) continue;
    final n = toFa('${due.length}');
    out.add({
      'at': at.millisecondsSinceEpoch,
      // لحن برند بَرگا؛ برای یک گیاه اسمش را می‌آوریم
      'title': due.length == 1
          ? (askSoil ? '${due.first} عزیزت شاید تشنه باشه' : '${due.first} عزیزت تشنه‌ست!')
          : (askSoil ? 'امروز خاک $n گیاه رو چک کن' : 'امروز $n گیاه تشنه‌ان'),
      'body': due.length == 1
          ? (askSoil ? 'یه سر به خاکش بزن؛ اگه خشک بود، یه لیوان آب با دمای محیط بهش بده.' : 'وقتشه یه لیوان آب با دمای محیط بهش بدی.')
          : due.take(3).join('، ') + (due.length > 3 ? ' و ${toFa('${due.length - 3}')} تای دیگه' : ''),
    });
  }
  return out;
}
