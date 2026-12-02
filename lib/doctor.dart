import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'data/db.dart';
import 'data/plant.dart';
import 'util/fa.dart';

/// یک پیام در گفتگوی گیاه‌پزشک
class DoctorMessage {
  final bool fromUser;
  final String text;
  final String? imagePath;
  const DoctorMessage(this.fromUser, this.text, {this.imagePath});
}

class DoctorError implements Exception {
  final String message;
  DoctorError(this.message);
}

/// گیاه‌پزشک: سؤال کاربر + اطلاعات گیاه را به سرور واسط (server/worker.js، مسیر /doctor) می‌فرستد.
/// این‌که پشت سرور کدام هوش مصنوعی باشد فقط در تنظیمات سرور تعیین می‌شود.
class DoctorService {
  static bool get available => serverUrl.isNotEmpty;

  /// اطلاعاتی که همراه سؤال فرستاده می‌شود تا جواب بر اساس داده‌ی واقعی باشد، نه حدس
  static Map<String, Object?> context(Plant? p, MyPlant? m, List<CareLog> logs) => {
        if (p != null)
          'species': {
            'nameFa': p.nameFa,
            'scientificName': p.scientificName,
            'family': p.family,
            'light': '${p.lightFa}؛ بازه‌ی مناسب ${p.luxTargetMin} تا ${p.luxTargetMax} لوکس؛ ${p.directSunFa}',
            'water': p.waterRuleFa,
            'waterReminderDays': {'summer': p.waterDaysSummer, 'winter': p.waterDaysWinter},
            'temperature': p.tempNoteFa,
            if (p.humidityFa != null) 'humidity': p.humidityFa,
            if (p.soilFa != null) 'soil': p.soilFa,
            if (p.fertilizerFa != null) 'fertilizer': p.fertilizerFa,
            'petToxicity': p.petToxicityNoteFa,
            if (p.problems.isNotEmpty)
              'knownProblems': [for (final pr in p.problems) '${pr.symptom} ← ${pr.cause} ← ${pr.fix}'],
          },
        if (m != null)
          'myPlant': {
            'nickname': m.nickname,
            'room': m.room,
            'waterEveryDays': m.waterEveryDays,
            'lastWatered': relativeDayFa(m.lastWateredAt),
            'nextWater': relativeDayFa(m.nextWaterAt),
            if (m.lastLux != null) 'measuredLux': '${m.lastLux!.round()}${m.lastLuxEstimated ? ' (تخمین با دوربین)' : ''}',
            if (m.lastLuxAt != null) 'measuredAt': relativeDayFa(m.lastLuxAt!),
          },
        if (logs.isNotEmpty)
          'recentCare': [for (final l in logs.take(10)) '${relativeDayFa(l.at)}: ${l.type}${l.value != null ? ' ${l.value!.round()}' : ''}'],
        'season': _season(),
      };

  static String _season() {
    final m = DateTime.now().month;
    if (m >= 3 && m <= 5) return 'بهار';
    if (m >= 6 && m <= 8) return 'تابستان';
    if (m >= 9 && m <= 11) return 'پاییز';
    return 'زمستان';
  }

  static Future<String> ask(Map<String, Object?> plant, List<DoctorMessage> history, {File? image}) async {
    if (!available) throw DoctorError('گیاه‌پزشک هنوز به سرور وصل نیست.');
    try {
      final body = jsonEncode({
        'plant': plant,
        'messages': [
          for (final m in history.length > 10 ? history.sublist(history.length - 10) : history)
            {'role': m.fromUser ? 'user' : 'assistant', 'text': m.text},
        ],
        if (image != null) 'image': base64Encode(await image.readAsBytes()),
      });
      final res = await http
          .post(Uri.parse('$serverUrl/doctor'),
              headers: {'content-type': 'application/json', 'x-goldoon-token': serverToken}, body: body)
          .timeout(const Duration(seconds: 60));
      if (res.statusCode == 413) throw DoctorError('عکس خیلی بزرگه؛ یه عکس دیگه امتحان کن.');
      if (res.statusCode != 200) throw DoctorError('سرور گیاه‌پزشک جواب نداد. چند دقیقه دیگه دوباره امتحان کن.');
      final reply = ((jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>)['reply'] as String?)?.trim() ?? '';
      if (reply.isEmpty) throw DoctorError('جوابی نیومد. دوباره بپرس.');
      return reply;
    } on DoctorError {
      rethrow;
    } on SocketException {
      throw DoctorError('اینترنت وصل نیست.');
    } on TimeoutException {
      throw DoctorError('جواب خیلی طول کشید. دوباره امتحان کن.');
    } on http.ClientException {
      throw DoctorError('اینترنت وصل نیست.');
    } catch (_) {
      throw DoctorError('مشکلی پیش اومد. دوباره امتحان کن.');
    }
  }
}
