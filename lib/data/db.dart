import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../util/fa.dart';
import 'watering.dart';

/// گیاهی که کاربر به «گیاه‌های من» اضافه کرده.
class MyPlant {
  final int id;
  final String speciesId, nickname, room;
  final String? photoPath;
  final int createdAt, lastWateredAt;

  /// فاصله‌ی دستی (وقتی autoWater خاموش است) یا آخرین فاصله‌ی حساب‌شده (برای سازگاری)
  final int waterEveryDays;

  /// فاصله‌ی شخصی تابستان و زمستان (۰ = استفاده از waterEveryDays). یادآور بومی هم همین‌ها را می‌خواند.
  final int daysSummer, daysWinter;

  /// ضریب یادگرفته نسبت به راهنما
  final double learnFactor;

  /// یادگیری خودکار روشن است؟
  final bool autoWater;

  /// اگر کاربر «فردا» یا «هنوز نمه» زده باشد، تا این زمان یادآوری نمی‌شود.
  final int snoozedUntil;
  final double? lastLux;
  final int? lastLuxAt;
  final bool lastLuxEstimated;

  const MyPlant({
    this.id = 0,
    required this.speciesId,
    required this.nickname,
    required this.room,
    this.photoPath,
    required this.createdAt,
    required this.waterEveryDays,
    required this.lastWateredAt,
    this.daysSummer = 0,
    this.daysWinter = 0,
    this.learnFactor = 1.0,
    this.autoWater = true,
    this.snoozedUntil = 0,
    this.lastLux,
    this.lastLuxAt,
    this.lastLuxEstimated = false,
  });

  /// فاصله‌ی آبیاری امروز (با توجه به فصل)
  int get interval {
    if (!autoWater || daysSummer <= 0 || daysWinter <= 0) return waterEveryDays;
    return isWinterMonth(DateTime.now().month) ? daysWinter : daysSummer;
  }

  int get nextWaterAt {
    final a = lastWateredAt + interval * dayMs;
    return a > snoozedUntil ? a : snoozedUntil;
  }

  bool get isDueToday => nextWaterAt <= endOfToday();

  MyPlant copyWith({
    int? id,
    String? nickname,
    String? room,
    String? photoPath,
    bool clearPhoto = false,
    int? waterEveryDays,
    int? lastWateredAt,
    int? daysSummer,
    int? daysWinter,
    double? learnFactor,
    bool? autoWater,
    int? snoozedUntil,
    double? lastLux,
    int? lastLuxAt,
    bool? lastLuxEstimated,
  }) =>
      MyPlant(
        id: id ?? this.id,
        speciesId: speciesId,
        nickname: nickname ?? this.nickname,
        room: room ?? this.room,
        photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
        createdAt: createdAt,
        waterEveryDays: waterEveryDays ?? this.waterEveryDays,
        lastWateredAt: lastWateredAt ?? this.lastWateredAt,
        daysSummer: daysSummer ?? this.daysSummer,
        daysWinter: daysWinter ?? this.daysWinter,
        learnFactor: learnFactor ?? this.learnFactor,
        autoWater: autoWater ?? this.autoWater,
        snoozedUntil: snoozedUntil ?? this.snoozedUntil,
        lastLux: lastLux ?? this.lastLux,
        lastLuxAt: lastLuxAt ?? this.lastLuxAt,
        lastLuxEstimated: lastLuxEstimated ?? this.lastLuxEstimated,
      );

  Map<String, Object?> toRow() => {
        if (id != 0) 'id': id,
        'speciesId': speciesId,
        'nickname': nickname,
        'room': room,
        'photoPath': photoPath,
        'createdAt': createdAt,
        'waterEveryDays': interval,
        'lastWateredAt': lastWateredAt,
        'snoozedUntil': snoozedUntil,
        'lastLux': lastLux,
        'lastLuxAt': lastLuxAt,
        'lastLuxEstimated': lastLuxEstimated ? 1 : 0,
        'daysSummer': daysSummer,
        'daysWinter': daysWinter,
        'learnFactor': learnFactor,
        'autoWater': autoWater ? 1 : 0,
      };

  static MyPlant fromRow(Map<String, Object?> r) => MyPlant(
        id: r['id'] as int,
        speciesId: r['speciesId'] as String,
        nickname: r['nickname'] as String,
        room: r['room'] as String,
        photoPath: r['photoPath'] as String?,
        createdAt: r['createdAt'] as int,
        waterEveryDays: r['waterEveryDays'] as int,
        lastWateredAt: r['lastWateredAt'] as int,
        snoozedUntil: (r['snoozedUntil'] as int?) ?? 0,
        lastLux: (r['lastLux'] as num?)?.toDouble(),
        lastLuxAt: r['lastLuxAt'] as int?,
        lastLuxEstimated: (r['lastLuxEstimated'] as int?) == 1,
        daysSummer: (r['daysSummer'] as int?) ?? 0,
        daysWinter: (r['daysWinter'] as int?) ?? 0,
        learnFactor: (r['learnFactor'] as num?)?.toDouble() ?? 1.0,
        autoWater: ((r['autoWater'] as int?) ?? 1) == 1,
      );
}

/// ثبت‌های تاریخچه. نوع‌ها: WATER، LUX، SNOOZE، STILL_WET (قدیمی)، SOIL (value: ۰ خشک، ۱ کمی نم، ۲ خیس)
class CareLog {
  final int id, plantId, at;
  final String type;
  final double? value;
  CareLog(this.id, this.plantId, this.type, this.at, this.value);
}

/// پایگاه داده‌ی محلی. نام فایل و جدول‌ها با یادآور بومی (Kotlin) هماهنگ است.
class Db {
  late Database _db;

