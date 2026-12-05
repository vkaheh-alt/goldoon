import 'package:flutter/material.dart';

import '../config.dart';
import '../data/app.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../ui/ph.dart';

/// سقف رایگان / اشتراک. پرداخت درون‌برنامه‌ای کافه‌بازار هنوز وصل نشده.
class PaywallScreen extends StatelessWidget {
  final String reason;
  const PaywallScreen({super.key, required this.reason});

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final title = switch (reason) {
      'scan' => 'شناسایی‌های امروزت تموم شد',
      'plants' => 'به سقف ${fa(freeMaxPlants)} گیاه رسیدی',
      'doctor' => 'سؤال‌های رایگان امروز تموم شد',
      _ => 'اشتراک گلدون',
    };
    final sub = switch (reason) {
      'scan' => 'فردا دوباره ${fa(freeDailyScans)} تا داری، یا با اشتراک گلدون بدون محدودیت ادامه بده.',
      'doctor' => 'فردا دوباره ${fa(freeDailyQuestions)} سؤال داری، یا با اشتراک گلدون بیشتر بپرس.',
      'plants' => 'با اشتراک گلدون هر تعداد گیاه که بخوای اضافه کن.',
      _ => 'شناسایی و گیاه‌پزشک بدون سقف روزانه.',
    };
    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(backgroundColor: g.ground),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(color: g.tint, shape: BoxShape.circle),
            child: Icon(Ph.leafFill, size: 40, color: g.dark ? Colors.black : Colors.white),
          ),
        ),
        const SizedBox(height: 16),
        Text(title, style: T.title2, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(sub, style: T.callout.copyWith(color: g.muted), textAlign: TextAlign.center),
        const SizedBox(height: 20),
        GroupedSection(dividerInset: 16, rows: [
          for (final t in ['شناسایی نامحدود', if (freeMaxPlants > 0) 'گیاه‌های من بدون سقف', 'گیاه‌پزشک بدون سقف روزانه', 'یادآور کوددهی و تعویض گلدان (به‌زودی)'])
            ListRow(title: t, leading: Icon(Ph.check, color: g.tint)),
        ]),
        const SizedBox(height: 20),
        PrimaryButton('خرید اشتراک (به‌زودی از کافه‌بازار)', null),
        const SizedBox(height: 8),
        // فقط برای تست تا وصل شدن پرداخت بازار
        TextButton(
          onPressed: () {
            App.I.prefs.subscribed = true;
            App.I.touch();
            Navigator.of(context).pop();
          },
          child: Text('فعال‌سازی آزمایشی', style: T.callout.copyWith(color: g.muted)),
        ),
      ]),
    );
  }
}
