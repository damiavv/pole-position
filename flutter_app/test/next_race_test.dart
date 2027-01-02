// The next race (GET /upcoming): shown on Home and Predict before and after qualifying, and new
// race data appears without restarting the app. The saved answers are moved to the first race of
// 2027, a season that has no results yet.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/main.dart';
import 'package:pole_position/models/next_race.dart';
import 'package:pole_position/models/race.dart';
import 'package:pole_position/models/prediction.dart';
import 'package:pole_position/state/app_state.dart';
import 'package:pole_position/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';
import 'widget_test.dart' show pressBack, tapText, usePhoneScreen;

FakeBackend backendWith(String fixture, {Duration startsIn = const Duration(days: 5)}) => FakeBackend(
      fixtures: {'/upcoming': fixture},
      change: (path, json) {
        if (path == '/upcoming') {
          json['race'] = {
            'season': 2027,
            'round': 1,
            'event': 'Australian Grand Prix',
            'start_time': DateTime.now().toUtc().add(startsIn).toIso8601String(),
          };
        }
      },
    );

Future<void> start(WidgetTester tester, FakeBackend b) async {
  usePhoneScreen(tester);
  await tester.pumpWidget(PolePositionApp(api: b.api));
  await tester.pumpAndSettle();
}

AppState stateOf(WidgetTester tester) => tester.widget<AppScope>(find.byType(AppScope)).notifier!;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('countdown and weekend stage', () {
    final t = DateTime(2027, 3, 7, 14); // local time
    NextRace next({bool quali = false}) => NextRace(
          race: const Race(season: 2027, round: 1, event: 'Australian Grand Prix'),
          startTime: t.toUtc(),
          qualifying: const QualifyingPrediction(season: 2027, round: 1, event: '', drivers: []),
          prediction: quali ? const RacePrediction(season: 2027, round: 1, event: '', drivers: []) : null,
        );
    expect(next().countdown(DateTime(2027, 3, 2, 23)), 'IN 5 DAYS');
    expect(next().countdown(DateTime(2027, 3, 6, 23)), 'TOMORROW');
    expect(next().countdown(DateTime(2027, 3, 7, 1)), 'TODAY');
    expect(next().countdown(t), 'RACE STARTED');
    expect(next().stagesDone(DateTime(2027, 3, 4)), 0);
    expect(next().stagesDone(DateTime(2027, 3, 6, 14)), 1); // qualifying day
    expect(next(quali: true).stagesDone(DateTime(2027, 3, 6, 18)), 2);
    expect(NextRace.fromJson({'race': null}), isNull);
  });

  testWidgets('before qualifying: pole chances on Home, full page and driver page', (tester) async {
    await start(tester, backendWith('upcoming_before.json'));
    expect(find.text('NEXT RACE'), findsOneWidget);
    expect(find.text('AUSTRALIAN GP'), findsOneWidget);
    expect(find.text('Round 1 · 2027'), findsOneWidget);
    expect(find.text('IN 5 DAYS'), findsOneWidget);
    expect(find.text('WHO WILL TAKE POLE?'), findsOneWidget);
    expect(find.text('18.3%'), findsOneWidget); // NOR
    expect(find.text('WHO WILL WIN?'), findsNothing);
    await tester.scrollUntilVisible(find.text('LAST RACE'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Abu Dhabi Grand Prix · Round 23'), findsOneWidget);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1500));
    await tester.pumpAndSettle();
    await tapText(tester, 'Full prediction');
    expect(find.text('Winner'), findsNothing);
    expect(find.text('MOST LIKELY POLE'), findsOneWidget);
    await tester.tap(find.text('Top 10'));
    await tester.pumpAndSettle();
    expect(find.text('PREDICTED TOP 10'), findsOneWidget);
    // 2027 has no results yet, so the driver page opens on the driver's latest season.
    await tapText(tester, 'MAX VERSTAPPEN');
    expect(find.byType(ErrorView), findsNothing);
    expect(find.textContaining('in the 2026 championship'), findsOneWidget);
    await pressBack(tester);
    await pressBack(tester);
    expect(find.text('NEXT RACE'), findsOneWidget);
  });

  testWidgets('after qualifying: winner and podium chances on Predict', (tester) async {
    await start(tester, backendWith('upcoming_after.json', startsIn: const Duration(hours: -1)));
    expect(find.text('RACE STARTED'), findsOneWidget);
    expect(find.textContaining('The result appears here'), findsOneWidget);
    expect(find.text('30.9%'), findsOneWidget); // ANT
    await tester.tap(find.text('Predict'));
    await tester.pumpAndSettle();
    expect(find.text('NEXT RACE'), findsOneWidget);
    expect(find.text('AUSTRALIAN GRAND PRIX'), findsOneWidget);
    await tapText(tester, 'Full prediction');
    expect(find.text('MOST LIKELY WINNER'), findsOneWidget);
    expect(find.text('OUTSIDE CHANCE'), findsWidgets);
    await tester.tap(find.text('Podium'));
    await tester.pumpAndSettle();
    expect(find.text('MOST LIKELY PODIUM'), findsOneWidget);
    await tester.tap(find.text('Pole'));
    await tester.pumpAndSettle();
    expect(find.text('MOST LIKELY POLE'), findsOneWidget);
  });

  testWidgets('a new race appears when the app is opened again or pulled down', (tester) async {
    var finished = false;
    final b = FakeBackend(change: (path, json) {
      if (path == '/seasons/2026/races' && !finished) (json['races'] as List).removeLast(); // round 23 not run yet
    });
    await start(tester, b);
    final s = stateOf(tester);
    expect(s.races.last.round, 22);
    expect(find.text('QATAR GP'), findsOneWidget);

    Future<void> reopen() async {
      for (final l in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused,
          AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(l);
      }
      await tester.pumpAndSettle();
    }

    finished = true;
    await reopen(); // just checked: not asked again
    expect(s.races.last.round, 22);
    s.checkedAt = DateTime.now().subtract(const Duration(minutes: 6));
    await reopen();
    expect(s.round, 23);
    expect(find.text('ABU DHABI GP'), findsOneWidget);
    expect(find.text('MAX VERSTAPPEN'), findsWidgets); // the result of round 23 was loaded

    // Nothing new: an open screen is not loaded again. No connection: everything stays.
    final version = s.dataVersion;
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(b.requests.last.path, '/seasons/2026/races');
    expect(s.dataVersion, version);
    b.down = true;
    await s.refresh();
    await tester.pumpAndSettle();
    expect(find.text('ABU DHABI GP'), findsOneWidget);
  });

  test('a race chosen by the user stays selected when new data arrives', () async {
    var finished = false;
    final s = AppState(FakeBackend(change: (path, json) {
      if (path == '/seasons/2026/races' && !finished) (json['races'] as List).removeLast();
    }).api);
    await s.init();
    s.setRound(5);
    finished = true;
    await s.refresh();
    expect(s.round, 5);
    expect(s.races.length, 23);
  });
}
