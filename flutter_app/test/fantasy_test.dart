// Fantasy Mode widget tests (Feature 2): the app with the fake backend (real API responses,
// test/fixtures/fantasy_*.json) and the test login (DevAuthService), on a phone-sized screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/main.dart';
import 'package:pole_position/models/fantasy.dart';
import 'package:pole_position/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';
import 'widget_test.dart' show usePhoneScreen;

Future<FakeBackend> startApp(WidgetTester tester, {AuthService? auth}) async {
  usePhoneScreen(tester);
  final backend = FakeBackend();
  await tester.pumpWidget(PolePositionApp(api: backend.api, auth: auth));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Fantasy'));
  await tester.pumpAndSettle();
  return backend;
}

/// The page's own vertical list (lists are built lazily, so far rows exist only after scrolling).
Finder get pageList =>
    find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).hitTestable().first;

/// Scrolls down, then back up, until [f] is built, then brings it on screen.
Future<void> scrollTo(WidgetTester tester, Finder f) async {
  for (final dy in [-250.0, 250.0]) {
    for (var i = 0; i < 40 && f.evaluate().isEmpty; i++) {
      await tester.drag(pageList, Offset(0, dy));
      await tester.pumpAndSettle();
    }
  }
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder f) async {
  await scrollTo(tester, f);
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('without Firebase, Fantasy Mode explains that login is not set up', (tester) async {
    await startApp(tester);
    expect(find.text('FANTASY MODE'), findsOneWidget);
    expect(find.textContaining('Login is not set up'), findsOneWidget);
    expect(find.text('Sign in'), findsNothing);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Login not set up'), findsOneWidget);
  });

  testWidgets('sign in, then the season total and races come from the server with the login token', (tester) async {
    final backend = await startApp(tester, auth: DevAuthService('tester'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Sign in'));
    expect(find.text('SIGN IN'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('email')), 'tester@example.com');
    await tester.enterText(find.byKey(const Key('password')), 'secret12');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Sign in'));

    expect(find.text('SEASON TOTAL'), findsOneWidget);
    expect(find.text('67 pts'), findsWidgets); // fixture user: one scored race
    expect(find.textContaining('suggested teams: 67 pts'), findsOneWidget);
    expect(find.text('Abu Dhabi Grand Prix'), findsOneWidget);
    expect(backend.authHeaders, everyElement('Bearer dev:tester'));

    await tapVisible(tester, find.text('Sign out'));
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
  });

  testWidgets('suggested team, save and lock a replay race, then see the score', (tester) async {
    await startApp(tester, auth: DevAuthService('tester', true));
    await tapVisible(tester, find.text('Abu Dhabi Grand Prix'));
    expect(find.textContaining('Replay: this race already happened'), findsOneWidget);
    expect(find.text('Drivers 0/5 · Constructor 0/1 · Predicted 0 pts'), findsOneWidget);
    await scrollTo(tester, find.textContaining('Qualified P2, good recent form, won the last race.'));
    expect(find.textContaining('Qualified P2, good recent form, won the last race.'), findsOneWidget);
    await tester.drag(pageList, const Offset(0, 3000)); // back to the top
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('Suggested team'));
    expect(find.text('Drivers 5/5 · Constructor 1/1 · Predicted 95 pts'), findsOneWidget);
    expect(find.text('\$100M of \$100M'), findsOneWidget);

    await tester.tap(find.text('Save and lock team'));
    await tester.pumpAndSettle();
    expect(find.text('Save and lock?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save and lock'));
    await tester.pumpAndSettle();

    expect(find.text('YOUR POINTS'), findsOneWidget);
    expect(find.text('67 pts'), findsOneWidget);
    expect(find.text('Same score as the suggested team (67 pts).'), findsOneWidget);
    expect(find.textContaining('your team is locked'), findsOneWidget);
  });

  testWidgets('team rules in the picker: budget and at most 5 drivers', (tester) async {
    await startApp(tester, auth: DevAuthService('tester', true));
    await tapVisible(tester, find.text('Abu Dhabi Grand Prix'));
    // The five most likely drivers plus Mercedes cost more than the budget
    for (final name in ['ANDREA KIMI ANTONELLI', 'GEORGE RUSSELL', 'MAX VERSTAPPEN', 'ISACK HADJAR', 'OSCAR PIASTRI']) {
      await tapVisible(tester, find.text(name));
    }
    expect(find.text('Pick a constructor'), findsOneWidget);
    await tapVisible(tester, find.text('MERCEDES'));
    expect(find.text('Over budget by \$32M'), findsOneWidget);
    final save = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save and lock team'));
    expect(save.onPressed, isNull);

    await tapVisible(tester, find.text('LANDO NORRIS'));
    expect(find.text('You already have 5 drivers. Remove one first.'), findsOneWidget);
  });

  testWidgets('how it works explains prices, scoring and locking', (tester) async {
    await startApp(tester);
    await tapVisible(tester, find.text('HOW IT WORKS'));
    expect(find.text('PRICES'), findsOneWidget);
    await scrollTo(tester, find.text('P1: 25'));
    expect(find.text('P1: 25'), findsOneWidget);
    await scrollTo(tester, find.textContaining('1 point for every place gained'));
    expect(find.textContaining('1 point for every place gained'), findsOneWidget);
    await scrollTo(tester, find.text('WHEN PICKS LOCK'));
    expect(find.textContaining('Picks lock when the race starts'), findsOneWidget);
    expect(find.textContaining('not the official F1 game'), findsOneWidget);
  });

  test('money format', () {
    expect(money(100), '\$100M');
    expect(money(20.5), '\$20.5M');
  });
}
