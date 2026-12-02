import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/app.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await App.I.init();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF0B110E),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const GoldoonApp());
}

class GoldoonApp extends StatelessWidget {
  const GoldoonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'گلدون',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.dark,
      // کل اپ راست‌به‌چپ است، حتی اگر زبان گوشی انگلیسی باشد
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox()),
      home: App.I.prefs.onboarded ? const Shell() : const OnboardingScreen(),
    );
  }
}
