// Integration test (Step 2, part 3): the full app talking to the real FastAPI
// backend and database, no fake data. Each test checks that what the screen
// shows matches what the server returns, through the user's main paths.
//
// Start the backend first (ideally on a copy of the database), then:
//   Chrome:  flutter drive --driver=test_driver/integration_test.dart
//              --target=integration_test/app_test.dart -d web-server
//              --dart-define=API_BASE_URL=http://127.0.0.1:8001   (chromedriver on port 4444)
//   Phone:   flutter test integration_test/app_test.dart --dart-define=API_BASE_URL=...
// The Fantasy Mode test uses the local test login: start the backend with FANTASY_DEV_AUTH=1.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pole_position/main.dart';
import 'package:pole_position/models/race.dart';
import 'package:pole_position/services/api_client.dart';
import 'package:pole_position/services/auth_service.dart';
import 'package:pole_position/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Separate client used by the test itself to ask the server for the expected values.
final server = ApiClient();

/// Waits for real network responses (pumpAndSettle alone does not wait for HTTP).
Future<void> settle(WidgetTester tester, {Finder? until}) async {
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    final loading = find.byType(LoadingView).evaluate().isNotEmpty || find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
    final found = until == null || until.evaluate().isNotEmpty;
    if (!loading && found) break;
  }
  await tester.pumpAndSettle();
}

Future<void> startApp(WidgetTester tester, {AuthService? auth}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(PolePositionApp(auth: auth));
  await settle(tester, until: find.byType(NavigationBar));
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await settle(tester);
}

/// The what-if "Predict" button (the bottom navigation bar also has a "Predict" tab).
Finder get predictButton =>
    find.descendant(of: find.byWidgetPredicate((w) => w is ButtonStyleButton), matching: find.text('Predict'));

Future<void> tapText(WidgetTester tester, String text) async {
  // Scroll down step by step (cards below may still be loading) until the text can really be tapped.
  for (var i = 0; i < 40 && find.text(text).hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(pageList, const Offset(0, -200));
    await settle(tester);
  }
  await tester.tap(find.text(text).hitTestable().first);
  await settle(tester);
}

/// Scrolls [f] into view, then taps it (the what-if page is longer than the screen).
/// Negative [delta] scrolls up (for widgets above the current position).
/// Uses the page's own vertical list (not the drag-to-reorder list inside it).
Finder get pageList =>
    find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).hitTestable().first;

