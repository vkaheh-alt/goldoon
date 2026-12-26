import 'package:flutter/material.dart';

import 'screens/account.dart';
import 'screens/add_plant.dart';
import 'screens/advisor.dart';
import 'screens/calibration.dart';
import 'screens/community.dart';
import 'screens/care_more.dart';
import 'screens/diagnose.dart';
import 'screens/doctor.dart';
import 'screens/finder.dart';
import 'screens/lux.dart';
import 'screens/my_plant.dart';
import 'screens/paywall.dart';
import 'screens/problem.dart';
import 'screens/scan.dart';
import 'screens/settings.dart';
import 'screens/species.dart';
import 'screens/zone.dart';

/// مسیرهای اپ (Navigator ساده؛ بدون وابستگی اضافه)
Future<T?> _go<T>(BuildContext c, Widget page) => Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => page));

Future<void> openSpecies(BuildContext c, String id) => _go(c, SpeciesScreen(id: id));
Future<void> openMyPlant(BuildContext c, int id) => _go(c, MyPlantScreen(id: id));
Future<void> openAddPlant(BuildContext c, String speciesId) => _go(c, AddPlantScreen(speciesId: speciesId));
Future<void> openLux(BuildContext c, {int? plantId, String? speciesId}) =>
    _go(c, LuxScreen(fromTab: false, active: true, plantId: plantId, speciesId: speciesId));
Future<void> openScan(BuildContext c) => _go(c, const ScanScreen());
Future<void> openFinder(BuildContext c) => _go(c, const FinderScreen());
Future<void> openSettings(BuildContext c) => _go(c, const SettingsScreen());
Future<void> openCalibration(BuildContext c) => _go(c, const CalibrationScreen());
Future<void> openZone(BuildContext c) => _go(c, const ZoneScreen());
Future<void> openPaywall(BuildContext c, String reason) => _go(c, PaywallScreen(reason: reason));
Future<void> openDoctor(BuildContext c, {String? speciesId, int? myPlantId}) =>
    _go(c, DoctorScreen(speciesId: speciesId, myPlantId: myPlantId));
Future<void> openDiagnose(BuildContext c, {String? speciesId, int? myPlantId}) =>
    _go(c, DiagnoseScreen(speciesId: speciesId, myPlantId: myPlantId));
Future<void> openProblem(BuildContext c, String id) => _go(c, ProblemScreen(id: id));
Future<void> openProblems(BuildContext c) => _go(c, const ProblemsScreen());
Future<bool?> openLogin(BuildContext c) => _go<bool>(c, const LoginScreen());
Future<void> openAccount(BuildContext c) => _go(c, const AccountScreen());

Future<void> openAdvisor(BuildContext c) => _go(c, const AdvisorScreen());
Future<void> openSurvive(BuildContext c, String speciesId) => _go(c, SurviveScreen(speciesId: speciesId));
Future<void> openWishlist(BuildContext c) => _go(c, const WishlistScreen());
Future<void> openTrip(BuildContext c) => _go(c, const TripScreen());
Future<void> openPropagate(BuildContext c, String speciesId, {String? parentName}) =>
    _go(c, PropagateScreen(speciesId: speciesId, parentName: parentName));
Future<void> openAsk(BuildContext c, {int? myPlantId}) => _go(c, AskScreen(myPlantId: myPlantId));

// پرسش و پاسخ
Future<void> openAskCommunity(BuildContext c, {int? myPlantId, String? speciesId, String? diagnosis, String? text, String? photoPath}) =>
    _go(c, AskCommunityScreen(myPlantId: myPlantId, speciesId: speciesId, diagnosis: diagnosis, text: text, photoPath: photoPath));
Future<void> openQuestion(BuildContext c, String id) => _go(c, QuestionScreen(id: id));
Future<void> openFaq(BuildContext c, String id) => _go(c, FaqScreen(id: id));
