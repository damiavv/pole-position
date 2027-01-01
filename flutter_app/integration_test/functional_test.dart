// Functional tests (Step 2, part 4): one test per row of the functional test
// case table (FT01, FT02, ...). Each test performs the user steps from the
// table in the real app, against the real backend, and checks the expected
// result. Expected values are read from the server, not typed in by hand.
//
// Run like app_test.dart (backend + chromedriver on port 4444):
//   flutter drive --driver=test_driver/integration_test.dart
//     --target=integration_test/functional_test.dart -d web-server
//     --browser-name=chrome --dart-define=API_BASE_URL=http://127.0.0.1:8001
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pole_position/main.dart';
import 'package:pole_position/services/api_client.dart';
import 'package:pole_position/widgets/avatars.dart';
import 'package:pole_position/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

final server = ApiClient();

Future<void> settle(WidgetTester tester, {Finder? until}) async {
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    final loading = find.byType(LoadingView).evaluate().isNotEmpty || find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
    final found = until == null || until.evaluate().isNotEmpty;
    if (!loading && found) break;
  }
  await tester.pumpAndSettle();
}

/// Starts the app. [fresh] clears saved settings first (a first-time user).
Future<void> startApp(WidgetTester tester, {bool fresh = true, ApiClient? api}) async {
  if (fresh) SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(PolePositionApp(key: UniqueKey(), api: api));
  await settle(tester, until: api == null ? find.byType(NavigationBar) : null);
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await settle(tester);
}

/// The what-if "Predict" button (the bottom navigation bar also has a "Predict" tab).
Finder get predictButton =>
    find.descendant(of: find.byWidgetPredicate((w) => w is ButtonStyleButton), matching: find.text('Predict'));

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

/// The page's main vertical list (not a sideways race carousel inside it).
Finder get pageList =>
    find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).hitTestable().first;

Future<void> tapText(WidgetTester tester, String text) async {
  // Scroll down step by step (cards below may still be loading) until the text can really be tapped.
  for (var i = 0; i < 40 && find.text(text).hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(pageList, const Offset(0, -200));
    await settle(tester);
  }
  await tester.tap(find.text(text).hitTestable().first);
  await settle(tester);
}

Future<void> scrollTo(WidgetTester tester, Finder f) =>
    tester.scrollUntilVisible(f, 300, scrollable: pageList);

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

