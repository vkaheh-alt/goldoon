import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../account.dart';
import '../config.dart';
import '../health.dart';
import '../identify.dart';
import '../native.dart';
import '../util/fa.dart';
import 'db.dart';
import 'diseases.dart';
import 'plant.dart';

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

  bool get hasPets => sp.getBool('has_pets') ?? false;
  set hasPets(bool v) => sp.setBool('has_pets', v);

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
    await plants.load();
    await diseases.load();
    HealthService.testKey = prefs.plantIdKey;
    await Account.I.init(prefs.sp);
    Account.I.exportData = _export;
    Account.I.importData = _import;
    await db.open();
    myPlants = await db.all();
    final info = await NativeBridge.lightInfo();
    lightSensorAvailable = info.$1;
    lightSensorMax = info.$2;
    unawaited(NativeBridge.scheduleReminders(prefs.reminderHour));
  }

  Future<void> _reload({bool backup = true}) async {
    myPlants = await db.all();
    notifyListeners();
    if (backup) Account.I.scheduleBackup();
  }

  Future<Map<String, Object?>> _export() async => {
        'v': 1,
        ...await db.export(),
        'prefs': {
          'hasPets': prefs.hasPets,
          'reminderHour': prefs.reminderHour,
          'calibration': prefs.calibration,
        },
      };

  Future<void> _import(Map<String, Object?> d) async {
    List<Map<String, Object?>> rows(Object? x) =>
        [for (final r in (x as List?) ?? const []) (r as Map).cast<String, Object?>()];
    await db.replaceAll(rows(d['plants']), rows(d['logs']));
    final p = (d['prefs'] as Map?) ?? const {};
    if (p['hasPets'] is bool) prefs.hasPets = p['hasPets'] as bool;
    if (p['reminderHour'] is num) prefs.reminderHour = (p['reminderHour'] as num).toInt();
    if (p['calibration'] is num) prefs.calibration = (p['calibration'] as num).toDouble();
    await _reload(backup: false);
    unawaited(NativeBridge.scheduleReminders(prefs.reminderHour));
  }

  void touch() => notifyListeners();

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

  /// «آب دادم» — نسخه‌ی قبلی را برمی‌گرداند تا «برگرداندن» ممکن باشد.
  Future<MyPlant> water(MyPlant m) async {
    await db.update(m.copyWith(lastWateredAt: nowMs(), snoozedUntil: 0));
    await db.log(m.id, 'WATER');
    await _reload();
    return m;
  }

  /// «فردا»
  Future<MyPlant> snoozeOneDay(MyPlant m) async {
    await db.update(m.copyWith(snoozedUntil: startOfDay(nowMs()) + dayMs));
    await db.log(m.id, 'SNOOZE');
    await _reload();
    return m;
  }

  /// «خاکش هنوز خیسه» — دو روز عقب می‌افتد و فاصله یک روز بیشتر می‌شود.
  Future<MyPlant> stillWet(MyPlant m) async {
    await db.update(m.copyWith(
      snoozedUntil: startOfDay(nowMs()) + 2 * dayMs,
      waterEveryDays: (m.waterEveryDays + 1).clamp(1, 60),
    ));
    await db.log(m.id, 'STILL_WET');
    await _reload();
    return m;
  }

  Future<void> restore(MyPlant previous) => updatePlant(previous);

  Future<void> saveLux(int plantId, double lux, bool estimated) async {
    final m = myPlant(plantId);
    if (m == null) return;
    await db.update(m.copyWith(lastLux: lux, lastLuxAt: nowMs(), lastLuxEstimated: estimated));
    await db.log(plantId, 'LUX', value: lux);
    await _reload();
  }
}
