// Screenshots of the main screens for design reviews (v2 redesign, design/DESIGN.md v2 section 10).
// Not a functional test: it only opens screens against a running backend and saves PNGs.
// Run in Chrome (backend on a DB copy, chromedriver on port 4444):
//   flutter drive --driver=test_driver/screenshot_driver.dart --target=integration_test/screenshots_test.dart
//     -d web-server --browser-name=chrome --headless --browser-dimension=412,915
//     --dart-define=API_BASE_URL=http://127.0.0.1:8001
// PNGs go to build/screenshots/ (or the folder in the SHOTS_DIR environment variable).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pole_position/main.dart';
import 'package:pole_position/widgets/avatars.dart';
import 'package:pole_position/screens/analytics/compare_screen.dart';
import 'package:pole_position/screens/analytics/driver_details_screen.dart';
import 'package:pole_position/screens/analytics/standings_screen.dart';
import 'package:pole_position/screens/analytics/team_details_screen.dart';
import 'package:pole_position/screens/races/race_detail_screen.dart';
import 'package:pole_position/screens/predictions/podium_screen.dart';
import 'package:pole_position/screens/predictions/qualifying_screen.dart';
import 'package:pole_position/screens/predictions/race_winner_screen.dart';
import 'package:pole_position/widgets/broadcast.dart';
import 'package:pole_position/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

late IntegrationTestWidgetsFlutterBinding binding;

/// Waits for network responses and the skeleton views to go away.
Future<void> settle(WidgetTester tester) async {
  var quiet = 0; // frames in a row without a skeleton (cards load one after another)
  for (var i = 0; i < 150 && quiet < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    quiet = find.byType(LoadingView).evaluate().isEmpty ? quiet + 1 : 0;
  }
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 600)); // fonts
}

Future<void> shot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await binding.takeScreenshot(name);
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await settle(tester);
}

/// Profile opens from the avatar button at the top of Home (no Profile tab since redesign v2).
Future<void> openProfile(WidgetTester tester) async {
  await openTab(tester, 'Home');
  final button = find.byTooltip('Profile');
  if (button.hitTestable().evaluate().isEmpty) {
    await tester.scrollUntilVisible(button, -300, scrollable: pageList); // Home may be scrolled down
  }
  await tester.tap(button);
  await settle(tester);
}

/// Pushes [page] on the current tab's navigator.
Future<void> open(WidgetTester tester, Widget page) async {
  final context = tester.element(find.byType(PageScaffold).hitTestable().first);
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  await settle(tester);
}

Future<void> back(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Back').hitTestable().first);
  await settle(tester);
}

Finder get pageList =>
    find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).hitTestable().first;

Future<void> scrollDown(WidgetTester tester, double dy) async {
  await tester.drag(pageList, Offset(0, -dy));
  await settle(tester);
}

