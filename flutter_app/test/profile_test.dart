// Profile (redesign v2, step 6): experience level = Beginner mode, favourite
// confirmation, glossary. Fake backend, phone-sized screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/theme/glossary.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show startApp, pressBack, tapText;

Finder get pageList => find.byType(Scrollable).hitTestable().first;

Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Profile'));
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, String setting, String option) async {
  await tester.scrollUntilVisible(find.byTooltip('Change $setting'), 200, scrollable: pageList);
  // Bring the whole card into the middle of the screen (it may stop at the bottom edge).
  Scrollable.ensureVisible(tester.element(find.byTooltip('Change $setting')), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Change $setting'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('experience level: beginner mode shows "New to F1?" on Home, Expert hides it', (tester) async {
    await startApp(tester);
    await tester.scrollUntilVisible(find.text('What is a Grand Prix weekend?'), 300, scrollable: pageList);
    expect(find.text('What is a Grand Prix weekend?'), findsOneWidget); // not chosen yet = beginner mode

    await tester.drag(pageList, const Offset(0, 3000)); // back to the top for the avatar
    await tester.pumpAndSettle();
    await openProfile(tester);
    expect(find.text('Not chosen · Beginner mode on'), findsOneWidget);
    await choose(tester, 'Experience level', 'Expert');
    expect(find.text('Expert · Beginner mode off'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('experience_level'), 'expert');

    await pressBack(tester);
    await tester.drag(pageList, const Offset(0, -3000)); // to the end of Home
    await tester.pumpAndSettle();
    expect(find.text('CHAMPIONSHIP'), findsOneWidget);
    expect(find.text('What is a Grand Prix weekend?'), findsNothing);
  });

  testWidgets('a saved "New to F1" level keeps beginner mode on', (tester) async {
    SharedPreferences.setMockInitialValues({'experience_level': 'new'});
    await startApp(tester);
    await openProfile(tester);
    await tester.scrollUntilVisible(find.byTooltip('Change Experience level'), 200, scrollable: pageList);
    expect(find.text('New to F1 · Beginner mode on'), findsOneWidget);
  });

  testWidgets('choosing a favourite driver shows a confirmation', (tester) async {
    await startApp(tester);
    await openProfile(tester);
    await choose(tester, 'Favourite driver', 'Max Verstappen (Red Bull Racing)');
    expect(find.text('Favourite driver saved: Max Verstappen'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('favourite_driver'), 'VER');
  });

  testWidgets('glossary lists every help term', (tester) async {
    await startApp(tester);
    await openProfile(tester);
    await tapText(tester, 'GLOSSARY');
    expect(find.text('POLE POSITION'), findsOneWidget);
    expect(find.text(Glossary.explain('Pole position')), findsOneWidget);
    await tester.scrollUntilVisible(find.text('WIN CHANCE'), 300, scrollable: pageList);
    expect(find.text(Glossary.explain('Win chance')), findsOneWidget);
    expect(Glossary.terms, hasLength(13));
  });
}
