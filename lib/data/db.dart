import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../util/fa.dart';

/// گیاهی که کاربر به «گیاه‌های من» اضافه کرده.
class MyPlant {
  final int id;
  final String speciesId, nickname, room;
  final String? photoPath;
  final int createdAt, waterEveryDays, lastWateredAt;

  /// اگر کاربر «فردا» یا «خاکش هنوز خیسه» زده باشد، تا این زمان یادآوری نمی‌شود.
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
    this.snoozedUntil = 0,
    this.lastLux,
    this.lastLuxAt,
    this.lastLuxEstimated = false,
  });

  int get nextWaterAt {
    final a = lastWateredAt + waterEveryDays * dayMs;
    return a > snoozedUntil ? a : snoozedUntil;
  }

  bool get isDueToday => nextWaterAt <= endOfToday();

  MyPlant copyWith({
    int? id,
    String? nickname,
    String? room,
    int? waterEveryDays,
    int? lastWateredAt,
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
        photoPath: photoPath,
        createdAt: createdAt,
        waterEveryDays: waterEveryDays ?? this.waterEveryDays,
        lastWateredAt: lastWateredAt ?? this.lastWateredAt,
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
        'waterEveryDays': waterEveryDays,
        'lastWateredAt': lastWateredAt,
        'snoozedUntil': snoozedUntil,
        'lastLux': lastLux,
        'lastLuxAt': lastLuxAt,
        'lastLuxEstimated': lastLuxEstimated ? 1 : 0,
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
      );
}

class CareLog {
  final int plantId, at;
  final String type; // WATER, LUX, SNOOZE, STILL_WET
  final double? value;
  CareLog(this.plantId, this.type, this.at, this.value);
}

/// پایگاه داده‌ی محلی. نام فایل و جدول‌ها با یادآور بومی (Kotlin) هماهنگ است.
class Db {
  late Database _db;

  Future<void> open() async {
    final path = p.join(await getDatabasesPath(), 'goldoon.db');
    _db = await openDatabase(path, version: 1, onCreate: (db, v) async {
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
          lastLuxEstimated INTEGER NOT NULL DEFAULT 0
        )''');
      await db.execute('''
        CREATE TABLE care_logs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          plantId INTEGER NOT NULL,
          type TEXT NOT NULL,
          at INTEGER NOT NULL,
          value REAL
        )''');
    });
  }

  Future<List<MyPlant>> all() async =>
      (await _db.query('my_plants', orderBy: 'createdAt DESC')).map(MyPlant.fromRow).toList();

  Future<int> insert(MyPlant m) => _db.insert('my_plants', m.toRow());

  Future<void> update(MyPlant m) => _db.update('my_plants', m.toRow(), where: 'id = ?', whereArgs: [m.id]);

  Future<void> delete(int id) async {
    await _db.delete('my_plants', where: 'id = ?', whereArgs: [id]);
    await _db.delete('care_logs', where: 'plantId = ?', whereArgs: [id]);
  }

  Future<void> log(int plantId, String type, {double? value}) =>
      _db.insert('care_logs', {'plantId': plantId, 'type': type, 'at': nowMs(), 'value': value});

  /// برای پشتیبان‌گیری: همه‌ی ردیف‌ها همان‌طور که در پایگاه داده هستند
  Future<Map<String, Object?>> export() async => {
        'plants': await _db.query('my_plants'),
        'logs': await _db.query('care_logs'),
      };

  /// بازگردانی از پشتیبان: جایگزینی کامل داده‌های محلی (شناسه‌ها حفظ می‌شوند تا تاریخچه درست وصل بماند)
  Future<void> replaceAll(List<Map<String, Object?>> plants, List<Map<String, Object?>> logs) async {
    await _db.transaction((t) async {
      await t.delete('care_logs');
      await t.delete('my_plants');
      for (final r in plants) {
        await t.insert('my_plants', Map.of(r));
      }
      for (final r in logs) {
        await t.insert('care_logs', Map.of(r)..remove('id'));
      }
    });
  }

  Future<List<CareLog>> logs(int plantId) async => (await _db.query('care_logs',
          where: 'plantId = ?', whereArgs: [plantId], orderBy: 'at DESC', limit: 30))
      .map((r) => CareLog(r['plantId'] as int, r['type'] as String, r['at'] as int, (r['value'] as num?)?.toDouble()))
      .toList();
}
