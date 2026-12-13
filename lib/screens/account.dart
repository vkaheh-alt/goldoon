import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../account.dart';
import '../config.dart';
import '../data/app.dart';
import '../ui/kit.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../ui/ph.dart';

/// ورود با شماره موبایل و کد پیامکی (اختیاری). بعد از ورود، داده‌ها روی سرور پشتیبان‌گیری می‌شوند.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _codeFocus = FocusNode();
  bool codeSent = false, busy = false, askName = false;
  String? error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    _name.dispose();
    _codeFocus.dispose();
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
      if (Account.I.displayName.isEmpty) {
        setState(() => askName = true);
        return;
      }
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
          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(28)),
          title: const Text('کدام گیاه‌ها بمانند؟', style: T.headline),
          content: Text(
            'روی حسابت ${fa(remote.plantsCount)} گیاه ذخیره شده و روی این گوشی ${fa(local)} گیاه. '
            'یکی رو انتخاب کن؛ اون یکی جایگزین می‌شه.',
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

  Future<void> _saveName() async {
    final n = _name.text.trim();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (n.isNotEmpty) await Account.I.setDisplayName(n);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      showToast(context, n.isEmpty ? 'وارد شدی' : 'خوش اومدی $n!');
    } on AccountError catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _back() {
    if (askName) {
      Navigator.of(context).pop(true);
    } else if (codeSent) {
      setState(() {
        codeSent = false;
        _code.clear();
        error = null;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final codeLen = toLatin(_code.text).trim().length;
    final List<Widget> body;
    final Widget cta;
    if (askName) {
      body = [
        const KTitle('چی صدات کنیم؟', subtitle: 'تو جامعه با این اسم دیده می‌شی. بعداً هم می‌شه عوضش کرد.'),
        const SizedBox(height: 20),
        KField(label: 'اسم نمایشی', hint: 'مثلاً سارا', controller: _name, maxLength: 20, autofocus: true, helper: '۲ تا ۲۰ حرف · بدون شماره و لینک', error: error, onChanged: (_) => setState(() {})),
      ];
      cta = Column(children: [
        KButton('تموم شد', _name.text.trim().length >= 2 ? _saveName : null, loading: busy),
        const SizedBox(height: 8),
        KButton('بعداً', () => Navigator.of(context).pop(true), variant: KVariant.ghost, size: KSize.lg),
      ]);
    } else if (codeSent) {
      body = [
        const KTitle('کد ۵ رقمی رو بنویس'),
        const SizedBox(height: 6),
        Row(children: [
          Flexible(child: Text('فرستادیم به ${toFa(_cleanPhone)}', style: KT.s.copyWith(color: K.mutedFg))),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => setState(() {
              codeSent = false;
              _code.clear();
              error = null;
            }),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Ph.pencilSimple, size: 14, color: K.leaf),
              const SizedBox(width: 4),
              Text('ویرایش', style: KT.sb.copyWith(color: K.leaf)),
            ]),
          ),
        ]),
        const SizedBox(height: 22),
        _OtpBoxes(
          controller: _code,
          focus: _codeFocus,
          error: error != null,
          onChanged: (_) {
            setState(() => error = null);
            if (toLatin(_code.text).trim().length == 5 && !busy) _verify();
          },
        ),
        const SizedBox(height: 12),
        if (error != null)
          Row(children: [
            const Icon(Ph.warningCircle, size: 16, color: K.clay),
            const SizedBox(width: 6),
            Expanded(child: Text(error!, style: KT.sm.copyWith(color: K.clay))),
          ])
        else
          GestureDetector(
            onTap: busy ? null : _send,
            child: Row(children: [
              const Icon(Ph.arrowCounterClockwise, size: 16, color: K.mutedFg),
              const SizedBox(width: 6),
              Text('کد نیومد؟ دوباره بفرست', style: KT.s.copyWith(color: K.mutedFg)),
            ]),
          ),
      ];
      cta = error != null
          ? KButton('کد جدید بفرست', busy ? null : _send, variant: KVariant.outline, icon: Ph.arrowCounterClockwise)
          : KButton('تأیید', codeLen == 5 ? _verify : null, loading: busy);
    } else {
      body = [
        const KGlyph(Ph.deviceMobile, tone: Tone.leaf, size: 56),
        const SizedBox(height: 16),
        const KTitle('شماره موبایلت چنده؟', subtitle: 'باغچه‌ت روی همه‌ی گوشی‌هات ذخیره می‌شه و می‌تونی از جامعه سؤال بپرسی.'),
        const SizedBox(height: 22),
        Directionality(
          textDirection: TextDirection.ltr,
          child: KField(
            label: 'شماره‌ی موبایل',
            hint: '۰۹۱۲ ۰۰۰ ۰۰۰۰',
            controller: _phone,
            keyboard: TextInputType.phone,
            maxLength: 14,
            autofocus: true,
            helper: 'کد تأیید با پیامک می‌آد.',
            error: error,
            onChanged: (_) => setState(() => error = null),
          ),
        ),
        const SizedBox(height: 14),
        KNote(
          'شماره‌ت هیچ‌جا نمایش داده نمی‌شه و فقط برای ورود و پشتیبان استفاده می‌شه. بدون ورود هم همه‌ی امکانات روی همین گوشی کار می‌کنه.',
          icon: Ph.cloudCheck,
          action: privacyPolicyUrl.isNotEmpty ? 'حریم خصوصی' : null,
          onAction: privacyPolicyUrl.isNotEmpty ? () => openUrl(privacyPolicyUrl) : null,
        ),
      ];
      cta = KButton('ارسال کد', _phoneOk ? _send : null, loading: busy);
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: K.bg,
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: KHeader(onBack: _back)),
            Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), children: body)),
            Padding(padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + (bottom > 0 ? bottom : 12)), child: cta),
          ]),
        ),
      ),
    );
  }
}

