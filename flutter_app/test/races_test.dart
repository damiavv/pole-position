// Races tab (redesign v2 step 3): calendar, race detail with Result | Qualifying | Analysis.
// Fake backend with real API responses (test/fixtures/), phone-sized screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/screens/races/race_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show startApp, tapText, pressBack;

Future<void> openRace(WidgetTester tester, String shortName) async {
  await tester.tap(find.text('Races'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.text(shortName), 300, scrollable: find.byType(Scrollable).hitTestable().first);
  await tapText(tester, shortName);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('calendar lists every race of the season with status and winner', (tester) async {
    await startApp(tester);
    await tester.tap(find.text('Races'));
    await tester.pumpAndSettle();
    expect(find.text('RACES'), findsOneWidget);
    expect(find.text('23 races in 2026. Tap a race for the result, qualifying and analysis.'), findsOneWidget);
    expect(find.text('AUSTRALIAN GP'), findsOneWidget); // round 1 at the top
    await tester.scrollUntilVisible(find.text('ABU DHABI GP'), 300, scrollable: find.byType(Scrollable).hitTestable().first);
    expect(find.text('Round 23 · 2026'), findsOneWidget);
    expect(find.byTooltip('Winner: Max Verstappen'), findsOneWidget); // from /results/2026/23
  });

  testWidgets('result tab: timing tower with places gained and points', (tester) async {
    await startApp(tester);
    await openRace(tester, 'ABU DHABI GP');
    expect(find.text('ABU DHABI GRAND PRIX'), findsOneWidget);
    expect(find.byType(TowerRow), findsWidgets);
    expect(find.text('MAX VERSTAPPEN'), findsOneWidget);
    // VER grid 4 -> P1: green up-arrow with 3; HAD grid 1 -> P8: red down-arrow with 7.
    expect(find.byWidgetPredicate((w) => w is PlacesChange && w.gained == 3), findsWidgets);
    expect(find.byWidgetPredicate((w) => w is PlacesChange && w.gained == -7), findsOneWidget);
    expect(find.text('+3 places'), findsNothing); // no badges on the Result tab
    expect(find.text('25'), findsOneWidget); // winner's points
  });

  testWidgets('qualifying tab: pole sitter and qualifying order', (tester) async {
    await startApp(tester);
    await openRace(tester, 'ABU DHABI GP');
    await tester.tap(find.text('Qualifying'));
    await tester.pumpAndSettle();
    expect(find.text('ISACK HADJAR'), findsWidgets); // pole (finished 8th)
    expect(find.text('POLE'), findsOneWidget);
  });

  testWidgets('analysis tab: who gained the most places, start to finish, back returns to the calendar', (tester) async {
    await startApp(tester);
    await openRace(tester, 'ABU DHABI GP');
    await tester.tap(find.text('Analysis'));
    await tester.pumpAndSettle();
    expect(find.text('WHO GAINED THE MOST PLACES?'), findsOneWidget);
    expect(find.text('Oliver Bearman gained 4 places (grid 14 → P10).'), findsOneWidget);
    expect(find.text('-13'), findsOneWidget); // LIN grid 9 -> P22

    await pressBack(tester);
    expect(find.text('WHO GAINED THE MOST PLACES?'), findsNothing);
    expect(find.text('ABU DHABI GP'), findsOneWidget); // calendar card
  });
}