void main() {
  binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('screenshots', (tester) async {
    SharedPreferences.setMockInitialValues({'favourite_driver': 'ANT'});
    await AvatarImages.load(); // driver photos / team logos in assets/, if any (main() does this in the app)
    await tester.pumpWidget(const PolePositionApp());
    await settle(tester);
    await shot(tester, '01_home');
    await scrollDown(tester, 520);
    await shot(tester, '02_home_scrolled');
    await scrollDown(tester, 600);
    await shot(tester, '02b_home_bottom');
    await tester.tap(find.text('What is a Grand Prix weekend?'));
    await tester.pumpAndSettle();
    await shot(tester, '02c_new_to_f1_sheet');
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    await openTab(tester, 'Races');
    await shot(tester, '02d_races_calendar');
    await open(tester, const RaceDetailScreen());
    await shot(tester, '02e_race_result');
    await tester.tap(find.text('Qualifying'));
    await settle(tester);
    await shot(tester, '02f_race_qualifying');
    await tester.tap(find.text('Analysis'));
    await settle(tester);
    await shot(tester, '02g_race_analysis');
    await scrollDown(tester, 600);
    await shot(tester, '02h_race_start_finish');
    await back(tester);

    await openTab(tester, 'Predict');
    await shot(tester, '03_predictions_hub');
    await scrollDown(tester, 650);
    await shot(tester, '03b_hub_podium_why');
    await scrollDown(tester, 650);
    await shot(tester, '03c_hub_track_record');
    await tester.drag(pageList, const Offset(0, 3000)); // back to the top
    await settle(tester);
    await open(tester, const RaceWinnerScreen());
    await shot(tester, '04_race_winner');
    await back(tester);
    await open(tester, const PodiumScreen());
    await shot(tester, '05_podium');
    await back(tester);
    await open(tester, const QualifyingScreen());
    await shot(tester, '06_qualifying_pole');
    await back(tester);

    await openTab(tester, 'Drivers');
    await shot(tester, '07_drivers_teams');
    await tester.tap(find.text('Teams'));
    await settle(tester);
    await shot(tester, '07b_teams_list');
    await tester.tap(find.descendant(of: find.byType(PageScaffold), matching: find.text('Drivers')).hitTestable().first);
    await settle(tester);
    await open(tester, const StandingsScreen());
    await shot(tester, '08_standings');
    await back(tester);
    await open(tester, const DriverDetailsScreen(code: 'ANT'));
    await shot(tester, '09_driver');
    await tester.tap(find.byType(HelpIcon).hitTestable().first);
    await tester.pumpAndSettle();
    await shot(tester, '10_help_sheet');
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    await scrollDown(tester, 420);
    await shot(tester, '11_driver_chart');
    await tester.tap(find.text('Show details'));
    await settle(tester);
    await scrollDown(tester, 500);
    await shot(tester, '11b_driver_details');
    await back(tester);
    await open(tester, const TeamDetailsScreen(team: 'Mercedes'));
    await shot(tester, '11c_team');
    await scrollDown(tester, 500);
    await shot(tester, '11d_team_scrolled');
    await back(tester);
    await open(tester, const CompareScreen(season: 2026));
    await shot(tester, '11e_compare');
    await scrollDown(tester, 450);
    await shot(tester, '11f_compare_scrolled');
    await back(tester);

    await openTab(tester, 'Fantasy');
    await shot(tester, '12_fantasy');
    await openProfile(tester);
    await shot(tester, '13_profile');
    await scrollDown(tester, 600);
    await shot(tester, '13b_profile_settings');
    await scrollDown(tester, 600);
    await shot(tester, '13c_profile_learn');
    await tester.tap(find.text('GLOSSARY'));
    await settle(tester);
    await shot(tester, '13d_glossary');
    await back(tester);
    // First-launch introduction, reopened from Profile.
    await tester.scrollUntilVisible(find.text('SHOW THE INTRODUCTION AGAIN'), 200, scrollable: pageList);
    await tester.tap(find.text('SHOW THE INTRODUCTION AGAIN'));
    await settle(tester);
    await shot(tester, '14a_intro_level');
    await tester.tap(find.text('Next'));
    await settle(tester);
    await shot(tester, '14b_intro_favourites');
    await tester.tap(find.text('Next'));
    await settle(tester);
    await shot(tester, '14c_intro_predictions');
    await tester.tap(find.text('Start'));
    await settle(tester);

    // Light theme: Profile -> Appearance -> Light, then the main screens again.
    await tester.scrollUntilVisible(find.byTooltip('Change Appearance'), 200, scrollable: pageList);
    Scrollable.ensureVisible(tester.element(find.byTooltip('Change Appearance')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Change Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light').last);
    await settle(tester);
    await shot(tester, 'L01_profile');
    await tester.drag(pageList, const Offset(0, 3000)); // Profile top
    await settle(tester);
    await shot(tester, 'L01a_profile_top');
    await tester.scrollUntilVisible(find.text('SHOW THE INTRODUCTION AGAIN'), 200, scrollable: pageList);
    await tester.tap(find.text('SHOW THE INTRODUCTION AGAIN'));
    await settle(tester);
    await tester.tap(find.text('Next'));
    await settle(tester);
    await shot(tester, 'L01b_intro_favourites');
    await tester.tap(find.text('Skip'));
    await settle(tester);
    await tester.drag(pageList, const Offset(0, 3000));
    await settle(tester);
    await back(tester);
    await tester.drag(pageList, const Offset(0, 3000)); // Home back to the top
    await settle(tester);
    await shot(tester, 'L02_home');
    await scrollDown(tester, 520);
    await shot(tester, 'L03_home_scrolled');
    await openTab(tester, 'Races');
    await shot(tester, 'L04_races');
    await open(tester, const RaceDetailScreen());
    await shot(tester, 'L05_race_result');
    await tester.tap(find.text('Analysis'));
    await settle(tester);
    await shot(tester, 'L06_race_analysis');
    await back(tester);
    await openTab(tester, 'Predict');
    await shot(tester, 'L07a_predictions_hub');
    await scrollDown(tester, 650);
    await shot(tester, 'L07b_hub_podium_why');
    await tester.drag(pageList, const Offset(0, 3000));
    await settle(tester);
    await open(tester, const RaceWinnerScreen());
    await shot(tester, 'L07_race_winner');
    await back(tester);
    await open(tester, const PodiumScreen());
    await shot(tester, 'L08_podium');
    await back(tester);
    await openTab(tester, 'Drivers');
    await shot(tester, 'L09_drivers_teams');
    await open(tester, const DriverDetailsScreen(code: 'ANT'));
    await scrollDown(tester, 420);
    await shot(tester, 'L09b_driver_chart');
    await back(tester);
    await open(tester, const CompareScreen(season: 2026));
    await shot(tester, 'L09c_compare');
    await back(tester);
    await openTab(tester, 'Fantasy');
    await shot(tester, 'L10_fantasy');
  });
}
