// Widget tests: the app is built with a fake backend (real API responses saved
// in test/fixtures/) on a phone-sized screen, and the user's main paths are
// checked: start-up, tabs, back button, prediction screens, history, errors.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/main.dart';
import 'package:pole_position/screens/predictions/history_screen.dart';
import 'package:pole_position/state/app_state.dart';
import 'package:pole_position/widgets/prediction_widgets.dart';
import 'package:pole_position/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';

/// Phone screen: 390 x 844 logical pixels.
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<FakeBackend> startApp(WidgetTester tester, {bool down = false}) async {
  usePhoneScreen(tester);
  final backend = FakeBackend(down: down);
  await tester.pumpWidget(PolePositionApp(api: backend.api));
  await tester.pumpAndSettle();
  return backend;
}

/// One screen on its own, with the app state already loaded.
Future<void> showScreen(WidgetTester tester, Widget screen) async {
  usePhoneScreen(tester);
  final state = AppState(FakeBackend().api);
  await state.init();
  await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: buildAppTheme(), home: screen)));
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  if (find.text(text).evaluate().isEmpty) {
    // Not built yet in the lazy page list: scroll down until it is.
    await tester.scrollUntilVisible(find.text(text), 300, scrollable: find.byType(Scrollable).hitTestable().first);
  }
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

