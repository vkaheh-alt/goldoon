import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../account.dart';
import '../config.dart';
import '../data/app.dart';
import '../health.dart';
import '../routes.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool notifOk = true;

  @override
  void initState() {
    super.initState();
    Permission.notification.status.then((s) {
      if (mounted) setState(() => notifOk = s.isGranted);
    });
  }

  Future<void> _editKey({
    required String title,
    required String help,
    required String url,
    required String current,
    required void Function(String) save,
  }) async {
    final g = G.of(context);
    final c = TextEditingController(text: current);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: g.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: Text(title, style: T.headline),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(help, style: T.footnote.copyWith(color: g.muted)),
            TextButton(
              onPressed: () => openUrl(url),
              child: Text('باز کردن ${Uri.parse(url).host}', style: T.footnote.copyWith(color: g.tint, fontWeight: FontWeight.w700)),
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(
                controller: c,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: 'API key',
                  filled: true,
                  fillColor: g.fill,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: Text('انصراف', style: TextStyle(color: g.ink))),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('ذخیره')),
          ],
        ),
      ),
    );
    if (ok == true) {
      save(c.text);
      App.I.touch();
      if (mounted) setState(() {});
    }
  }

  Future<void> _editPlantNetKey() => _editKey(
        title: 'کلید Pl@ntNet',
        help: 'برای تست، شناسایی واقعی با سرویس علمی Pl@ntNet انجام می‌شه (رایگان، ۵۰۰ شناسایی در روز). '
            'در سایت my.plantnet.org ثبت‌نام کن و کلید API رو این‌جا بذار.',
        url: 'https://my.plantnet.org/',
        current: App.I.prefs.plantNetKey,
        save: (v) => App.I.prefs.plantNetKey = v,
      );

  Future<void> _editPlantIdKey() => _editKey(
        title: 'کلید Plant.id',
        help: 'تشخیص بیماری از روی عکس با سرویس Plant.id انجام می‌شه. در admin.kindwise.com ثبت‌نام کن '
            '(چند تشخیص اول رایگانه، بعد هر تشخیص حدود ۰٫۰۵ یورو) و کلید API رو این‌جا بذار. '
            'بدون کلید، تشخیص با سؤال‌ها همچنان کار می‌کنه.',
        url: 'https://admin.kindwise.com/',
        current: App.I.prefs.plantIdKey,
        save: (v) => App.I.prefs.plantIdKey = v,
      );

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final prefs = App.I.prefs;
    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(backgroundColor: g.ground, title: const Text('تنظیمات', style: T.headline)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        GroupedSection(rows: [
          ListRow(
            title: Account.I.signedIn ? 'حساب کاربری' : 'ورود / ثبت‌نام',
            subtitle: !Account.I.available
                ? 'به‌زودی'
                : Account.I.signedIn
                    ? toFa(Account.I.phone)
                    : 'پشتیبان گیاه‌ها روی حسابت؛ روی گوشی جدید هم برمی‌گردند',
            leading: const RowIcon(Icons.account_circle_outlined, Color(0xFF3CF58C)),
            value: Account.I.signedIn ? 'پشتیبان روشن' : null,
            valueColor: g.tint,
            onTap: !Account.I.available
                ? null
                : () async {
                    if (Account.I.signedIn) {
                      await openAccount(context);
                    } else {
                      await openLogin(context);
                    }
                    if (mounted) setState(() {});
                  },
          ),
        ]),
        const SizedBox(height: 22),
        GroupedSection(rows: [
          ListRow(
            title: 'اعلان یادآور',
            subtitle: notifOk ? null : 'خاموشه؛ بدون اجازه‌ی اعلان، یادآور آب نمیاد',
            leading: const RowIcon(Icons.notifications_rounded, Color(0xFFFF3B30)),
            value: notifOk ? 'روشن' : 'روشن کن',
            valueColor: notifOk ? null : g.dangerFg,
            onTap: () async {
              final s = await Permission.notification.request();
              if (!s.isGranted) await openAppSettings();
              final now = await Permission.notification.status;
              if (mounted) setState(() => notifOk = now.isGranted);
            },
          ),
          ListRow(
            title: 'ساعت اعلان',
            subtitle: 'روزی یک بار، فقط روزهایی که گیاهی نوبتشه',
            leading: const RowIcon(Icons.schedule_rounded, Color(0xFF5E5CE6)),
            value: toFa('${prefs.reminderHour}:${prefs.reminderMinute.toString().padLeft(2, '0')}'),
            onTap: () async {
              final t = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: prefs.reminderHour, minute: prefs.reminderMinute),
              );
              if (t == null) return;
              prefs.reminderHour = t.hour;
              prefs.reminderMinute = t.minute;
              await App.I.scheduleReminders();
              if (mounted) setState(() {});
            },
          ),
          ListRow(
            title: 'اول خاک رو بپرس',
            subtitle: prefs.askSoil ? 'قبل از آب دادن خاک رو چک می‌کنی و فاصله‌ی آب یاد گرفته می‌شه' : 'خاموش: مثل قبل، مستقیم «آب دادم»',
            leading: const RowIcon(Icons.touch_app_rounded, Color(0xFF3CF58C)),
            trailing: Switch(
              value: prefs.askSoil,
              onChanged: (v) async {
                setState(() => prefs.askSoil = v);
                App.I.touch();
                await App.I.scheduleReminders();
              },
            ),
          ),
          ListRow(
            title: 'نکته‌های فصل',
            subtitle: 'کارت روی صفحه‌ی امروز، فقط وقتی به گیاه‌هات ربط داره',
            leading: const RowIcon(Icons.wb_twilight_rounded, Color(0xFFFFB547)),
            trailing: Switch(
              value: prefs.seasonTips,
              onChanged: (v) {
                setState(() => prefs.seasonTips = v);
                App.I.touch();
              },
            ),
          ),
          ListRow(
            title: 'گربه یا سگ دارم',
            leading: const RowIcon(Icons.pets_rounded, Color(0xFF8E8E93)),
            trailing: Switch(
              value: prefs.hasPets,
              onChanged: (v) => setState(() => prefs.hasPets = v),
            ),
          ),
        ]),
        const SizedBox(height: 22),
        GroupedSection(rows: [
          ListRow(
            title: 'شناسایی گیاه',
            subtitle: App.I.identifier.isDemo ? 'حالت نمایشی؛ نتیجه‌ها تصادفی‌اند' : 'Pl@ntNet',
            leading: const RowIcon(Icons.center_focus_weak_rounded, Color(0xFF34C759)),
            value: App.I.identifier.isDemo ? 'کلید بذار' : 'فعال',
            valueColor: App.I.identifier.isDemo ? g.warnFg : g.tint,
            onTap: _editPlantNetKey,
          ),
          ListRow(
            title: 'سرویس تشخیص از روی عکس',
            subtitle: HealthService.available ? 'Plant.id' : 'بدون آن، تشخیص با سؤال کار می‌کند',
            leading: const RowIcon(Icons.healing_rounded, Color(0xFFFF9F0A)),
            value: HealthService.available ? 'فعال' : 'کلید بذار',
            valueColor: HealthService.available ? g.tint : g.warnFg,
            onTap: _editPlantIdKey,
          ),
          ListRow(
            title: 'کالیبره کردن لوکس‌متر',
            leading: const RowIcon(Icons.tune_rounded, Color(0xFFFF9F0A)),
            value: 'ضریب ${faFactor(prefs.calibration)}',
            onTap: () => openCalibration(context).then((_) => setState(() {})),
          ),
          ListRow(
            title: 'اشتراک گلدون',
            leading: const RowIcon(Icons.workspace_premium_rounded, Color(0xFF34C759)),
            value: prefs.subscribed ? 'فعال' : 'رایگان',
            onTap: () => openPaywall(context, 'settings'),
          ),
        ]),
        const SizedBox(height: 22),
        GroupedSection(dividerInset: 16, rows: [
          ListRow(title: 'منابع اطلاعات گیاهان', subtitle: 'ترویج دانشگاه مینه‌سوتا، NC State، ASPCA، باغ گل رضوان', onTap: () => openUrl('https://extension.umn.edu/houseplants')),
          ListRow(title: 'عکس‌ها', subtitle: 'ویکی‌مدیا کامنز (CC BY / CC BY-SA / CC0)؛ نام عکاس در صفحه‌ی هر گیاه'),
          const ListRow(title: 'فونت', subtitle: 'وزیرمتن — SIL Open Font License'),
        ]),
        const SizedBox(height: 16),
        Text('گلدون · نسخه‌ی ${toFa(appVersion)}', style: T.caption.copyWith(color: g.muted), textAlign: TextAlign.center),
      ]),
    );
  }
}
