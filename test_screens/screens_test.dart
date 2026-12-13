import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goldoon/screens/home.dart';
import 'package:goldoon/screens/my_plants.dart';
import 'package:goldoon/screens/my_plant.dart';
import 'package:goldoon/screens/shell.dart';
import 'package:goldoon/screens/settings.dart';
import 'package:goldoon/screens/library.dart';
import 'package:goldoon/screens/species.dart';
import 'package:goldoon/screens/onboarding.dart';
import 'package:goldoon/screens/community.dart';
import 'package:goldoon/screens/advisor.dart';
import 'package:goldoon/screens/care_more.dart';
import 'package:goldoon/screens/account.dart';
import 'package:goldoon/screens/diagnose.dart';
import 'package:goldoon/screens/paywall.dart';
import 'package:goldoon/ui/art.dart';

import 'harness.dart';

/// صفحه + تب‌بار شناور، همان‌طور که در Shell دیده می‌شود
Widget tabbed(int i, Widget child) => Scaffold(
      body: Stack(children: [
        Positioned.fill(child: child),
        Positioned(left: 0, right: 0, bottom: 0, child: FloatingTabBar(index: i, dark: i == 3)),
      ]),
    );

void main() {
  setUpAll(loadFonts);

  final shots = <String, Widget Function()>{
    '03_today': () => tabbed(0, const HomeScreen()),
    '04_garden': () => tabbed(1, const MyPlantsScreen()),
    '05_plant': () => const MyPlantScreen(id: 1),
    '12_library': () => tabbed(2, const LibraryScreen()),
    '12_species': () => const SpeciesScreen(id: 'monstera-deliciosa'),
    '13_settings': () => const SettingsScreen(),
    '09_community': () => tabbed(4, const CommunityScreen()),
    '10_advisor': () => const AdvisorScreen(),
    '11_trip': () => const TripScreen(),
    '02_login': () => const LoginScreen(),
    '08_diagnose': () => const DiagnoseScreen(),
    '14_paywall': () => const PaywallScreen(reason: 'settings'),
    '01_onboarding': () => const OnboardingScreen(),
    '15_plus_done': () => const PlusActivatedScreen(),
    '16_error_offline': () => const ErrorScreen(),
    '16_error_general': () => const ErrorScreen(offline: false),
  };
  for (final e in shots.entries) {
    testWidgets(e.key, (t) async {
      // ignore: avoid_print
      print('[${e.key}] setup');
      await t.runAsync(() => setupApp().timeout(const Duration(seconds: 20)));
      await shoot(t, e.key, e.value());
    });
  }
  testWidgets('03_today_empty', (t) async {
    await t.runAsync(() => setupApp(empty: true).timeout(const Duration(seconds: 20)));
    await shoot(t, '03_today_empty', tabbed(0, const HomeScreen()));
  });
}
