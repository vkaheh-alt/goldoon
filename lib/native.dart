import 'package:flutter/services.dart';

/// پل به کدهای بومی اندروید (android/…/MainActivity.kt و GoldoonNative.kt):
///  - سنسور نور محیط (دقیق‌ترین روش)
///  - تخمین لوکس با دوربین از روی نوردهی خودکار (برای گوشی‌های بدون سنسور)
///  - یادآور روزانه‌ی آب‌دهی با AlarmManager
class NativeBridge {
  static const _m = MethodChannel('goldoon/native');
  static const _light = EventChannel('goldoon/light');
  static const _camera = EventChannel('goldoon/cameraLux');

  /// (سنسور دارد؟، سقف اندازه‌گیری سخت‌افزار)
  static Future<(bool, double)> lightInfo() async {
    try {
      final r = await _m.invokeMapMethod<String, Object?>('lightInfo');
      return ((r?['available'] as bool?) ?? false, ((r?['maxRange'] as num?) ?? 0).toDouble());
    } catch (_) {
      return (false, 0.0);
    }
  }

  static Stream<double> lightReadings() => _light.receiveBroadcastStream().map((e) => (e as num).toDouble());

  /// لوکس تخمینی از دوربین پشت (مجوز دوربین باید از قبل گرفته شده باشد)
  static Stream<double> cameraReadings() => _camera.receiveBroadcastStream().map((e) => (e as num).toDouble());

  static Future<void> scheduleReminders(int hour) async {
    try {
      await _m.invokeMethod('scheduleReminders', {'hour': hour});
    } catch (_) {}
  }
}