Future<void> chooseSeason(WidgetTester tester, int season) async {
  await tester.tap(find.byTooltip('Choose season').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('$season').last);
  await settle(tester);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // ---------- Navigation and race selection (FR1) ----------

  testWidgets('FT01 app opens on the latest season and its latest race', (tester) async {
    final seasons = await server.seasons();
    final last = (await server.races(seasons.last)).last;
    await startApp(tester);
    expect(find.text('Round ${last.round} · ${last.season}'), findsOneWidget);
    expect(find.text('WHO WILL WIN?'), findsOneWidget);
    expect(find.text('WHO WON?'), findsOneWidget);
  });

  testWidgets('FT02 changing the season shows that season\'s races', (tester) async {
    final last2025 = (await server.races(2025)).last;
    await startApp(tester);
    await openTab(tester, 'Races');
    await chooseSeason(tester, 2025);
    await scrollTo(tester, find.text('Round ${last2025.round} · 2025'));
    expect(find.text('Round ${last2025.round} · 2025'), findsOneWidget);
  });

  testWidgets('FT03 selecting another race updates the prediction and result', (tester) async {
    final races = await server.races(2026);
    final other = races[races.length - 2];
    final p = await server.predict(2026, other.round);
    await startApp(tester);
    await openTab(tester, 'Races');
    final card = find.text('Round ${other.round} · 2026');
    await scrollTo(tester, card);
    await tester.tap(card);
    await settle(tester); // opens the race
    expect(find.text(other.event.toUpperCase()), findsOneWidget); // result of the selected race
    await openTab(tester, 'Predict'); // the selected race is shared
    await tapText(tester, 'All drivers');
    expect(find.text(pct(p.drivers.first.winnerChance)), findsWidgets);
  });

  testWidgets('FT04 tabs keep their own pages and back returns step by step', (tester) async {
    await startApp(tester);
    await openTab(tester, 'Predict');
    await tapText(tester, 'All drivers');
    await openTab(tester, 'Drivers & Teams');
    await openTab(tester, 'Predict');
    expect(find.text('MOST LIKELY WINNER'), findsOneWidget); // page kept when switching tabs
    await back(tester);
    expect(find.text('WHO WILL WIN?'), findsOneWidget); // back on the Predict hub
    await back(tester);
    expect(find.text('WHO WILL WIN?'), findsOneWidget); // back on Home
  });

  // ---------- Race results (FR2) ----------

  testWidgets('FT05 race page shows the full result, qualifying and places gained', (tester) async {
    final r = await server.results(2026, 1);
    await startApp(tester);
    await openTab(tester, 'Races');
    await tapText(tester, 'AUSTRALIAN GP');
    expect(find.text('AUSTRALIAN GRAND PRIX'), findsOneWidget);
    expect(find.text(r.results.first.driverName.toUpperCase()), findsWidgets); // winner in the first row
    await tester.tap(find.text('Qualifying'));
    await settle(tester);
    expect(find.text('POLE'), findsOneWidget);
    await tester.tap(find.text('Analysis'));
    await settle(tester);
    expect(find.text('WHO GAINED THE MOST PLACES?'), findsOneWidget);
    expect(find.textContaining('→'), findsWidgets);
  });

  // ---------- Standings (FR3) ----------

  testWidgets('FT06 driver and team standings match the server', (tester) async {
    final d = await server.driverStandings(2026);
    final t = await server.teamStandings(2026);
    await startApp(tester);
    await openTab(tester, 'Drivers & Teams');
    await tapText(tester, 'Full standings');
    expect(find.text(d.rows.first.driverName!.toUpperCase()), findsOneWidget);
    expect(find.text('${pts(d.rows.first.points)} pts'), findsWidgets);
    expect(find.textContaining('Sprint'), findsWidgets); // note about missing sprint points
    await tester.tap(find.text('Teams'));
    await settle(tester);
    expect(find.text(t.rows.first.team.toUpperCase()), findsOneWidget);
    expect(find.text('${pts(t.rows.first.points)} pts'), findsWidgets);
  });

  testWidgets('FT07 standings after an earlier round', (tester) async {
    final after1 = await server.driverStandings(2026, afterRound: 1);
    await startApp(tester);
    await openTab(tester, 'Drivers & Teams');
    await tapText(tester, 'Full standings');
    await tester.drag(find.byType(Slider), const Offset(-2000, 0));
    await settle(tester);
    expect(find.textContaining('After round 1 of'), findsOneWidget);
    expect(find.text(after1.rows.first.driverName!.toUpperCase()), findsOneWidget);
    expect(find.text('${pts(after1.rows.first.points)} pts'), findsWidgets);
  });

  // ---------- Driver and team statistics (FR4, FR5) ----------

  testWidgets('FT08 driver page shows season statistics and charts', (tester) async {
    final leader = (await server.driverStandings(2026)).rows.first;
    await startApp(tester);
    await openTab(tester, 'Drivers & Teams');
    await tapText(tester, leader.driverName!.toUpperCase());
    expect(find.text('P1 in the 2026 championship'), findsOneWidget);
    await scrollTo(tester, find.text('Show details'));
    await tester.tap(find.text('Show details'));
    await settle(tester);
    await scrollTo(tester, find.text('POINTS PROGRESSION'));
    expect(find.text('POINTS PROGRESSION'), findsOneWidget);
  });

  testWidgets('FT09 driver page can switch to an earlier season', (tester) async {
    final ver = await server.driver('VER', season: 2023);
    final pos = ver.seasons.firstWhere((x) => x.season == 2023).championshipPosition;
    await startApp(tester);
    await openTab(tester, 'Drivers & Teams');
    await tapText(tester, 'MAX VERSTAPPEN');
    await chooseSeason(tester, 2023);
    expect(find.text('P$pos in the 2023 championship'), findsOneWidget);
  });

  testWidgets('FT10 team page shows statistics and earlier team names', (tester) async {
    final audi = await server.team('Audi');
    await startApp(tester);
    await openTab(tester, 'Drivers & Teams');
    await tester.tap(find.text('Teams'));
    await settle(tester);
    await tapText(tester, 'AUDI');
    expect(find.textContaining('Also raced as:'), findsOneWidget);
    expect(find.textContaining(audi.relatedNames.first), findsWidgets);
    await scrollTo(tester, find.text('Show details'));
    await tester.tap(find.text('Show details'));
    await settle(tester);
    await scrollTo(tester, find.text('CONSTRUCTOR POINTS BY ROUND'));
    expect(find.text('CONSTRUCTOR POINTS BY ROUND'), findsOneWidget);
  });

  // ---------- Compare (FR6) ----------

  testWidgets('FT11 compare two drivers and change one of them', (tester) async {
    final rows = (await server.driverStandings(2026)).rows;
    final a = rows[0].driver!, b = rows[1].driver!, c = rows[2];
    final ab = await server.compare(2026, [a, b]);
    final ac = await server.compare(2026, [a, c.driver!]);
    await startApp(tester);
    await openTab(tester, 'Drivers & Teams');
    await tapText(tester, 'Compare drivers');
    expect(find.text('$a  ${ab.headToHead[a]} – ${ab.headToHead[b]}  $b'), findsOneWidget);
    await tester.tap(find.byTooltip('Choose driver').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(c.driverName!).last);
    await settle(tester);
    expect(find.text('$a  ${ac.headToHead[a]} – ${ac.headToHead[c.driver]}  ${c.driver}'), findsOneWidget);
  });

  // ---------- Predictions (FR7) ----------

  testWidgets('FT12 race winner prediction ranks all drivers', (tester) async {
    final p = await server.predict(2026, 23);
    await startApp(tester);
    await openTab(tester, 'Predict');
    await tapText(tester, 'All drivers');
    expect(find.text('MOST LIKELY WINNER'), findsOneWidget);
    expect(find.text(pct(p.drivers.first.winnerChance)), findsWidgets);
    expect(find.text('Winner chances of all drivers add up to 100%.'), findsOneWidget);
  });

  testWidgets('FT13 most likely podium', (tester) async {
    final top3 = (await server.predict(2026, 23)).byPodiumChance.take(3);
    await startApp(tester);
    await openTab(tester, 'Predict');
    await tapText(tester, 'Podium chances');
    expect(find.text('MOST LIKELY PODIUM'), findsOneWidget);
    for (final d in top3) {
      expect(find.text(pct(d.podiumChance)), findsWidgets);
    }
  });

  testWidgets('FT14 probability bars for winner and podium chances', (tester) async {
    final p = await server.predict(2026, 23);
    await startApp(tester);
    await openTab(tester, 'Predict');
    await tapText(tester, 'All drivers'); // every driver's win chance, with labels
    expect(find.text('Winner chances of all drivers add up to 100%.'), findsOneWidget);
    expect(find.text('FAVOURITE'), findsOneWidget);
    expect(find.text(pct(p.drivers[1].winnerChance)), findsOneWidget);
    await back(tester);
    await tapText(tester, 'Podium chances'); // every driver's podium chance
    final fourth = p.byPodiumChance[3];
    await scrollTo(tester, find.text(pct(fourth.podiumChance)));
    expect(find.text(pct(fourth.podiumChance)), findsWidgets);
    await scrollTo(tester, find.textContaining('each between 0 and 100%'));
    expect(find.textContaining('each between 0 and 100%'), findsOneWidget);
  });

  testWidgets('FT15 unseen-season note and disclaimer on prediction screens', (tester) async {
    await startApp(tester);
    await openTab(tester, 'Predict');
    await scrollTo(tester, find.textContaining('not guarantees')); // disclaimer at the end of the hub
    expect(find.textContaining('not guarantees'), findsWidgets);
    await tester.drag(pageList, const Offset(0, 3000)); // back to the top
    await settle(tester);
    await tapText(tester, 'All drivers');
    expect(find.textContaining('Unseen season'), findsOneWidget);
    expect(find.textContaining('not guarantees'), findsWidgets);
  });

  testWidgets('FT16 training season shows the in-sample note', (tester) async {
    await startApp(tester);
    await openTab(tester, 'Predict');
    await chooseSeason(tester, 2025);
    await tapText(tester, 'All drivers');
    expect(find.textContaining('Unseen season'), findsNothing);
    expect(find.textContaining('part of the data the models were trained on'), findsOneWidget);
  });

  // ---------- What-if grid (FR8) ----------

  testWidgets('FT17 what-if grid: reorder, predict, reset; nothing saved', (tester) async {
    final before = (await server.history(2026)).summary['races_predicted'];
    await startApp(tester);
    await openTab(tester, 'Predict');
    await tapText(tester, 'What-if grid');
    await settle(tester, until: predictButton);
    expect(find.textContaining('not a real one'), findsOneWidget);

    final down = find.byWidgetPredicate((w) => w is IconButton && (w.tooltip ?? '').endsWith(' down') &&
        (w.tooltip ?? '').startsWith('Move ') && w.onPressed != null);
    await scrollTo(tester, down.first);
    await tester.tap(down.first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(predictButton, -300, scrollable: pageList); // back up
    await tester.tap(predictButton);
    await settle(tester, until: find.text('PREDICTED CHANCES'));
    expect(find.text('PREDICTED CHANCES'), findsOneWidget);

    await scrollTo(tester, find.text('Reset'));
    await tester.tap(find.text('Reset'));
    await settle(tester);
    expect(find.text('PREDICTED CHANCES'), findsNothing);
    expect((await server.history(2026)).summary['races_predicted'], before);
  });

  // ---------- Explanations (FR9) ----------

  testWidgets('FT18 insights explain the prediction and show test accuracy', (tester) async {
    final info = await server.modelInfo();
    await startApp(tester);
    await openTab(tester, 'Predict');
    await tapText(tester, 'See why');
    expect(find.text('WHY THIS PREDICTION?'), findsWidgets);
    expect(find.textContaining('Qualified P'), findsWidgets); // plain-words reason
    await scrollTo(tester, find.text('HOW ACCURATE IS IT?'));
    final winner = info.test['winner']!.first;
    await scrollTo(tester, find.textContaining(winner.correct));
    expect(find.textContaining(winner.correct), findsWidgets);
  });

  // ---------- Prediction history (FR10) ----------

  testWidgets('FT19 history compares stored 2026 predictions with results', (tester) async {
    final h = await server.history(2026);
    await startApp(tester);
    await openTab(tester, 'Predict');
    await tapText(tester, 'Prediction history');
    expect(find.text('UNSEEN SEASON'), findsWidgets);
    expect(find.text('${h.summary['races_predicted']}'), findsOneWidget);
    expect(find.text('${h.summary['winner_correct']}/${h.summary['races_with_result']}'), findsOneWidget);
    expect(find.text('${h.summary['podium_hits']}/${h.summary['podium_possible']}'), findsOneWidget);
  });

  testWidgets('FT20 history explains why training seasons are empty', (tester) async {
    await startApp(tester);
    await openTab(tester, 'Predict');
    await chooseSeason(tester, 2025);
    await tapText(tester, 'Prediction history');
    expect(find.textContaining('trained on 2021–2025 races'), findsOneWidget);
  });

  // ---------- Search and settings ----------

  testWidgets('FT21 search finds a driver and opens the driver page', (tester) async {
    await startApp(tester);
    await tester.tap(find.byTooltip('Search'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await settle(tester);
    expect(find.textContaining('Nothing found'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'verst');
    await settle(tester);
    expect(find.text('DRIVERS (1)'), findsOneWidget);
    await tester.tap(find.text('MAX VERSTAPPEN'));
    await settle(tester, until: find.textContaining('championship'));
    expect(find.textContaining('in the 2026 championship'), findsOneWidget);
  });

  testWidgets('FT22 favourite driver is highlighted and kept after restart', (tester) async {
    await startApp(tester);
    await openProfile(tester);
    await tester.tap(find.byTooltip('Change Favourite driver'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Max Verstappen (').last);
    await settle(tester);

    await startApp(tester, fresh: false); // restart, settings kept
    await openProfile(tester);
    expect(find.text('Max Verstappen'), findsOneWidget);
    await openTab(tester, 'Drivers & Teams'); // favourite pinned at the top and highlighted
    expect(find.text('YOUR DRIVER'), findsOneWidget);
    final highlighted = find.byWidgetPredicate((w) => w is DriverAvatar && w.highlight && w.code == 'VER');
    expect(highlighted, findsWidgets);
  });

  testWidgets('FT23 default season is used when the app starts', (tester) async {
    final last2024 = (await server.races(2024)).last;
    await startApp(tester);
    await openProfile(tester);
    await scrollTo(tester, find.byTooltip('Change Default season')); // below Experience level
    Scrollable.ensureVisible(tester.element(find.byTooltip('Change Default season')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Change Default season'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2024').last);
    await settle(tester);

    await startApp(tester, fresh: false);
    await openTab(tester, 'Races'); // Home always shows the latest race weekend
    await scrollTo(tester, find.text('Round ${last2024.round} · 2024'));
    expect(find.text('Round ${last2024.round} · 2024'), findsOneWidget);
  });

  testWidgets('FT24 about page shows data range, method and credits', (tester) async {
    await startApp(tester);
    await openProfile(tester);
    await tapText(tester, 'DATA AND METHODOLOGY');
    expect(find.textContaining('Races from 2021–2025 were used to train the models'), findsOneWidget);
    await back(tester);
    await scrollTo(tester, find.text('DATA AND CREDITS'));
    expect(find.textContaining('FastF1'), findsWidgets);
  });

  // ---------- Error handling ----------

  testWidgets('FT25 server not reachable shows an error with Try again', (tester) async {
    await startApp(tester, api: ApiClient(baseUrl: 'http://127.0.0.1:1')); // nothing listens on port 1
    await settle(tester, until: find.text('Try again'));
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
