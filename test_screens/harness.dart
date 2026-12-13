import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goldoon/account.dart';
import 'package:goldoon/community.dart';
import 'package:goldoon/data/app.dart';
import 'package:goldoon/data/db.dart';
import 'package:goldoon/data/extras.dart';
import 'package:goldoon/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ابزار عکس‌برداری از صفحه‌ها در CI: فونت‌ها را واقعاً بار می‌کند، داده‌ی نمونه می‌سازد
/// و هر صفحه را در اندازه‌ی آیفون ۳۹۰×۸۴۴ رندر می‌کند.
Future<void> loadFonts() async {
  final vaz = FontLoader('Vazirmatn');
  for (final w in ['extralight', 'light', 'regular', 'medium', 'semibold', 'bold', 'extrabold', 'black']) {
    vaz.addFont(rootBundle.load('assets/fonts/vazirmatn_$w.ttf'));
  }
  await vaz.load();
  await (FontLoader('Iconoir')..addFont(rootBundle.load('assets/fonts/iconoir.ttf'))).load();
  await (FontLoader('Phosphor')..addFont(rootBundle.load('assets/fonts/phosphor_regular.ttf'))).load();
  await (FontLoader('PhosphorFill')..addFont(rootBundle.load('assets/fonts/phosphor_fill.ttf'))).load();
}

const _day = 24 * 60 * 60 * 1000;

Future<void> setupApp({bool empty = false, Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues({'onboarded': true, 'ask_soil': false, 'acc_name': 'سارا', ...prefs});
  final sp = await SharedPreferences.getInstance();
  final app = App.I;
  app.prefs = Prefs(sp);
  app.extras = Extras(sp);
  await app.plants.load();
  await app.diseases.load();
  await Account.I.init(sp);
  await Community.I.init(sp);
  final now = DateTime.now().millisecondsSinceEpoch;
  app.myPlants = empty
      ? const []
      : [
          MyPlant(id: 1, speciesId: 'monstera-deliciosa', nickname: 'مونسترا', room: 'نشیمن', createdAt: now - 90 * _day, waterEveryDays: 7, lastWateredAt: now - 8 * _day, lastLux: 12400),
          MyPlant(id: 2, speciesId: 'ficus-lyrata', nickname: 'فیکوس لیراتا', room: 'نشیمن', createdAt: now - 60 * _day, waterEveryDays: 10, lastWateredAt: now - 6 * _day, lastLux: 900),
          MyPlant(id: 3, speciesId: 'epipremnum-aureum', nickname: 'پوتوس طلایی', room: 'نشیمن', createdAt: now - 40 * _day, waterEveryDays: 7, lastWateredAt: now - 1000),
          MyPlant(id: 4, speciesId: 'dracaena-trifasciata', nickname: 'سانسوریا', room: 'اتاق خواب', createdAt: now - 30 * _day, waterEveryDays: 14, lastWateredAt: now - 3 * _day),
          MyPlant(id: 5, speciesId: 'crassula-ovata', nickname: 'کراسولا', room: 'اتاق خواب', createdAt: now - 20 * _day, waterEveryDays: 12, lastWateredAt: now - 11 * _day),
        ];
}

/// رندر یک صفحه و ذخیره‌ی تصویرش در goldens/<name>.png
Future<void> shoot(WidgetTester tester, String name, Widget screen) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    locale: const Locale('fa'),
    builder: (c, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
    home: screen,
  ));
  // ignore: avoid_print
  print('[$name] pumped');
  await tester.pump(const Duration(milliseconds: 100));
  // عکس‌ها را واقعاً decode کن
  await tester.runAsync(() async {
    final futures = <Future<void>>[];
    for (final e in find.byType(Image).evaluate()) {
      final img = e.widget as Image;
      futures.add(precacheImage(img.image, e).timeout(const Duration(seconds: 4), onTimeout: () {}).catchError((_) {}));
    }
    await Future.wait(futures).timeout(const Duration(seconds: 10), onTimeout: () => []);
  });
  // ignore: avoid_print
  print('[$name] images');
  // SVGها از asset به‌صورت ناهمگام بار می‌شوند
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  // ignore: avoid_print
  print('[$name] capture');
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}
