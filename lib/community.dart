import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'account.dart';
import 'config.dart';
import 'data/db.dart';
import 'data/plant.dart';
import 'util/fa.dart';

/// پرسش و پاسخ (جامعه‌ی باغچه‌دارها) روی همان سرور PocketBase حساب کاربری.
/// ساختار داده و قانون‌ها: server/pocketbase/pb_migrations/1733600000_community.js و pb_hooks/community.pb.js

enum CFeed { forYou, unanswered, mine }

class CQuestion {
  final String id, userId, authorName, authorRole, text, photo, speciesId, speciesFa, status, solvedAnswer, outcome;
  final Map<String, dynamic> context;
  final int answersCount, solvedAt;
  final DateTime created;

  const CQuestion({
    required this.id,
    required this.userId,
    required this.authorName,
    required this.authorRole,
    required this.text,
    required this.photo,
    required this.speciesId,
    required this.speciesFa,
    required this.status,
    required this.solvedAnswer,
    required this.outcome,
    required this.context,
    required this.answersCount,
    required this.solvedAt,
    required this.created,
  });

  factory CQuestion.fromJson(Map<String, dynamic> j) => CQuestion(
        id: j['id'] as String,
        userId: (j['user'] as String?) ?? '',
        authorName: (j['author_name'] as String?) ?? 'باغچه‌دار',
        authorRole: (j['author_role'] as String?) ?? 'member',
        text: (j['text'] as String?) ?? '',
        photo: (j['photo'] as String?) ?? '',
        speciesId: (j['species_id'] as String?) ?? '',
        speciesFa: (j['species_fa'] as String?) ?? '',
        status: (j['status'] as String?) ?? 'open',
        solvedAnswer: (j['solved_answer'] as String?) ?? '',
        outcome: (j['outcome'] as String?) ?? '',
        context: (j['context'] is Map) ? (j['context'] as Map).cast<String, dynamic>() : const {},
        answersCount: (j['answers_count'] as num?)?.toInt() ?? 0,
        solvedAt: (j['solved_at'] as num?)?.toInt() ?? 0,
        created: DateTime.tryParse((j['created'] as String?) ?? '') ?? DateTime.now(),
      );

  bool get mine => userId.isNotEmpty && userId == Account.I.userId;
  bool get solved => status == 'solved';

  String? photoUrl({String thumb = '400x400'}) =>
      photo.isEmpty ? null : '$accountServerUrl/api/files/questions/$id/$photo${thumb.isEmpty ? '' : '?thumb=$thumb'}';

  /// «بهتر شد؟» دو هفته بعد از «حل شد»
  bool get checkinDue => mine && solved && outcome.isEmpty && solvedAt > 0 && DateTime.now().millisecondsSinceEpoch - solvedAt >= 14 * dayMs;
}

class CAnswer {
  final String id, questionId, userId, authorName, authorRole, text;
  final int helpful;
  final DateTime created;
  const CAnswer(this.id, this.questionId, this.userId, this.authorName, this.authorRole, this.text, this.helpful, this.created);

  factory CAnswer.fromJson(Map<String, dynamic> j) => CAnswer(
        j['id'] as String,
        (j['question'] as String?) ?? '',
        (j['user'] as String?) ?? '',
        (j['author_name'] as String?) ?? 'باغچه‌دار',
        (j['author_role'] as String?) ?? 'member',
        (j['text'] as String?) ?? '',
        (j['helpful_count'] as num?)?.toInt() ?? 0,
        DateTime.tryParse((j['created'] as String?) ?? '') ?? DateTime.now(),
      );

  bool get mine => userId.isNotEmpty && userId == Account.I.userId;

  /// جواب‌هایی که اسم سم، کود یا محلول دارند زیرشان هشدار مصرف طبق برچسب می‌آید
  bool get mentionsChemical => chemicalWords.any(text.contains);
}