/// پنج خانه‌ی کد (ورودی واقعی یک فیلد پنهان است تا پر کردن خودکار پیامک کار کند)
class _OtpBoxes extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final bool error;
  final ValueChanged<String> onChanged;
  const _OtpBoxes({required this.controller, required this.focus, required this.error, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final text = toFa(toLatin(controller.text).trim());
    return GestureDetector(
      onTap: () => focus.requestFocus(),
      child: Stack(children: [
        Opacity(
          opacity: 0,
          child: TextField(
            controller: controller,
            focusNode: focus,
            autofocus: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            maxLength: 5,
            onChanged: onChanged,
          ),
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 5; i++)
              Container(
                width: 56,
                height: 64,
                margin: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: K.card,
                  shape: kShape(16, side: error ? K.clayAccent : (i == text.length ? K.ring : K.border), width: (error || i == text.length) ? 2 : 1),
                ),
                child: Text(i < text.length ? text[i] : '', style: KT.h2),
              ),
          ]),
        ),
      ]),
    );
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
        final a = Account.I;
        final last = a.lastBackupAt;
        return KPage(
          title: 'حساب کاربری',
          children: [
            KCard(
              color: K.primary,
              border: null,
              child: Row(children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(color: K.leafBright, shape: kShape(18)),
                  child: Text(a.displayName.isEmpty ? '؟' : a.displayName.characters.first, style: KT.h2.copyWith(color: K.night)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(a.displayName.isEmpty ? 'بدون اسم' : a.displayName, style: KT.pb.copyWith(color: K.onPrimary)),
                    Text('${toFa(a.phone)} · ${fa(App.I.myPlants.length)} گیاه', style: KT.x.copyWith(color: K.onPrimary.withOpacity(0.72))),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            KGroup(title: 'پشتیبان', rows: [
              KRow(
                title: 'آخرین پشتیبان',
                leading: const KGlyph(Ph.cloudCheck, tone: Tone.water, size: 36),
                value: a.syncing ? 'در حال ذخیره…' : (last == 0 ? 'هنوز نه' : relativeDayFa(last)),
              ),
            ]),
            const SizedBox(height: 12),
            KButton('همین الان پشتیبان بگیر', a.syncing
                ? null
                : () async {
                    try {
                      await a.backupNow();
                      if (context.mounted) showToast(context, 'پشتیبان ذخیره شد');
                    } on AccountError catch (e) {
                      if (context.mounted) showToast(context, e.message);
                    }
                  }, variant: KVariant.secondary, icon: Ph.cloudArrowUp),
            const SizedBox(height: 20),
            KGroup(rows: [
              KRow(
                title: 'خروج از حساب',
                leading: const KGlyph(Ph.signIn, tone: Tone.neutral, size: 36),
                onTap: () async {
                  final ok = await confirmDialog(context, 'خروج از حساب؟', 'گیاه‌ها روی همین گوشی می‌مونن، ولی دیگه ازشون پشتیبان گرفته نمی‌شه.', 'خروج');
                  if (!ok) return;
                  await a.signOut();
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
              KRow(
                title: 'حذف حساب',
                titleColor: K.clay,
                leading: const KGlyph(Ph.x, tone: Tone.clay, size: 36),
                onTap: () async {
                  final ok = await confirmDialog(context, 'حذف حساب؟',
                      'حسابت و نسخه‌ی پشتیبانش برای همیشه از سرور پاک می‌شه. گیاه‌های روی همین گوشی می‌مونن.', 'حذف حساب',
                      destructive: true);
                  if (!ok) return;
                  try {
                    await a.deleteAccount();
                    if (context.mounted) Navigator.of(context).pop();
                  } on AccountError catch (e) {
                    if (context.mounted) showToast(context, e.message);
                  }
                },
              ),
            ]),
          ],
        );
      },
    );
  }
}
