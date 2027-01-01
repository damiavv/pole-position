// Appearance setting (dark / light / same as device): Profile → Appearance. Fake backend, phone-sized screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/theme/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show startApp, pressBack;

Color scaffoldColour(WidgetTester tester) =>
    tester.widget<Scaffold>(find.byType(Scaffold).hitTestable().first).backgroundColor ??
    Theme.of(tester.element(find.byType(Scaffold).hitTestable().first)).scaffoldBackgroundColor;

Future<void> chooseAppearance(WidgetTester tester, String label) async {
  await tester.scrollUntilVisible(find.byTooltip('Change Appearance'), 200, scrollable: find.byType(Scrollable).hitTestable().first);
  // Bring the whole card into the middle of the screen (it may stop at the bottom edge).
  Scrollable.ensureVisible(tester.element(find.byTooltip('Change Appearance')), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Change Appearance'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => AppColors.brightness = Brightness.dark); // global token state: leave dark for other tests

  testWidgets('dark is the default; switching to light recolours the app and keeps your place', (tester) async {
    await startApp(tester);
    expect(AppColors.isDark, isTrue);
    expect(scaffoldColour(tester), const Color(0xFF121218));

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    await chooseAppearance(tester, 'Light');

    expect(AppColors.isDark, isFalse);
    expect(find.byTooltip('Change Appearance'), findsOneWidget); // still on the Profile page
    expect(find.text('Light'), findsOneWidget); // new value on the card
    expect(scaffoldColour(tester), const Color(0xFFF4F4F7));
    expect((await SharedPreferences.getInstance()).getString('theme_mode'), 'light');

    await pressBack(tester); // Home, now light too
    expect(find.text('WHO WILL WIN?'), findsOneWidget);
    expect(scaffoldColour(tester), const Color(0xFFF4F4F7));

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    await chooseAppearance(tester, 'Dark');
    expect(scaffoldColour(tester), const Color(0xFF121218));
  });

  testWidgets('a saved light setting is used when the app starts', (tester) async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'light'});
    await startApp(tester);
    expect(AppColors.isDark, isFalse);
    expect(scaffoldColour(tester), const Color(0xFFF4F4F7));
  });

  testWidgets('"Same as device" follows the phone setting', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    SharedPreferences.setMockInitialValues({'theme_mode': 'system'});
    await startApp(tester);
    expect(AppColors.isDark, isFalse);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark; // phone switches to dark
    await tester.pumpAndSettle();
    expect(AppColors.isDark, isTrue);
    expect(scaffoldColour(tester), const Color(0xFF121218));
  });
}
