import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:goldoon/data/faq.dart';

void main() {
  final j = jsonDecode(File('assets/diseases.json').readAsStringSync()) as Map<String, dynamic>;
  final ids = {for (final p in j['problems'] as List) (p as Map)['id'] as String};
  final withSources = {
    for (final p in j['problems'] as List)
      if (((p as Map)['sources'] as List).isNotEmpty) p['id'] as String,
  };

  test('هر پرسش پرتکرار به مشکل‌های موجود و منبع‌دار وصل است', () {
    for (final f in faqs) {
      expect(f.problems, isNotEmpty, reason: f.id);
      for (final p in f.problems) {
        expect(ids, contains(p), reason: '${f.id} → $p');
        expect(withSources, contains(p), reason: '${f.id} → $p بی‌منبع');
      }
    }
  });

  test('شناسه‌ها یکتا', () => expect(faqs.map((f) => f.id).toSet().length, faqs.length));
}
