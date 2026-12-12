import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'data/plant.dart';

/// یک پیشنهاد شناسایی؛ plant اگر در دانشنامه‌ی فارسی باشد پر می‌شود.
class Suggestion {
  final String scientificName;
  final String family;
  final List<String> commonNames;
  final double probability;
  final Plant? plant;

  /// false یعنی گونه‌ی دقیق در دانشنامه نیست و فقط هم‌جنسش پیدا شد
  final bool exactMatch;

  Suggestion(this.scientificName, this.probability, this.plant,
      {this.family = '', this.commonNames = const [], this.exactMatch = true});
}

sealed class IdResult {
  /// امتیازهای Pl@ntNet معمولاً پایین‌تر از ۱ است؛ بالای ۵۰٪ را مطمئن می‌دانیم
  static const confident = 0.50;

  /// زیر ۱۵٪ یعنی سرویس واقعاً مطمئن نیست
  static const unsure = 0.15;
}

class IdSuccess extends IdResult {
  final List<Suggestion> suggestions;

  /// نتیجه‌ی نمایشی (بدون سرویس واقعی) — فقط برای دیدن فلوها
  final bool demo;
  final int? remainingToday;
  /// کاربر گفته «این نیست»: گزینه‌ها را برای انتخاب نشان بده
  final bool forceUnsure;
  IdSuccess(this.suggestions, {this.demo = false, this.remainingToday, this.forceUnsure = false});
  Suggestion? get best => suggestions.isEmpty ? null : suggestions.first;
  bool get isConfident => !demo && !forceUnsure && (best?.probability ?? 0) >= IdResult.confident;
}

/// اطمینان خیلی کم یا گیاهی در عکس نیست
class IdNoPlant extends IdResult {}

/// اینترنت نیست؛ عکس در صف می‌ماند
class IdOffline extends IdResult {}

/// سرور یا API در دسترس نیست؛ از سهمیه کم نمی‌شود
class IdServerDown extends IdResult {}

/// مشکل کلید یا سهمیه‌ی سرویس شناسایی (پیام برای کاربر)
class IdServiceProblem extends IdResult {
  final String message;
  IdServiceProblem(this.message);
}

abstract class Identifier {
  bool get isDemo;
  Future<IdResult> identify(File photo);
}

/// شناسایی با Pl@ntNet (my.plantnet.org) — سرویس علمی رایگان برای استفاده‌ی غیرتجاری (۵۰۰ شناسایی در روز).
/// مستندات: https://my.plantnet.org/doc/api/identify
/// برای نسخه‌ی تجاری کافه‌بازار باید طرح پولی گرفته شود یا کلید پشت سرور واسط (server/) برود.
class PlantNetIdentifier implements Identifier {
  final String apiKey;
  final PlantRepository plants;
  PlantNetIdentifier(this.apiKey, this.plants);

  @override
  bool get isDemo => false;

