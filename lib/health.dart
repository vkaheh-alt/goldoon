import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'data/diseases.dart';

/// یک پیشنهاد از Plant.id Health
class HealthSuggestion {
  final String name;
  final double probability;
  final Problem? problem; // مشکل متناظر در داده‌ی فارسی ما (اگر پیدا شد)
  const HealthSuggestion(this.name, this.probability, this.problem);
}

class HealthResult {
  final bool isPlant;
  final double healthyProbability;
  final List<HealthSuggestion> suggestions;
  const HealthResult(this.isPlant, this.healthyProbability, this.suggestions);

  bool get looksHealthy => healthyProbability >= 0.6;
}

class HealthError implements Exception {
  final String message;
  HealthError(this.message);
}

/// تشخیص بیماری از روی عکس با Plant.id Health (kindwise).
/// انتشار: از طریق سرور واسط (مسیر /health). تست: مستقیم با کلید Plant.id.
class HealthService {
  static String _key = '';

  /// کلید تست از تنظیمات (App آن را مقداردهی می‌کند)
  static set testKey(String v) => _key = v.trim();

  static String get _directKey => _key.isNotEmpty ? _key : plantIdApiKey;

  static bool get available => serverUrl.isNotEmpty || _directKey.isNotEmpty;

  static const _details = 'local_name,description,treatment,cause,common_names,url';

  static Future<HealthResult> assess(File photo, DiseaseRepository repo) async {
    if (!available) throw HealthError('تشخیص با عکس هنوز فعال نشده.');
    try {
      final image = base64Encode(await photo.readAsBytes());
      final body = jsonEncode({'images': [image], 'similar_images': false});
      final http.Response res;
      if (serverUrl.isNotEmpty) {
        res = await http
            .post(Uri.parse('$serverUrl/health'),
                headers: {'content-type': 'application/json', 'x-goldoon-token': serverToken}, body: body)
            .timeout(const Duration(seconds: 60));
      } else {
        res = await http
            .post(Uri.parse('https://plant.id/api/v3/health_assessment?details=$_details&language=en'),
                headers: {'content-type': 'application/json', 'Api-Key': _directKey}, body: body)
            .timeout(const Duration(seconds: 60));
      }
      if (res.statusCode == 401 || res.statusCode == 403) throw HealthError('کلید Plant.id درست نیست. در تنظیمات بررسی کن.');
      if (res.statusCode == 402 || res.statusCode == 429) throw HealthError('اعتبار Plant.id تمام شده.');
      if (res.statusCode == 413) throw HealthError('عکس خیلی بزرگه؛ یه عکس دیگه امتحان کن.');
      if (res.statusCode != 200 && res.statusCode != 201) throw HealthError('سرویس تشخیص جواب نداد. کمی بعد دوباره امتحان کن.');
      return parse(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>, repo);
    } on HealthError {
      rethrow;
    } on SocketException {
      throw HealthError('اینترنت وصل نیست.');
    } on TimeoutException {
      throw HealthError('جواب خیلی طول کشید. دوباره امتحان کن.');
    } on http.ClientException {
      throw HealthError('اینترنت وصل نیست.');
    } catch (_) {
      throw HealthError('مشکلی پیش اومد. دوباره امتحان کن.');
    }
  }

  static double _num(Object? v) => v is num ? v.toDouble() : 0;

  /// پاسخ v3 را می‌خواند: result.is_plant، result.is_healthy، result.disease.suggestions
  static HealthResult parse(Map<String, dynamic> j, DiseaseRepository repo) {
    final r = (j['result'] as Map?) ?? const {};
    final isPlantMap = r['is_plant'];
    final isPlant = isPlantMap is Map ? (isPlantMap['binary'] as bool? ?? _num(isPlantMap['probability']) >= 0.5) : true;
    final healthy = r['is_healthy'];
    final healthyProb = healthy is Map ? _num(healthy['probability']) : 0.0;
    final disease = (r['disease'] as Map?) ?? const {};
    final list = (disease['suggestions'] as List?) ?? const [];
    final out = <HealthSuggestion>[];
    for (final s in list.take(6)) {
      if (s is! Map) continue;
      final name = (s['name'] ?? '') as String;
      final details = (s['details'] as Map?) ?? const {};
      final common = ((details['common_names'] as List?) ?? const []).whereType<String>().join(' ');
      final p = repo.matchPlantId('$name $common');
      out.add(HealthSuggestion(name, _num(s['probability']), p));
    }
    return HealthResult(isPlant, healthyProb, out);
  }
}
