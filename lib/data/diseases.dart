import 'dart:convert';

import 'package:flutter/services.dart';

/// داده‌ی تشخیص بیماری و آفت (assets/diseases.json، ساخته‌شده با tools/build_diseases.py)
/// منبع همه‌ی مطالب: راهنماهای ترویجی دانشگاهی (UC IPM، UMN، CSU، UW–Madison، UMD).

class DxArea {
  final String id, fa;
  const DxArea(this.id, this.fa);
}

class DxSign {
  final String id, area, fa;
  const DxSign(this.id, this.area, this.fa);
}

class DxSource {
  final String title, url;
  const DxSource(this.title, this.url);
}

class Remedy {
  final String id, nameFa, kind, what;
  final List<String> how, cautions;
  final String? dose;
  const Remedy(this.id, this.nameFa, this.kind, this.what, this.how, this.cautions, this.dose);

  factory Remedy.fromJson(Map<String, dynamic> j) => Remedy(
        j['id'] as String,
        j['nameFa'] as String,
        j['kind'] as String,
        j['what'] as String,
        List<String>.from(j['how'] as List),
        List<String>.from((j['cautions'] as List?) ?? const []),
        j['dose'] as String?,
      );

  /// product | fertilizer | method
  String get kindFa => switch (kind) { 'product' => 'سم و محلول', 'fertilizer' => 'کود', _ => 'روش' };
}

class Problem {
  final String id, nameFa, nameEn, kind, summary, confirm, urgency;
  final List<String> signsFa, steps, remedies, prevention, plantIdKeys;
  final Map<String, int> signs;
  final bool contagious;
  final String? note;
  final List<DxSource> sources;

  const Problem({
    required this.id,
    required this.nameFa,
    required this.nameEn,
    required this.kind,
    required this.summary,
    required this.confirm,
    required this.urgency,
    required this.signsFa,
    required this.steps,
    required this.remedies,
    required this.prevention,
    required this.plantIdKeys,
    required this.signs,
    required this.contagious,
    required this.note,
    required this.sources,
  });

  factory Problem.fromJson(Map<String, dynamic> j) => Problem(
        id: j['id'] as String,
        nameFa: j['nameFa'] as String,
        nameEn: j['nameEn'] as String,
        kind: j['kind'] as String,
        summary: j['summary'] as String,
        confirm: j['confirm'] as String,
        urgency: (j['urgency'] ?? 'medium') as String,
        signsFa: List<String>.from(j['signsFa'] as List),
        steps: List<String>.from(j['steps'] as List),
        remedies: List<String>.from(j['remedies'] as List),
        prevention: List<String>.from(j['prevention'] as List),
        plantIdKeys: List<String>.from(j['plantIdKeys'] as List),
        signs: (j['signs'] as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toInt())),
        contagious: (j['contagious'] ?? false) as bool,
        note: j['note'] as String?,
        sources: [
          for (final s in (j['sources'] as List)) DxSource(s['title'] as String, s['url'] as String),
        ],
      );

  String get kindFa => switch (kind) {
        'pest' => 'آفت',
        'fungal' => 'بیماری قارچی',
        'bacterial' => 'بیماری باکتریایی',
        'nutrient' => 'کمبود مواد غذایی',
        _ => 'مشکل نگهداری',
      };

  String get urgencyFa => switch (urgency) { 'high' => 'فوری', 'low' => 'عجله نیست', _ => 'زود رسیدگی کن' };
}

/// یک تشخیص احتمالی با امتیاز
class DxMatch {
  final Problem problem;
  final double score;
  final bool fromPhoto;
  const DxMatch(this.problem, this.score, {this.fromPhoto = false});

  String get likelihoodFa => score >= 6 ? 'خیلی محتمل' : (score >= 4 ? 'محتمل' : 'ممکن');
}

class DiseaseRepository {
  List<DxArea> areas = const [];
  List<DxSign> signs = const [];
  List<DxSign> conditions = const [];
  Map<String, Remedy> remedies = const {};
  List<Problem> problems = const [];

  Future<void> load() async {
    final j = jsonDecode(await rootBundle.loadString('assets/diseases.json')) as Map<String, dynamic>;
    areas = [for (final a in j['areas'] as List) DxArea(a['id'] as String, a['fa'] as String)];
    signs = [for (final s in j['signs'] as List) DxSign(s['id'] as String, s['area'] as String, s['fa'] as String)];
    conditions = [for (final s in j['conditions'] as List) DxSign(s['id'] as String, 'condition', s['fa'] as String)];
    remedies = {for (final r in j['remedies'] as List) r['id'] as String: Remedy.fromJson(r as Map<String, dynamic>)};
    problems = [for (final p in j['problems'] as List) Problem.fromJson(p as Map<String, dynamic>)];
  }

  Problem? byId(String id) {
    for (final p in problems) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<DxSign> signsFor(Set<String> areaIds) => [for (final s in signs) if (areaIds.contains(s.area)) s];

  /// نشانه‌ها و شرایط انتخاب‌شده ← فهرست تشخیص‌ها، مرتب از محتمل‌ترین.
  /// [photoBoost]: امتیاز اضافه از نتیجه‌ی عکس (شناسه‌ی مشکل ← امتیاز).
  List<DxMatch> diagnose(Set<String> picked, {Map<String, double> photoBoost = const {}}) {
    final condIds = {for (final c in conditions) c.id};
    final hasSign = picked.any((id) => !condIds.contains(id));
    final out = <DxMatch>[];
    for (final p in problems) {
      var s = 0.0;
      var signHit = false;
      for (final id in picked) {
        final w = p.signs[id];
        if (w == null) continue;
        s += w;
        if (!condIds.contains(id)) signHit = true;
      }
      final boost = photoBoost[p.id] ?? 0;
      s += boost;
      // اگر نشانه انتخاب شده، فقط مشکل‌هایی که دست‌کم یک نشانه‌شان جور است (یا عکس پیشنهادشان داده)
      if (hasSign && !signHit && boost == 0) continue;
      if (s >= 2) out.add(DxMatch(p, s, fromPhoto: boost > 0));
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    return out.take(5).toList();
  }

  /// نام دسته‌ی Plant.id ← مشکل متناظر در داده‌ی ما (با کلیدواژه)
  Problem? matchPlantId(String name) {
    final n = name.toLowerCase();
    Problem? best;
    var bestLen = 0;
    for (final p in problems) {
      for (final k in p.plantIdKeys) {
        if (n.contains(k) && k.length > bestLen) {
          best = p;
          bestLen = k.length;
        }
      }
    }
    return best;
  }
}
