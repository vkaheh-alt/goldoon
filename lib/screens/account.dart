import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../account.dart';
import '../config.dart';
import '../data/app.dart';
import '../ui/leaf.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';

/// ورود با شماره موبایل و کد پیامکی (اختیاری). بعد از ورود، داده‌ها روی سرور پشتیبان‌گیری می‌شوند.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool codeSent = false, busy = false;
  String? error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  String get _cleanPhone => toLatin(_phone.text).replaceAll(RegExp(r'[^0-9+]'), '');
  bool get _phoneOk => RegExp(r'^(\+98|0098|98|0)?9[0-9]{9}$').hasMatch(_cleanPhone);

  Future<void> _send() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await Account.I.requestCode(_cleanPhone);
      if (!mounted) return;
      setState(() => codeSent = true);
    } on AccountError catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _verify() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final remote = await Account.I.verify(_cleanPhone, toLatin(_code.text).trim());
      if (!mounted) return;
      await _reconcile(remote);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(true);
      showToast(context, 'وارد شدی؛ گیاه‌هات حالا پشتیبان دارند');
    } on AccountError catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// اگر هم روی سرور و هم روی گوشی داده هست، کاربر انتخاب می‌کند کدام بماند
  Future<void> _reconcile(RemoteBackup? remote) async {
    final local = App.I.myPlants.length;
    if (remote == null || remote.plantsCount == 0) {
      if (local > 0) await Account.I.backupNow();
      return;
    }
    if (local == 0) {
      await Account.I.restore(remote);
      return;
    }
    final g = G.of(context);
    final keepServer = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (d) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: g.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: const Text('کدام گیاه‌ها بمانند؟', style: T.headline),
          content: Text(
            'روی حسابت ${fa(remote.plantsCount)} گیاه ذخیره شده و روی این گوشی ${fa(local)} گیاه. '
            'یکی را انتخاب کن؛ دیگری جایگزین می‌شود.',
            style: T.callout.copyWith(color: g.muted),
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: Text('این گوشی (${fa(local)})', style: TextStyle(color: g.ink))),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: Text('حساب من (${fa(remote.plantsCount)})')),
          ],
        ),
      ),
    );
    if (keepServer == true) {
      await Account.I.restore(remote);
    } else {
      await Account.I.backupNow();
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: g.ground,
      body: Stack(children: [
        const Positioned(top: -40, left: -90, child: GrowthRings()),
        ListView(padding: EdgeInsets.fromLTRB(20, top + 10, 20, 40), children: [
          Row(children: [
            FillIconButton(Icons.arrow_forward_rounded, 'بازگشت', () {
              if (codeSent) {
                setState(() {
                  codeSent = false;
                  _code.clear();
                  error = null;
                });
              } else {
                Navigator.of(context).pop();
              }
            }),
          ]),
          const SizedBox(height: 28),
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: g.mint,
                borderRadius: leafRadius(42, 14),
                boxShadow: [BoxShadow(color: g.tint.withOpacity(0.25), blurRadius: 40)],
              ),
              child: Icon(codeSent ? Icons.sms_outlined : Icons.cloud_done_outlined, size: 40, color: g.tint),
            ),
          ),
          const SizedBox(height: 20),
          Text(codeSent ? 'کد را وارد کن' : 'گیاه‌هات رو گم نکن', textAlign: TextAlign.center, style: T.title1),
          const SizedBox(height: 6),
          Text(
            codeSent
                ? 'کد ۵ رقمی به ${toFa(_cleanPhone)} پیامک شد.'
                : 'با شماره موبایلت وارد شو تا گیاه‌ها، تاریخچه و تنظیماتت پشتیبان بگیرند و روی گوشی جدید هم برگردند.',
            textAlign: TextAlign.center,
            style: T.callout.copyWith(color: g.muted),
          ),
          const SizedBox(height: 28),
          AnimatedSwitcher(
            duration: Motion.d(context, Motion.medium),
            child: codeSent
                ? _Field(
                    key: const ValueKey('code'),
                    controller: _code,
                    label: 'کد تأیید',
                    hint: '•••••',
                    maxLength: 5,
                    autofill: const [AutofillHints.oneTimeCode],
                    letterSpacing: 12,
                    onChanged: (_) {
                      setState(() {});
                      if (toLatin(_code.text).trim().length == 5 && !busy) _verify();
                    },
                  )
                : _Field(
                    key: const ValueKey('phone'),
                    controller: _phone,
                    label: 'شماره موبایل',
                    hint: '۰۹۱۲ ۰۰۰ ۰۰۰۰',
                    maxLength: 14,
                    autofill: const [AutofillHints.telephoneNumber],
                    onChanged: (_) => setState(() {}),
                  ),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            BannerBox(error!, Icons.error_outline_rounded, BannerKind.danger),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            codeSent ? 'ورود' : 'دریافت کد',
            codeSent
                ? (toLatin(_code.text).trim().length == 5 ? _verify : null)
                : (_phoneOk ? _send : null),
            loading: busy,
            icon: codeSent ? Icons.login_rounded : Icons.sms_outlined,
          ),
          if (codeSent) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: busy ? null : _send,
              child: Text('کد نیامد؟ دوباره بفرست', style: T.callout.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            'شماره‌ات فقط برای ورود و نگهداری نسخه‌ی پشتیبان استفاده می‌شود. بدون ورود هم همه‌ی امکانات اپ روی همین گوشی کار می‌کند.',
            textAlign: TextAlign.center,
            style: T.caption.copyWith(color: g.muted),
          ),
          if (privacyPolicyUrl.isNotEmpty)
            TextButton(
              onPressed: () => openUrl(privacyPolicyUrl),
              child: Text('حریم خصوصی', style: T.caption.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
            ),
        ]),
      ]),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label, hint;
  final int maxLength;
  final Iterable<String> autofill;
  final double letterSpacing;
  final ValueChanged<String> onChanged;
  const _Field({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.maxLength,
    required this.autofill,
    required this.onChanged,
    this.letterSpacing = 1,
  });

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(right: 6, bottom: 6),
        child: Text(label, style: T.footnote.copyWith(color: g.muted, fontWeight: FontWeight.w700)),
      ),
      Directionality(
        textDirection: TextDirection.ltr,
        child: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.phone,
          autofillHints: autofill,
          maxLength: maxLength,
          textAlign: TextAlign.center,
          onChanged: onChanged,
          style: T.title2.copyWith(letterSpacing: letterSpacing, color: g.ink),
          decoration: InputDecoration(
            counterText: '',
            hintText: hint,
            hintStyle: T.title2.copyWith(color: g.muted.withOpacity(0.5), letterSpacing: letterSpacing),
            filled: true,
            fillColor: g.card,
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: g.line)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: g.tint, width: 1.5)),
          ),
        ),
      ),
    ]);
  }
}