  static const _v2Columns = {
    'daysSummer': 'INTEGER NOT NULL DEFAULT 0',
    'daysWinter': 'INTEGER NOT NULL DEFAULT 0',
    'learnFactor': 'REAL NOT NULL DEFAULT 1.0',
    'autoWater': 'INTEGER NOT NULL DEFAULT 1',
  };

  Future<void> open() async {
    final path = p.join(await getDatabasesPath(), 'goldoon.db');
    _db = await openDatabase(
      path,
      version: 2,
      onCreate: (db, v) async {
        await db.execute('''
          CREATE TABLE my_plants (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            speciesId TEXT NOT NULL,
            nickname TEXT NOT NULL,
            room TEXT NOT NULL,
            photoPath TEXT,
            createdAt INTEGER NOT NULL,
            waterEveryDays INTEGER NOT NULL,
            lastWateredAt INTEGER NOT NULL,
            snoozedUntil INTEGER NOT NULL DEFAULT 0,
            lastLux REAL,
            lastLuxAt INTEGER,
            lastLuxEstimated INTEGER NOT NULL DEFAULT 0,
            daysSummer INTEGER NOT NULL DEFAULT 0,
            daysWinter INTEGER NOT NULL DEFAULT 0,
            learnFactor REAL NOT NULL DEFAULT 1.0,
            autoWater INTEGER NOT NULL DEFAULT 1
          )''');
        await db.execute('''
          CREATE TABLE care_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            plantId INTEGER NOT NULL,
            type TEXT NOT NULL,
            at INTEGER NOT NULL,
            value REAL
          )''');
      },
      onUpgrade: (db, from, to) async {
        if (from < 2) {
          for (final e in _v2Columns.entries) {
            await db.execute('ALTER TABLE my_plants ADD COLUMN ${e.key} ${e.value}');
          }
        }
      },
    );
  }

  Future<List<MyPlant>> all() async =>
      (await _db.query('my_plants', orderBy: 'createdAt DESC')).map(MyPlant.fromRow).toList();

  Future<int> insert(MyPlant m) => _db.insert('my_plants', m.toRow());

  Future<void> update(MyPlant m) => _db.update('my_plants', m.toRow(), where: 'id = ?', whereArgs: [m.id]);

  Future<void> delete(int id) async {
    await _db.delete('my_plants', where: 'id = ?', whereArgs: [id]);
    await _db.delete('care_logs', where: 'plantId = ?', whereArgs: [id]);
  }

  /// ثبت در تاریخچه؛ شناسه‌ی ردیف را برمی‌گرداند تا «برگرداندن» بتواند پاکش کند.
  Future<int> log(int plantId, String type, {double? value, int? at}) =>
      _db.insert('care_logs', {'plantId': plantId, 'type': type, 'at': at ?? nowMs(), 'value': value});

  Future<void> deleteLog(int logId) => _db.delete('care_logs', where: 'id = ?', whereArgs: [logId]);

  /// آخرین آب‌دهی ثبت‌شده‌ی یک گیاه (برای وقتی یک ثبت حذف می‌شود)
  Future<int?> lastWaterAt(int plantId) async {
    final r = await _db.rawQuery("SELECT MAX(at) AS m FROM care_logs WHERE plantId = ? AND type = 'WATER'", [plantId]);
    return r.first['m'] as int?;
  }

  /// ردیف خام یک گیاه و تاریخچه‌اش (برای «برگرداندن» حذف گیاه)
  Future<(Map<String, Object?>, List<Map<String, Object?>>)?> snapshot(int id) async {
    final rows = await _db.query('my_plants', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final logs = await _db.query('care_logs', where: 'plantId = ?', whereArgs: [id]);
    return (Map.of(rows.first), [for (final l in logs) Map.of(l)]);
  }

  Future<void> restoreSnapshot((Map<String, Object?>, List<Map<String, Object?>>) s) async {
    await _db.transaction((t) async {
      await t.insert('my_plants', s.$1, conflictAlgorithm: ConflictAlgorithm.replace);
      for (final l in s.$2) {
        await t.insert('care_logs', l, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  /// برای پشتیبان‌گیری: همه‌ی ردیف‌ها همان‌طور که در پایگاه داده هستند
  Future<Map<String, Object?>> export() async => {
        'plants': await _db.query('my_plants'),
        'logs': await _db.query('care_logs'),
      };

  /// بازگردانی از پشتیبان: جایگزینی کامل داده‌های محلی (شناسه‌ها حفظ می‌شوند تا تاریخچه درست وصل بماند)
  Future<void> replaceAll(List<Map<String, Object?>> plants, List<Map<String, Object?>> logs) async {
    const known = {
      'id', 'speciesId', 'nickname', 'room', 'photoPath', 'createdAt', 'waterEveryDays', 'lastWateredAt', 'snoozedUntil',
      'lastLux', 'lastLuxAt', 'lastLuxEstimated', 'daysSummer', 'daysWinter', 'learnFactor', 'autoWater',
    };
    await _db.transaction((t) async {
      await t.delete('care_logs');
      await t.delete('my_plants');
      for (final r in plants) {
        await t.insert('my_plants', {for (final e in r.entries) if (known.contains(e.key)) e.key: e.value});
      }
      for (final r in logs) {
        await t.insert('care_logs', Map.of(r)..remove('id'));
      }
    });
  }

  Future<List<CareLog>> logs(int plantId, {int limit = 30}) async => (await _db.query('care_logs',
          where: 'plantId = ?', whereArgs: [plantId], orderBy: 'at DESC', limit: limit))
      .map((r) => CareLog(r['id'] as int, r['plantId'] as int, r['type'] as String, r['at'] as int, (r['value'] as num?)?.toDouble()))
      .toList();
}
