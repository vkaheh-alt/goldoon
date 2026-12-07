import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'config.dart';
import 'data/app.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await App.I.init();
  // مجوز منابع آزاد (در صفحه‌ی مجوزها دیده می‌شود)
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [('Iconoir', 'iconoir'), ('Phosphor Icons', 'phosphor'), ('Vazirmatn', 'vazirmatn')]) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/licenses/$file.txt'));
    }
  });
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFFF4F1EA),
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  runApp(const GoldoonApp());
}

class GoldoonApp extends StatelessWidget {
  const GoldoonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appNameFa,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.light,
      // کل اپ راست‌به‌چپ است، حتی اگر زبان گوشی انگلیسی باشد
      builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            // فاصله‌ی خط به‌طور مساوی بالا و پایین متن پخش شود تا متن داخل دکمه و بج وسط بنشیند
            child: DefaultTextHeightBehavior(
              textHeightBehavior: const TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even),
              child: child ?? const SizedBox(),
            ),
          ),
      home: App.I.prefs.onboarded ? const Shell() : const OnboardingScreen(),
    );
  }
}