/// صفحه‌ی حساب: شماره، وضعیت پشتیبان، پشتیبان‌گیری دستی، خروج، حذف حساب
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Account.I,
      builder: (context, _) {
        final g = G.of(context);
        final a = Account.I;
        final last = a.lastBackupAt;
        return Scaffold(
          backgroundColor: g.ground,
          appBar: AppBar(title: const Text('حساب کاربری', style: T.headline)),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            GroupedSection(rows: [
              ListRow(
                title: toFa(a.phone),
                subtitle: 'شماره‌ی ورود',
                leading: const RowIcon(Icons.phone_iphone_rounded, Color(0xFF3CF58C)),
              ),
              ListRow(
                title: 'آخرین پشتیبان',
                leading: const RowIcon(Icons.cloud_done_outlined, Color(0xFF5CC8FF)),
                value: a.syncing ? 'در حال ذخیره…' : (last == 0 ? 'هنوز نه' : relativeDayFa(last)),
              ),
            ]),
            const SizedBox(height: 16),
            SecondaryButton('همین الان پشتیبان بگیر', a.syncing
                ? null
                : () async {
                    try {
                      await a.backupNow();
                      if (context.mounted) showToast(context, 'پشتیبان ذخیره شد');
                    } on AccountError catch (e) {
                      if (context.mounted) showToast(context, e.message);
                    }
                  }, icon: Icons.cloud_upload_outlined),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () async {
                final ok = await confirmDialog(context, 'خروج از حساب؟', 'گیاه‌ها روی همین گوشی می‌مانند ولی دیگر پشتیبان‌گیری نمی‌شوند.', 'خروج');
                if (!ok) return;
                await a.signOut();
                if (context.mounted) Navigator.of(context).pop();
              },
              child: Text('خروج از حساب', style: T.callout.copyWith(color: g.ink)),
            ),
            TextButton(
              onPressed: () async {
                final ok = await confirmDialog(context, 'حذف حساب؟',
                    'حسابت و نسخه‌ی پشتیبانش برای همیشه از سرور پاک می‌شود. گیاه‌های روی همین گوشی می‌مانند.', 'حذف حساب',
                    destructive: true);
                if (!ok) return;
                try {
                  await a.deleteAccount();
                  if (context.mounted) Navigator.of(context).pop();
                } on AccountError catch (e) {
                  if (context.mounted) showToast(context, e.message);
                }
              },
              child: Text('حذف حساب', style: T.callout.copyWith(color: g.dangerFg)),
            ),
          ]),
        );
      },
    );
  }
}