const chemicalWords = [
  'سم', 'حشره‌کش', 'حشره کش', 'قارچ‌کش', 'قارچ کش', 'کنه‌کش', 'کنه کش', 'کود', 'محلول', 'روغن', 'صابون', 'الکل', 'اسپری', 'آفت‌کش', 'آفتکش',
];

String roleFa(String role) => switch (role) { 'expert' => 'کارشناس', 'experienced' => 'باغچه‌دار باتجربه', _ => '' };

class Community extends ChangeNotifier {
  Community._();
  static final Community I = Community._();

  late SharedPreferences _sp;
  Future<void> init(SharedPreferences sp) async => _sp = sp;

  bool get available => Account.I.available;
  bool get signedIn => Account.I.signedIn;

  static String _q(String v) => v.replaceAll("'", '').replaceAll('\\', '');

  Future<List<CQuestion>> feed(CFeed tab, {List<String> species = const [], int page = 1}) async {
    final uid = _q(Account.I.userId);
    final filter = switch (tab) {
      CFeed.forYou => species.isEmpty ? "status != 'hidden'" : "status != 'hidden' && (${species.map((s) => "species_id = '${_q(s)}'").join(' || ')})",
      CFeed.unanswered => "status = 'open' && answers_count = 0 && user != '$uid'",
      CFeed.mine => "user = '$uid'",
    };
    final r = await Account.I.api('GET',
        '/api/collections/questions/records?page=$page&perPage=20&sort=-created&skipTotal=1&filter=${Uri.encodeQueryComponent(filter)}');
    return [for (final it in (r['items'] as List? ?? const [])) CQuestion.fromJson(it as Map<String, dynamic>)];
  }

  /// سؤال‌های حل‌شده‌ی همین گیاه؛ برای «شاید جوابت اینجاست»
  Future<List<CQuestion>> solvedFor(String speciesId) async {
    if (speciesId.isEmpty) return const [];
    final f = "status = 'solved' && species_id = '${_q(speciesId)}'";
    final r = await Account.I.api('GET',
        '/api/collections/questions/records?perPage=5&sort=-answers_count&skipTotal=1&filter=${Uri.encodeQueryComponent(f)}');
    return [for (final it in (r['items'] as List? ?? const [])) CQuestion.fromJson(it as Map<String, dynamic>)];
  }

  Future<CQuestion> question(String id) async =>
      CQuestion.fromJson(await Account.I.api('GET', '/api/collections/questions/records/${_q(id)}'));

  Future<List<CAnswer>> answers(String qid) async {
    final f = "question = '${_q(qid)}'";
    final r = await Account.I.api('GET',
        '/api/collections/answers/records?perPage=200&sort=-helpful_count,created&skipTotal=1&filter=${Uri.encodeQueryComponent(f)}');
    return [for (final it in (r['items'] as List? ?? const [])) CAnswer.fromJson(it as Map<String, dynamic>)];
  }

  /// رأی‌های خود کاربر روی این جواب‌ها: شناسه‌ی جواب ← شناسه‌ی رأی
  Future<Map<String, String>> myVotes(List<String> answerIds) async {
    if (answerIds.isEmpty || !signedIn) return const {};
    final f = "user = '${_q(Account.I.userId)}' && (${answerIds.map((a) => "answer = '${_q(a)}'").join(' || ')})";
    final r = await Account.I.api('GET', '/api/collections/votes/records?perPage=200&skipTotal=1&filter=${Uri.encodeQueryComponent(f)}');
    return {for (final it in (r['items'] as List? ?? const [])) (it as Map)['answer'] as String: it['id'] as String};
  }