  @override
  Future<IdResult> identify(File photo) async {
    try {
      final uri = Uri.parse('https://my-api.plantnet.org/v2/identify/all').replace(queryParameters: {
        'api-key': apiKey,
        'nb-results': '5',
        'lang': 'en',
      });
      final req = http.MultipartRequest('POST', uri)
        ..files.add(await http.MultipartFile.fromPath('images', photo.path))
        ..fields['organs'] = 'auto';
      final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 30)));
      if (res.statusCode == 404) return IdNoPlant();
      if (res.statusCode == 401 || res.statusCode == 403) {
        return IdServiceProblem('کلید Pl@ntNet نامعتبره. در تنظیمات کلید درست رو وارد کن.');
      }
      if (res.statusCode == 429) {
        return IdServiceProblem('سهمیه‌ی روزانه‌ی Pl@ntNet تموم شده. فردا دوباره امتحان کن.');
      }
      if (res.statusCode != 200) return IdServerDown();

      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final results = ((data['results'] as List?) ?? const []).cast<Map<String, dynamic>>();
      if (results.isEmpty) return IdNoPlant();

      final list = <Suggestion>[];
      for (final r in results.take(3)) {
        final sp = (r['species'] as Map<String, dynamic>?) ?? const {};
        final name = (sp['scientificNameWithoutAuthor'] as String?) ?? (sp['scientificName'] as String?) ?? '';
        final fam = ((sp['family'] as Map<String, dynamic>?)?['scientificNameWithoutAuthor'] as String?) ?? '';
        final common = ((sp['commonNames'] as List?) ?? const []).cast<String>().take(2).toList();
        final m = plants.match(name);
        list.add(Suggestion(name, ((r['score'] as num?) ?? 0).toDouble(), m?.plant,
            family: fam, commonNames: common, exactMatch: m?.exact ?? true));
      }
      if (list.first.probability < IdResult.unsure) return IdNoPlant();
      return IdSuccess(list, remainingToday: (data['remainingIdentificationRequests'] as num?)?.toInt());
    } on SocketException {
      return IdOffline();
    } on TimeoutException {
      return IdOffline();
    } on http.ClientException {
      return IdOffline();
    } catch (_) {
      return IdServerDown();
    }
  }
}

/// شناسایی از طریق سرور واسط خودمان (server/worker.js) تا کلید داخل اپ نباشد — برای انتشار.
/// پاسخ: {"isPlant":true,"suggestions":[{"scientificName","probability","family","commonNames"}],"remaining":498}
class ProxyIdentifier implements Identifier {
  final String url;
  final PlantRepository plants;
  ProxyIdentifier(this.url, this.plants);

  @override
  bool get isDemo => false;

  @override
  Future<IdResult> identify(File photo) async {
    try {
      final req = http.MultipartRequest('POST', Uri.parse(url))
        ..headers['x-goldoon-token'] = serverToken
        ..files.add(await http.MultipartFile.fromPath('image', photo.path));
      final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 35)));
      if (res.statusCode == 429) return IdServiceProblem('سهمیه‌ی روزانه‌ی شناسایی تموم شده. فردا دوباره امتحان کن.');
      if (res.statusCode != 200) return IdServerDown();
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final isPlant = (data['isPlant'] as bool?) ?? true;
      final raw = ((data['suggestions'] as List?) ?? const []).cast<Map<String, dynamic>>();
      if (!isPlant || raw.isEmpty) return IdNoPlant();
      final list = <Suggestion>[];
      for (final s in raw.take(3)) {
        final name = (s['scientificName'] as String?) ?? '';
        final m = plants.match(name);
        list.add(Suggestion(name, ((s['probability'] as num?) ?? 0).toDouble(), m?.plant,
            family: (s['family'] as String?) ?? '',
            commonNames: ((s['commonNames'] as List?) ?? const []).cast<String>(),
            exactMatch: m?.exact ?? true));
      }
      list.sort((a, b) => b.probability.compareTo(a.probability));
      if (list.first.probability < IdResult.unsure) return IdNoPlant();
      return IdSuccess(list, remainingToday: (data['remaining'] as num?)?.toInt());
    } on SocketException {
      return IdOffline();
    } on TimeoutException {
      return IdOffline();
    } on http.ClientException {
      return IdOffline();
    } catch (_) {
      return IdServerDown();
    }
  }
}

/// حالت نمایشی وقتی هیچ سرویسی تنظیم نشده: نتیجه‌ها تصادفی‌اند و در اپ برچسب «نمایشی» می‌خورند.
class DemoIdentifier implements Identifier {
  final PlantRepository plants;
  int _round = 0;
  DemoIdentifier(this.plants);

  @override
  bool get isDemo => true;

  @override
  Future<IdResult> identify(File photo) async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    final all = [...plants.all]..shuffle(Random());
    _round++;
    final probs = _round % 3 == 0 ? [0.31, 0.22, 0.18] : [0.82, 0.06, 0.03];
    return IdSuccess([for (var i = 0; i < 3; i++) Suggestion(all[i].scientificName, probs[i], all[i])], demo: true);
  }
}
