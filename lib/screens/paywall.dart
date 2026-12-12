import 'package:flutter/material.dart';

import '../config.dart';
import '../data/app.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../ui/kit.dart';
import '../ui/visuals.dart';
import '../util/fa.dart';
import '../ui/ph.dart';

/// سقف رایگان / اشتراک. پرداخت درون‌برنامه‌ای کافه‌بازار هنوز وصل نشده.
class PaywallScreen extends StatelessWidget {
  final String reason;
  const PaywallScreen({super.key, required this.reason});

  @override
  Widget build(BuildContext context) {
    final title = switch (reason) {
      'scan' => 'شناسایی‌های امروزت تموم شد',
      'plants' => 'به سقف ${fa(freeMaxPlants)} گیاه رسیدی',
      'doctor' => 'سؤال‌های رایگان امروز تموم شد',
      _ => 'اشتراک بَرگا',
    };
    final sub = switch (reason) {
      'scan' => 'فردا دوباره ${fa(freeDailyScans)} تا داری، یا با اشتراک بَرگا بدون محدودیت ادامه بده.',
      'doctor' => 'فردا دوباره ${fa(freeDailyQuestions)} سؤال داری، یا با اشتراک بَرگا بیشتر بپرس.',
      'plants' => 'با اشتراک بَرگا هر تعداد گیاه که بخوای اضافه کن.',
      _ => 'شناسایی و گیاه‌پزشک بدون سقف روزانه.',
    };
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: K.night,
        body: Column(children: [
          Expanded(
            child: ListView(padding: EdgeInsets.fromLTRB(24, top + 8, 24, 16), children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: KTap(
                  label: 'بستن',
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
                    child: const Icon(Ph.x, color: K.onPrimary, size: 20),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: SizedBox(
                  width: 260,
                  height: 220,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Positioned.fill(
                      child: Container(
                        decoration: ShapeDecoration(color: K.leafBright, shape: kShape(40)),
                        clipBehavior: Clip.antiAlias,
                        padding: const EdgeInsets.only(top: 20),
                        child: const PlantFigure('ficus-lyrata', shadow: false),
                      ),
                    ),
                    PositionedDirectional(
                      start: -14,
                      top: -12,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: ShapeDecoration(color: const Color(0xFFE8B04A), shape: kShape(16)),
                        child: const Icon(Ph.crownSimpleFill, color: K.night, size: 26),
                      ),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 24),
              Text(reason == 'settings' ? 'بَرگا پلاس' : title, style: KT.display.copyWith(fontSize: reason == 'settings' ? 34 : 26, color: K.onPrimary, height: 1.35)),
              const SizedBox(height: 4),
              Text(reason == 'settings' ? 'برای وقتی که باغچه‌ت بزرگ‌تر شد.' : sub, style: KT.p.copyWith(color: K.leafBright)),
              const SizedBox(height: 18),
              for (final t in ['شناسایی نامحدود', if (freeMaxPlants > 0) 'باغچه بدون سقف', 'گیاه‌پزشک بدون سقف روزانه', 'تشخیص بیماری با عکس', 'یادآور کوددهی و تعویض گلدان (به‌زودی)'])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    Container(width: 22, height: 22, decoration: ShapeDecoration(color: K.leafBright, shape: kShape(7)), child: const Icon(Ph.check, size: 14, color: K.night)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(t, style: KT.s.copyWith(color: K.onPrimary))),
                  ]),
                ),
            ]),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24, 8, 24, 12 + (bottom > 0 ? bottom : 12)),
            child: Column(children: [
              const KButton('خرید اشتراک (به‌زودی از کافه‌بازار)', null, variant: KVariant.light),
              // فقط برای تست تا وصل شدن پرداخت بازار
              TextButton(
                onPressed: () {
                  App.I.prefs.subscribed = true;
                  App.I.touch();
                  Navigator.of(context).pop();
                },
                child: Text('فعال‌سازی آزمایشی', style: KT.sm.copyWith(color: Colors.white54)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