  /// فرستادن سؤال با عکس (چندبخشی، چون PocketBase فایل را این‌طور می‌گیرد)
  Future<CQuestion> ask({
    required String text,
    File? photo,
    String speciesId = '',
    String speciesFa = '',
    Map<String, dynamic> context = const {},
  }) async {
    if (!available) throw AccountError('پرسش و پاسخ هنوز روشن نشده.');
    try {
      final req = http.MultipartRequest('POST', Uri.parse('$accountServerUrl/api/collections/questions/records'))
        ..headers['authorization'] = Account.I.token
        ..fields['user'] = Account.I.userId
        ..fields['text'] = text.trim()
        ..fields['species_id'] = speciesId
        ..fields['species_fa'] = speciesFa
        ..fields['context'] = jsonEncode(context);
      if (photo != null) req.files.add(await http.MultipartFile.fromPath('photo', photo.path));
      final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 40)));
      final body = res.bodyBytes.isEmpty ? <String, dynamic>{} : jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      if (res.statusCode >= 400) throw AccountError(serverMessage(body, res.statusCode));
      final q = CQuestion.fromJson(body);
      await markSeen(q.id, 0);
      notifyListeners();
      return q;
    } on AccountError {
      rethrow;
    } on SocketException {
      throw AccountError('اینترنت وصل نیست.');
    } on TimeoutException {
      throw AccountError('فرستادن خیلی طول کشید؛ دوباره امتحان کن.');
    } on http.ClientException {
      throw AccountError('اینترنت وصل نیست.');
    }
  }

  Future<CAnswer> answer(String qid, String text) async {
    final r = await Account.I.api('POST', '/api/collections/answers/records',
        body: {'question': qid, 'user': Account.I.userId, 'text': text.trim()});
    notifyListeners();
    return CAnswer.fromJson(r);
  }

  Future<String> vote(String answerId) async =>
      (await Account.I.api('POST', '/api/collections/votes/records', body: {'answer': answerId, 'user': Account.I.userId}))['id'] as String;

  Future<void> unvote(String voteId) => Account.I.api('DELETE', '/api/collections/votes/records/${_q(voteId)}');

  Future<CQuestion> _patch(String qid, Map<String, Object?> body) async {
    final q = CQuestion.fromJson(await Account.I.api('PATCH', '/api/collections/questions/records/${_q(qid)}', body: body));
    notifyListeners();
    return q;
  }

  Future<CQuestion> markSolved(String qid, String answerId) => _patch(qid, {'status': 'solved', 'solved_answer': answerId});
  Future<CQuestion> reopen(String qid) => _patch(qid, {'status': 'open', 'solved_answer': ''});
  Future<CQuestion> setOutcome(String qid, String outcome) => _patch(qid, {'outcome': outcome});

  Future<void> report(String type, String id, String reason) => Account.I.api('POST', '/api/collections/reports/records',
      body: {'user': Account.I.userId, 'target_type': type, 'target_id': id, 'reason': reason});

  Future<void> deleteQuestion(String id) async {
    await Account.I.api('DELETE', '/api/collections/questions/records/${_q(id)}');
    notifyListeners();
  }

  Future<void> deleteAnswer(String id) => Account.I.api('DELETE', '/api/collections/answers/records/${_q(id)}');

  // ── جواب تازه برای سؤال‌های خودم (روی همین گوشی نگه داشته می‌شود) ──
  int seen(String qid) => _sp.getInt('cq_seen_$qid') ?? 0;
  Future<void> markSeen(String qid, int count) => _sp.setInt('cq_seen_$qid', count);
  bool hasNew(CQuestion q) => q.mine && q.answersCount > seen(q.id);
}

/// اطلاعات گیاه کاربر که همراه سؤال می‌رود؛ همان چیزی که کسی که جواب می‌دهد معمولاً اول می‌پرسد
Map<String, dynamic> plantContext(MyPlant m, Plant? p, {String? diagnosis}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return {
    if (m.room.isNotEmpty) 'room': m.room,
    if (m.lastLux != null) 'lux': m.lastLux!.round(),
    if (m.lastLuxAt != null) 'lux_days': ((now - m.lastLuxAt!) / dayMs).floor(),
    'water_every': m.interval,
    if (m.lastWateredAt > 0) 'water_days': ((now - m.lastWateredAt) / dayMs).floor(),
    if (p != null) 'lux_need': '${p.luxTargetMin}-${p.luxTargetMax}',
    if (diagnosis != null && diagnosis.isNotEmpty) 'diagnosis': diagnosis,
  };
}