/// Android system back button.
Future<void> pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('home opens on the latest race with prediction and result', (tester) async {
    final backend = await startApp(tester);
    expect(find.text('ABU DHABI GP'), findsOneWidget);
    expect(find.text('Round 23 · 2026'), findsOneWidget);
    expect(find.text('WHO WILL WIN?'), findsOneWidget);
    expect(find.text('ANDREA KIMI ANTONELLI'), findsWidgets); // predicted favourite (30.9%)
    expect(find.text('30.9%'), findsOneWidget);
    expect(find.text('WHO WON?'), findsOneWidget);
    expect(find.text('MAX VERSTAPPEN'), findsWidgets); // actual winner
    expect(find.text('Practice'), findsOneWidget); // weekend timeline
    expect(find.text('FINISHED'), findsOneWidget);
    expect(backend.requests.map((u) => u.path), containsAll(['/predict/2026/23', '/results/2026/23']));

    // Championship snapshot: top 3 drivers and teams of the latest season.
    await tester.scrollUntilVisible(find.text('CHAMPIONSHIP'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('411 pts'), findsOneWidget); // ANT, 2026 leader
    expect(find.text('Profile'), findsNothing); // no Profile tab any more
    expect(find.byTooltip('Profile'), findsOneWidget); // avatar button on Home
  });

  testWidgets('season pill switches every screen to another season', (tester) async {
    await startApp(tester);
    await tester.tap(find.text('Races'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Choose season').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('2025').last);
    await tester.pumpAndSettle();
    expect(find.text('24 races in 2025. Tap a race for the result, qualifying and analysis.'), findsOneWidget);
    expect(find.text('Round 1 · 2025'), findsOneWidget);

    // The Predict tab shares the selected race.
    await tester.tap(find.text('Predict'));
    await tester.pumpAndSettle();
    expect(find.text('ABU DHABI GRAND PRIX'), findsOneWidget);
    expect(find.text('2025 season · Round 24'), findsOneWidget);

    // Home always shows the latest race weekend.
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Round 23 · 2026'), findsOneWidget);
  });

  testWidgets('home "See full prediction" opens the latest race after another race was selected', (tester) async {
    await startApp(tester);
    await tester.tap(find.text('Races'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Choose season').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('2025').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tapText(tester, 'See full prediction');
    expect(find.text('MOST LIKELY WINNER'), findsOneWidget);
    expect(find.textContaining('Unseen season'), findsOneWidget); // 2026 R23, not 2025
  });

  testWidgets('profile opens from the avatar on Home and back returns to Home', (tester) async {
    await startApp(tester);
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('PROFILE'), findsOneWidget);
    await pressBack(tester);
    expect(find.text('WHO WILL WIN?'), findsOneWidget);
  });

  testWidgets('favourite driver card shows the last race and championship position', (tester) async {
    SharedPreferences.setMockInitialValues({'favourite_driver': 'VER'});
    await startApp(tester);
    await tester.scrollUntilVisible(find.text('YOUR DRIVER'), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('View stats'), findsOneWidget);
    expect(find.text('ABU DHABI GP'), findsWidgets); // last race (VER won it)
  });

  testWidgets('"New to F1?" explains a race weekend', (tester) async {
    await startApp(tester);
    await tester.scrollUntilVisible(find.text('What is a Grand Prix weekend?'), 300, scrollable: find.byType(Scrollable).first);
    await tapText(tester, 'What is a Grand Prix weekend?');
    expect(find.textContaining('A Grand Prix weekend has three parts.'), findsOneWidget);
  });

  testWidgets('bottom navigation and Android back button', (tester) async {
    await startApp(tester);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Drivers')));
    await tester.pumpAndSettle();
    expect(find.text('DRIVERS & TEAMS'), findsOneWidget);

    await tester.tap(find.text('Predict'));
    await tester.pumpAndSettle();
    expect(find.text('WHO WILL TAKE POLE?'), findsOneWidget);
    await tapText(tester, 'All drivers');
    expect(find.text('MOST LIKELY WINNER'), findsOneWidget);

    await pressBack(tester); // closes the pushed page, stays on the tab
    expect(find.text('MOST LIKELY WINNER'), findsNothing);
    expect(find.text('WHO WILL WIN?'), findsOneWidget); // hub card the link was on

    await pressBack(tester); // from another tab, back goes to Home
    expect(find.text('WHO WILL WIN?'), findsOneWidget);
  });

  testWidgets('qualifying prediction (stage 1): pole and top 10 with the real qualifying result', (tester) async {
    final backend = await startApp(tester);
    await tester.tap(find.text('Predict'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Pole chances');
    expect(backend.requests.map((u) => u.path), contains('/predict/qualifying/2026/23'));
    expect(find.textContaining('Stage 1 · before qualifying'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).hitTestable().first, const Offset(0, -200)); // below the race header
    await tester.pumpAndSettle();
    expect(find.text('MOST LIKELY POLE'), findsOneWidget);
    expect(find.text('LANDO NORRIS'), findsOneWidget);
    expect(find.text('18.3%'), findsOneWidget);
    expect(find.text('Qualified P7'), findsWidgets);
    expect(find.text('Result: Isack Hadjar took pole (ranked 7 here).'), findsOneWidget);
    expect(find.textContaining('Unseen season'), findsOneWidget);

    await tester.tap(find.text('Top 10'));
    await tester.pumpAndSettle();
    expect(find.text('PREDICTED TOP 10'), findsOneWidget);
    expect(find.text('Result: 9 of the predicted top 10 qualified in the top 10.'), findsOneWidget);
    expect(find.text('91.9%'), findsOneWidget); // ANT, highest top-10 chance

    // Accuracy from /model/info (2025 test and unseen 2026).
    await tester.scrollUntilVisible(find.text('2026 unseen season'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text('192 / 230 (83.5%)'), findsOneWidget);
    expect(find.text('186 / 230 (80.9%)'), findsOneWidget);
  });

  testWidgets('race prediction pages are marked as stage 2 (after qualifying)', (tester) async {
    await startApp(tester);
    await tester.tap(find.text('Predict'));
    await tester.pumpAndSettle();
    expect(find.text('STAGE 1 · BEFORE QUALIFYING'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('WHO WILL FINISH ON THE PODIUM?'), 300,
        scrollable: find.byType(Scrollable).hitTestable().first);
    expect(find.text('STAGE 2 · AFTER QUALIFYING'), findsNWidgets(2)); // win + podium cards
    await tapText(tester, 'All drivers');
    expect(find.textContaining('Stage 2 · after qualifying'), findsOneWidget);
  });

  testWidgets('predict hub shows the questions in race-weekend order with previews', (tester) async {
    await startApp(tester);
    await tester.tap(find.text('Predict'));
    await tester.pumpAndSettle();
    final list = find.byType(Scrollable).hitTestable().first;
    // Stage 1: pole chances and the real pole sitter (2026 R23).
    expect(find.text('WHO WILL TAKE POLE?'), findsOneWidget);
    expect(find.text('18.3%'), findsOneWidget); // NOR, most likely pole
    expect(find.text('Result: Isack Hadjar took pole (ranked 7 here).'), findsOneWidget);
    // Stage 2: win chances with labels.
    await tester.scrollUntilVisible(find.text('WHO WILL WIN?'), 300, scrollable: list);
    expect(find.text('30.9%'), findsOneWidget); // ANT
    expect(find.text('FAVOURITE'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('WHO WILL FINISH ON THE PODIUM?'), 300, scrollable: list);
    await tester.scrollUntilVisible(find.text('WHY?'), 300, scrollable: list);
    // Track record from the stored 2026 predictions.
    await tester.scrollUntilVisible(find.text('Our top pick won 14 of 23 races this season.'), 300, scrollable: list);
    expect(find.text('14/23'), findsOneWidget);
    expect(find.text('43 of 69 top-3 picks finished on the podium.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('NOT A REAL RACE'), 300, scrollable: list);
    await tapText(tester, 'Prediction history');
    expect(find.text('43/69'), findsOneWidget);
  });

  testWidgets('win labels: favourite, contender (10% or more), outside chance', (tester) async {
    expect(chanceLabel(1, 0.05), 'Favourite');
    expect(chanceLabel(2, 0.10), 'Contender');
    expect(chanceLabel(3, 0.099), 'Outside chance');
    await startApp(tester);
    await tester.tap(find.text('Predict'));
    await tester.pumpAndSettle();
    await tapText(tester, 'All drivers');
    // 2026 R23: ANT favourite; HAD, VER, NOR 10% or more; 18 drivers under 10%.
    expect(find.text('FAVOURITE'), findsOneWidget);
    expect(find.text('CONTENDER'), findsNWidgets(3));
    expect(find.text('OUTSIDE CHANCE'), findsNWidgets(18));
  });

  testWidgets('race winner screen marks 2026 as an unseen season and shows the disclaimer', (tester) async {
    await startApp(tester);
    await tester.tap(find.text('Predict'));
    await tester.pumpAndSettle();
    await tapText(tester, 'All drivers');
    expect(find.textContaining('Unseen season: the models were trained on 2021–2025'), findsOneWidget);
    expect(find.textContaining('not guarantees'), findsWidgets);
    expect(find.text('Winner chances of all drivers add up to 100%.'), findsOneWidget);
  });

  testWidgets('history shows the stored 2026 predictions against the results', (tester) async {
    await showScreen(tester, const HistoryScreen(season: 2026));
    expect(find.text('UNSEEN SEASON'), findsWidgets);
    expect(find.text('14/23'), findsOneWidget); // winner correct
    expect(find.text('43/69'), findsOneWidget); // podium hits
    expect(find.textContaining('From pre-race data'), findsWidgets);
    expect(find.text('Awaiting result'), findsNothing);
  });

  testWidgets('history explains why training seasons have no predictions', (tester) async {
    await showScreen(tester, const HistoryScreen(season: 2025));
    expect(find.textContaining('The models were trained on 2021–2025 races'), findsOneWidget);
    expect(find.text('UNSEEN SEASON'), findsNothing);
  });

  testWidgets('backend down shows an error, Try again recovers', (tester) async {
    final backend = await startApp(tester, down: true);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    backend.down = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('ABU DHABI GP'), findsOneWidget);
  });
}
