import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

class AccountError implements Exception {
  final String message;
  AccountError(this.message);
}

/// حساب کاربری اختیاری (شماره موبایل + کد پیامکی) و پشتیبان‌گیری روی سرور PocketBase.
/// بدون حساب، اپ مثل قبل فقط روی گوشی کار می‌کند.
class Account extends ChangeNotifier {
  Account._();
  static final Account I = Account._();

  late SharedPreferences _sp;
  Timer? _debounce;
  bool syncing = false;

  /// سازنده‌ی تصویر کامل داده‌های اپ و برگرداننده‌ی آن (App هنگام شروع وصلش می‌کند)
  Future<Map<String, Object?>> Function()? exportData;
  Future<void> Function(Map<String, Object?> data)? importData;

  bool get available => accountServerUrl.isNotEmpty;
  String get token => _sp.getString('acc_token') ?? '';
  String get userId => _sp.getString('acc_user') ?? '';
  String get phone => _sp.getString('acc_phone') ?? '';
  /// اسمی که در پرسش و پاسخ نشان داده می‌شود (هیچ‌وقت شماره نشان داده نمی‌شود)
  String get displayName => _sp.getString('acc_name') ?? '';
  bool get signedIn => token.isNotEmpty;
  int get lastBackupAt => _sp.getInt('acc_backup_at') ?? 0;
  String get _backupId => _sp.getString('acc_backup_id') ?? '';

  Future<void> init(SharedPreferences sp) async => _sp = sp;

  Map<String, String> get _headers => {'content-type': 'application/json', if (signedIn) 'authorization': token};

  Future<Map<String, dynamic>> _call(String method, String path, {Object? body}) async {
    if (!available) throw AccountError('سرور حساب کاربری هنوز راه‌اندازی نشده.');
    try {
      final uri = Uri.parse('$accountServerUrl$path');
      final req = http.Request(method, uri)..headers.addAll(_headers);
      if (body != null) req.body = jsonEncode(body);
      final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 25)));
      final text = utf8.decode(res.bodyBytes);
      final json = text.isEmpty ? <String, dynamic>{} : (jsonDecode(text) as Map<String, dynamic>);
      if (res.statusCode == 401) {
        await _clear();
        throw AccountError('ورودت منقضی شده؛ دوباره وارد شو.');
      }
      if (res.statusCode >= 400) throw AccountError(serverMessage(json, res.statusCode));
      return json;
    } on AccountError {
      rethrow;
    } on SocketException {
      throw AccountError('اینترنت وصل نیست.');
    } on TimeoutException {
      throw AccountError('سرور جواب نداد؛ دوباره امتحان کن.');
    } on http.ClientException {
      throw AccountError('اینترنت وصل نیست.');
    } catch (_) {
      throw AccountError('مشکلی پیش اومد؛ دوباره امتحان کن.');
    }
  }

  /// درخواست عمومی به سرور با توکن کاربر (برای پرسش و پاسخ)
  Future<Map<String, dynamic>> api(String method, String path, {Object? body}) => _call(method, path, body: body);

  Future<void> setDisplayName(String name) async {
    final n = name.trim();
    await _call('PATCH', '/api/collections/users/records/$userId', body: {'display_name': n});
    await _sp.setString('acc_name', n);
    notifyListeners();
  }

  /// ارسال کد پیامکی
  Future<void> requestCode(String phone) => _call('POST', '/api/goldoon/otp/request', body: {'phone': phone});

  /// تأیید کد و ورود. خروجی: نسخه‌ی پشتیبان موجود روی سرور (اگر هست) تا اپ تصمیم بگیرد
  Future<RemoteBackup?> verify(String phone, String code) async {
    final r = await _call('POST', '/api/goldoon/otp/verify', body: {'phone': phone, 'code': code});
    final rec = (r['record'] as Map?) ?? const {};
    await _sp.setString('acc_token', (r['token'] as String?) ?? '');
    await _sp.setString('acc_user', (rec['id'] as String?) ?? '');
    await _sp.setString('acc_phone', (rec['phone'] as String?) ?? phone);
    await _sp.setString('acc_name', (rec['display_name'] as String?) ?? '');
    await _sp.remove('acc_backup_id');
    notifyListeners();
    return fetchBackup();
  }

  Future<RemoteBackup?> fetchBackup() async {
    final r = await _call('GET', '/api/collections/backups/records?perPage=1&filter=${Uri.encodeQueryComponent("user='$userId'")}');
    final items = (r['items'] as List?) ?? const [];
    if (items.isEmpty) return null;
    final it = items.first as Map<String, dynamic>;
    await _sp.setString('acc_backup_id', it['id'] as String);
    return RemoteBackup(
      (it['data'] as Map?)?.cast<String, Object?>() ?? const {},
      (it['plants_count'] as num?)?.toInt() ?? 0,
      DateTime.tryParse((it['updated'] as String?) ?? '')?.millisecondsSinceEpoch ?? 0,
    );
  }

  /// ذخیره‌ی کل داده‌ها روی سرور
  Future<void> backupNow() async {
    if (!signedIn || exportData == null) return;
    syncing = true;
    notifyListeners();
    try {
      final data = await exportData!();
      final body = {
        'user': userId,
        'data': data,
        'plants_count': ((data['plants'] as List?) ?? const []).length,
        'app_version': appVersion,
        'device': Platform.operatingSystem,
      };
      if (_backupId.isEmpty) {
        final r = await _call('POST', '/api/collections/backups/records', body: body);
        await _sp.setString('acc_backup_id', r['id'] as String);
      } else {
        await _call('PATCH', '/api/collections/backups/records/$_backupId', body: body..remove('user'));
      }
      await _sp.setInt('acc_backup_at', DateTime.now().millisecondsSinceEpoch);
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  /// بعد از هر تغییر صدا زده می‌شود؛ چند ثانیه صبر می‌کند تا تغییرهای پشت‌سرهم یکی شوند
  void scheduleBackup() {
    if (!signedIn) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 4), () => backupNow().catchError((_) {}));
  }

  Future<void> restore(RemoteBackup b) async {
    if (importData != null) await importData!(b.data);
    await _sp.setInt('acc_backup_at', DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> signOut() async {
    _debounce?.cancel();
    await _clear();
  }

  /// حذف کامل حساب و نسخه‌ی پشتیبان از سرور (داده‌های روی گوشی می‌مانند)
  Future<void> deleteAccount() async {
    await _call('DELETE', '/api/collections/users/records/$userId');
    await _clear();
  }

  Future<void> _clear() async {
    for (final k in ['acc_token', 'acc_user', 'acc_phone', 'acc_name', 'acc_backup_id', 'acc_backup_at']) {
      await _sp.remove(k);
    }
    notifyListeners();
  }
}

/// پیام خطای PocketBase: اول پیام فیلدها، بعد پیام کلی
String serverMessage(Map<String, dynamic> json, int status) {
  final data = json['data'];
  if (data is Map) {
    for (final v in data.values) {
      if (v is Map && v['code'] == 'validation_length_out_of_range') return 'متن خیلی کوتاه یا خیلی بلنده.';
      if (v is Map && v['message'] is String) return v['message'] as String;
    }
  }
  final m = json['message'];
  if (m is String && m.isNotEmpty && !m.startsWith('Failed') && !m.startsWith('Something')) return m;
  return 'خطای سرور ($status)';
}

class RemoteBackup {
  final Map<String, Object?> data;
  final int plantsCount;
  final int updatedAt;
  const RemoteBackup(this.data, this.plantsCount, this.updatedAt);
}
