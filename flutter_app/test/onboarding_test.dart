// First-launch introduction (redesign v2, step 7): three skippable steps shown once,
// reopened from Profile. Fake backend, phone-sized screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/main.dart';
import 'package:pole_position/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';
import 'widget_test.dart' show usePhoneScreen, startApp, pressBack;

Future<void> startFirstLaunch(WidgetTester tester) async {
  usePhoneScreen(tester);
  await tester.pumpWidget(PolePositionApp(api: FakeBackend().api, showIntro: true));
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).hitTestable().last);
  await tester.pumpAndSettle();
}

Future<SharedPreferences> prefs() => SharedPreferences.getInstance();

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('first launch: level, favourites, how predictions work, Start', (tester) async {
    await startFirstLaunch(tester);
    expect(find.text('HOW WELL DO YOU KNOW F1?'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);

    await tap(tester, 'EXPERT');
    expect((await prefs()).getString('experience_level'), 'expert');
    await tap(tester, 'Next');

    expect(find.text('PICK YOUR FAVOURITE DRIVER AND TEAM'), findsOneWidget);
    await tester.tap(find.byTooltip('Max Verstappen'));
    await tester.pumpAndSettle();
    expect((await prefs()).getString('favourite_driver'), 'VER');
    await tester.tap(find.byTooltip('Max Verstappen')); // tap again removes it
    await tester.pumpAndSettle();
    expect((await prefs()).getString('favourite_driver'), isNull);
    await tester.tap(find.byTooltip('Max Verstappen'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byTooltip('Mercedes'), 200, scrollable: find.byType(Scrollable).hitTestable().first);
    await tester.tap(find.byTooltip('Mercedes'));
    await tester.pumpAndSettle();
    expect((await prefs()).getString('favourite_team'), 'Mercedes');

    await tap(tester, 'Back'); // back to step 1 keeps the choice
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    await tap(tester, 'Next');
    await tap(tester, 'Next');
    expect(find.text('HOW PREDICTIONS WORK'), findsOneWidget);
    expect(find.text('Skip'), findsNothing); // last step: Start instead
    await tap(tester, 'Start');

    expect(find.text('HOW PREDICTIONS WORK'), findsNothing);
    expect(find.text('WHO WILL WIN?'), findsOneWidget); // Home
    expect((await prefs()).getBool(AppState.introDonePref), isTrue);
    // Expert: no "New to F1?" card on Home.
    await tester.drag(find.byType(Scrollable).hitTestable().first, const Offset(0, -3000)); // end of Home
    await tester.pumpAndSettle();
    expect(find.text('Full standings'), findsOneWidget); // last card reached
    expect(find.text('What is a Grand Prix weekend?'), findsNothing);
  });

  testWidgets('Skip closes the introduction and keeps beginner mode', (tester) async {
    await startFirstLaunch(tester);
    await tap(tester, 'Skip');
    expect(find.text('HOW WELL DO YOU KNOW F1?'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect((await prefs()).getBool(AppState.introDonePref), isTrue);
    expect((await prefs()).getString('experience_level'), isNull); // not chosen = beginner mode
  });

  testWidgets('Android back does not leave the introduction', (tester) async {
    await startFirstLaunch(tester);
    await pressBack(tester);
    expect(find.text('HOW WELL DO YOU KNOW F1?'), findsOneWidget);
  });

  testWidgets('"Show the introduction again" in Profile reopens it, and closing returns to Profile', (tester) async {
    await startApp(tester);
    expect(find.text('HOW WELL DO YOU KNOW F1?'), findsNothing); // tests and returning users: not shown
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('SHOW THE INTRODUCTION AGAIN'), 300,
        scrollable: find.byType(Scrollable).hitTestable().first);
    await tap(tester, 'SHOW THE INTRODUCTION AGAIN');
    expect(find.text('HOW WELL DO YOU KNOW F1?'), findsOneWidget);
    await tap(tester, 'Skip');
    expect(find.text('SHOW THE INTRODUCTION AGAIN'), findsOneWidget); // still on the Profile page
  });
}