Future<void> tapVisible(WidgetTester tester, Finder f, {double delta = 200}) async {
  await tester.scrollUntilVisible(f, delta, scrollable: pageList);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('start-up: seasons, latest race, prediction and result come from the server', (tester) async {
    final seasons = await server.seasons();
    final races = await server.races(seasons.last);
    final last = races.last;
    final prediction = await server.predict(last.season, last.round);
    final results = await server.results(last.season, last.round);

    await startApp(tester);
    expect(find.text('Round ${last.round} · ${last.season}'), findsOneWidget);
    expect(find.text(last.shortName), findsWidgets);
    final top = prediction.drivers.first;
    expect(find.text(top.driverName.toUpperCase()), findsWidgets);
    expect(find.text(pct(top.winnerChance)), findsOneWidget);
    final winner = results.results.firstWhere((r) => r.position == 1);
    expect(find.text(winner.driverName.toUpperCase()), findsWidgets);
  });

  testWidgets('standings and driver page show the server numbers', (tester) async {
    final season = (await server.seasons()).last;
    final standings = await server.driverStandings(season);
    final leader = standings.rows.first;
    final details = await server.driver(leader.driver!, season: season);

    await startApp(tester);
    await openTab(tester, 'Drivers & Teams');
    await tapText(tester, 'Full standings');
    expect(find.text(leader.driverName!.toUpperCase()), findsOneWidget);
    expect(find.text('${pts(leader.points)} pts'), findsWidgets);

    await tester.tap(find.text(leader.driverName!.toUpperCase()));
    await settle(tester, until: find.textContaining('championship'));
    expect(find.text(details.driverName.toUpperCase()), findsWidgets);
  });

  testWidgets('prediction screens and stored history match the server', (tester) async {
    final season = (await server.seasons()).last;
    final last = (await server.races(season)).last;
    final prediction = await server.predict(season, last.round);
    final history = await server.history(season);

    await startApp(tester);
    await openTab(tester, 'Predict');
    await tapText(tester, 'All drivers');
    expect(find.text('MOST LIKELY WINNER'), findsOneWidget);
    expect(find.text(pct(prediction.drivers.first.winnerChance)), findsWidgets);
    if (prediction.unseenSeason) {
      expect(find.textContaining('Unseen season'), findsOneWidget);
    }

    await tester.binding.handlePopRoute(); // Android back
    await settle(tester);
    await tapText(tester, 'Prediction history');
    final done = history.summary['races_with_result'] ?? 0;
    if (done > 0) {
      expect(find.text('${history.summary['winner_correct']}/$done'), findsOneWidget);
      expect(find.text('${history.summary['podium_hits']}/${history.summary['podium_possible']}'), findsOneWidget);
    }
  });

  testWidgets('what-if grid: POST to the server, new prediction shown, nothing saved', (tester) async {
    final season = (await server.seasons()).last;
    final savedBefore = (await server.history(season)).summary['races_predicted'];

    await startApp(tester);
    await openTab(tester, 'Predict');
    await tapText(tester, 'What-if grid');
    await settle(tester, until: predictButton);

    // Move the pole sitter down one place, then predict.
    final down = find.byWidgetPredicate((w) => w is IconButton && (w.tooltip ?? '').startsWith('Move ') &&
        w.tooltip!.endsWith(' down') && w.onPressed != null);
    await tapVisible(tester, down.first);
    await tapVisible(tester, predictButton, delta: -200); // back up from the order list
    await settle(tester, until: find.text('PREDICTED CHANCES'));
    expect(find.text('PREDICTED CHANCES'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('MOST LIKELY PODIUM'), 300, scrollable: pageList);
    expect(find.text('MOST LIKELY PODIUM'), findsOneWidget);

    final savedAfter = (await server.history(season)).summary['races_predicted'];
    expect(savedAfter, savedBefore, reason: 'what-if predictions must not be saved');
  });

  testWidgets('qualifying prediction (stage 1) matches the server; what-if goes from stage 1 to stage 2', (tester) async {
    final season = (await server.seasons()).last;
    final last = (await server.races(season)).last;
    final q = await server.predictQualifying(season, last.round);
    final savedBefore = (await server.history(season)).summary['races_predicted'];

    await startApp(tester);
    await openTab(tester, 'Predict');
    await tapText(tester, 'Pole chances');
    await settle(tester, until: find.text('MOST LIKELY POLE'));
    expect(find.text('MOST LIKELY POLE'), findsOneWidget);
    expect(find.text(q.drivers.first.driverName.toUpperCase()), findsWidgets);
    expect(find.text(pct(q.drivers.first.poleChance)), findsWidgets);

    await tester.binding.handlePopRoute();
    await settle(tester);
    await tapText(tester, 'What-if grid');
    await settle(tester, until: find.text('Predict qualifying'));
    await tapVisible(tester, find.text('Predict qualifying'));
    await settle(tester, until: find.text('Use predicted order as qualifying order'));
    expect(find.textContaining('Most likely pole:'), findsOneWidget);
    await tapVisible(tester, find.text('Use predicted order as qualifying order'));
    await tapVisible(tester, predictButton);
    await settle(tester, until: find.text('PREDICTED CHANCES'));
    expect(find.text('PREDICTED CHANCES'), findsOneWidget);

    final savedAfter = (await server.history(season)).summary['races_predicted'];
    expect(savedAfter, savedBefore, reason: 'what-if predictions must not be saved');
  });

  testWidgets('Fantasy Mode: season, suggested team, save and lock, score = server', (tester) async {
    // A new test user every run, so a reused database copy still starts empty for this user
    final user = 'it${DateTime.now().millisecondsSinceEpoch}';
    final token = 'dev:$user';
    final season = (await server.fantasyRules()).seasons.last;
    final races = (await server.fantasySeason(season, token)).races;
    final race = races[races.length - 2]; // the last race is then played with the same team
    final round = race.round;
    final market = await server.fantasyRace(season, round, token);

    await startApp(tester, auth: DevAuthService(user, true));
    await openTab(tester, 'Fantasy');
    await settle(tester, until: find.text('SEASON TOTAL'));
    expect(find.text('0 pts'), findsOneWidget);
    await tapText(tester, shortEventName(race.event));
    await settle(tester, until: find.text('Suggested team'));
    expect(find.text('Drivers 0/5 · Constructor 0/1 · Predicted 0 pts'), findsOneWidget);

    await tapVisible(tester, find.text('Suggested team'));
    expect(find.text('Drivers 5/5 · Constructor 1/1 · Predicted ${market.suggested!.predictedPoints} pts'), findsOneWidget);
    await tester.tap(find.text('Save and lock team'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save and lock'));
    await settle(tester, until: find.text('YOUR POINTS'));

    final saved = await server.fantasyRace(season, round, token);
    expect(saved.result, isNotNull);
    expect(find.text('${saved.result!.totalPoints} pts'), findsWidgets);
    expect(saved.team!.drivers.toSet(), market.suggested!.drivers.toSet());
    expect((await server.fantasySeason(season, token)).totalPoints, saved.result!.totalPoints);

    // One team through the season: the last race opens with this team filled in, nothing saved yet
    await tester.tap(find.byTooltip('Back').hitTestable().first);
    await settle(tester, until: find.text('YOUR TEAM'));
    await tester.drag(pageList, const Offset(0, 3000));
    await settle(tester);
    await tapText(tester, 'Next race · ${shortEventName(races.last.event)}');
    await settle(tester, until: find.text('YOUR TEAM FROM ROUND $round'));
    final next = await server.fantasyRace(season, races.last.round, token);
    expect(next.team, isNull);
    expect(next.carried!.drivers.toSet(), saved.team!.drivers.toSet());
    expect(find.textContaining('Drivers ${next.carried!.drivers.length}/5 · Constructor 1/1'), findsOneWidget);
  });
}
