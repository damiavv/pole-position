// v2 shared widgets (design/DESIGN.md v2, section 6): position box, chance bar and "?" help.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/theme/app_colors.dart';
import 'package:pole_position/theme/app_theme.dart';
import 'package:pole_position/widgets/broadcast.dart';

Widget wrap(Widget child) => MaterialApp(theme: buildAppTheme(), home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('position box: red for P1–P3, dark otherwise, readable label', (tester) async {
    await tester.pumpWidget(wrap(const Row(children: [PositionBox(2), PositionBox(7), PositionBox(null)])));
    Color fill(int i) =>
        ((tester.widgetList<Container>(find.descendant(of: find.byType(PositionBox), matching: find.byType(Container)))
                        .elementAt(i)
                        .decoration)
                    as BoxDecoration)
            .color!;
    expect(fill(0), AppColors.primaryStrong);
    expect(fill(1), AppColors.surfaceRaised);
    expect(find.bySemanticsLabel('Position 2'), findsOneWidget);
    expect(find.bySemanticsLabel('No position'), findsOneWidget);
  });

  testWidgets('chance bar fills the given share of its width', (tester) async {
    await tester.pumpWidget(wrap(const SizedBox(width: 200, child: ChanceBar(fraction: 0.25))));
    final bar = tester.widget<FractionallySizedBox>(find.byType(FractionallySizedBox));
    expect(bar.widthFactor, 0.25);
  });

  testWidgets('"?" opens the glossary sentence and closes with Got it', (tester) async {
    await tester.pumpWidget(wrap(const HelpIcon('Pole position')));
    expect(tester.getSize(find.byType(IconButton)).height, greaterThanOrEqualTo(48)); // touch target
    await tester.tap(find.byType(HelpIcon));
    await tester.pumpAndSettle();
    expect(find.text('POLE POSITION'), findsOneWidget);
    expect(find.textContaining('fastest qualifying lap'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.textContaining('fastest qualifying lap'), findsNothing);
  });
}
