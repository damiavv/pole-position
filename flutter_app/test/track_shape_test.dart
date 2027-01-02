// Track shapes: every race has the right circuit, and the track is shown on the Races list,
// the race page and the prediction pages.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/models/circuits.dart';
import 'package:pole_position/models/race.dart';
import 'package:pole_position/widgets/track_shape.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show startApp, tapText;

Finder track(String circuit) => find.byWidgetPredicate((w) => w is TrackShape && w.circuit.name == circuit);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('every event has a track outline with valid points', () {
    for (final event in eventCountry.keys) {
      final c = circuitFor(2025, event);
      expect(c, isNotNull, reason: event);
      expect(c!.points.length.isEven, isTrue, reason: event);
      expect(c.points.length, greaterThan(100), reason: event);
      expect(c.points.every((v) => v >= 0 && v <= 1000), isTrue, reason: event);
    }
    expect(circuitFor(2026, 'Unknown Grand Prix'), isNull);
  });

  test('the Spanish Grand Prix moves from Barcelona to Madrid in 2026', () {
    expect(circuitFor(2025, 'Spanish Grand Prix')!.name, 'Circuit de Barcelona-Catalunya');
    expect(circuitFor(2026, 'Barcelona Grand Prix')!.name, 'Circuit de Barcelona-Catalunya');
    expect(circuitFor(2026, 'Spanish Grand Prix')!.name, 'Circuito de Madring');
  });

  testWidgets('a race without a known circuit shows the header without a track', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: RaceHeader(race: Race(season: 2030, round: 1, event: 'New Grand Prix'))),
    ));
    expect(find.text('NEW GRAND PRIX'), findsOneWidget);
    expect(find.byType(TrackShape), findsNothing);
  });

  testWidgets('track on the Races list, the race page and the prediction pages', (tester) async {
    await startApp(tester);
    await tester.tap(find.text('Races'));
    await tester.pumpAndSettle();
    expect(track('Albert Park Circuit'), findsOneWidget); // round 1
    await tester.scrollUntilVisible(find.text('ABU DHABI GP'), 300,
        scrollable: find.byType(Scrollable).hitTestable().first);
    await tapText(tester, 'ABU DHABI GP');
    expect(find.text('ABU DHABI GRAND PRIX'), findsOneWidget);
    expect(track('Yas Marina Circuit'), findsOneWidget);
    await tester.tap(find.text('Analysis'));
    await tester.pumpAndSettle();
    expect(track('Yas Marina Circuit'), findsOneWidget);

    await tester.tap(find.text('Predict'));
    await tester.pumpAndSettle();
    expect(track('Yas Marina Circuit'), findsOneWidget);
    for (final link in ['All drivers', 'See why']) {
      await tapText(tester, link);
      expect(track('Yas Marina Circuit'), findsOneWidget, reason: link);
      await tester.tap(find.byTooltip('Back').hitTestable());
      await tester.pumpAndSettle();
    }
  });
}
