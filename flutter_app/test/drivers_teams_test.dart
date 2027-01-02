// Drivers & Teams tab (redesign v2 step 4): championship list, search, favourite pinned, driver page with
// "Show details", compare. Fake backend with real API responses (test/fixtures/), phone-sized screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/widgets/standings_rows.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show startApp, tapText;

Future<void> openTab(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Drivers')));
  await tester.pumpAndSettle();
}

Finder get pageList => find.byType(Scrollable).hitTestable().first;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('drivers in championship order; search filters; teams switch', (tester) async {
    await startApp(tester);
    await openTab(tester);
    expect(find.text('DRIVERS & TEAMS'), findsOneWidget);
    expect(find.text('CHAMPIONSHIP ORDER · AFTER ROUND 23'), findsOneWidget);
    expect(find.text('ANDREA KIMI ANTONELLI'), findsOneWidget); // leader
    expect(find.text('411 pts'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'verst');
    await tester.pumpAndSettle();
    expect(find.byType(StandingTile), findsOneWidget);
    expect(find.text('MAX VERSTAPPEN'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('No driver matches "zzzz" in 2026.'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teams'));
    await tester.pumpAndSettle();
    expect(find.text('MERCEDES'), findsOneWidget);
    expect(find.text('671 pts'), findsOneWidget);
  });

  testWidgets('favourite driver is pinned at the top', (tester) async {
    SharedPreferences.setMockInitialValues({'favourite_driver': 'VER'});
    await startApp(tester);
    await openTab(tester);
    expect(find.text('YOUR DRIVER'), findsOneWidget);
    final pinned = tester.widget<StandingTile>(find.byType(StandingTile).first);
    expect(pinned.row.driver, 'VER');
    expect(pinned.highlight, isTrue);
  });

  testWidgets('driver page: tiles, finishing chart, Show details, compare button', (tester) async {
    await startApp(tester);
    await openTab(tester);
    await tester.enterText(find.byType(TextField), 'verst');
    await tester.pumpAndSettle();
    await tester.tap(find.text('MAX VERSTAPPEN'));
    await tester.pumpAndSettle();
    expect(find.text('P2 in the 2026 championship'), findsOneWidget);
    expect(find.text('HOW HAS VERSTAPPEN FINISHED THIS SEASON?'), findsOneWidget);
    expect(find.text('RESULTS BY ROUND'), findsNothing); // behind "Show details"

    await tester.scrollUntilVisible(find.text('Show details'), 300, scrollable: pageList);
    await tapText(tester, 'Show details');
    await tester.scrollUntilVisible(find.text('RESULTS BY ROUND'), 300, scrollable: pageList);
    expect(find.text('RESULTS BY ROUND'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('POINTS PROGRESSION'), 300, scrollable: pageList);
    expect(find.text('POINTS PROGRESSION'), findsOneWidget);
  });

  testWidgets('compare: head-to-head and a one-sentence summary', (tester) async {
    await startApp(tester);
    await openTab(tester);
    await tapText(tester, 'Compare drivers');
    expect(find.text('ANT  13 – 10  VER'), findsOneWidget);
    expect(find.text('Antonelli finished ahead of Verstappen in 13 of 23 races.'), findsOneWidget);
    expect(find.text('POINTS'), findsOneWidget); // side-by-side stats
  });
}
