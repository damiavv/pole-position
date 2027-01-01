// Optional driver photos / team logos (assets/README.md): file names, and the
// initials fallback when no picture is bundled.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/widgets/avatars.dart';

Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  tearDown(() => AvatarImages.available = {});

  test('file names: driver code in capitals, team name in lower case with underscores', () {
    AvatarImages.available = {'assets/drivers/VER.png', 'assets/teams/red_bull_racing.png'};
    expect(AvatarImages.driver('VER'), 'assets/drivers/VER.png');
    expect(AvatarImages.driver('ver'), 'assets/drivers/VER.png');
    expect(AvatarImages.driver('HAM'), isNull); // no file: initials
    expect(AvatarImages.team('Red Bull Racing'), 'assets/teams/red_bull_racing.png');
    expect(AvatarImages.team('Mercedes'), isNull);
    expect(AvatarImages.team(null), isNull);
    expect(AvatarImages.teamSlug('Cadillac F1 Team'), 'cadillac_f1_team');
    expect(AvatarImages.teamSlug('Haas F1 Team'), 'haas_f1_team');
  });

  testWidgets('no picture bundled: initials avatar and team initials', (tester) async {
    await tester.pumpWidget(wrap(const Row(children: [
      DriverAvatar(code: 'VER', team: 'Red Bull Racing'),
      TeamBadge(team: 'Red Bull Racing'),
    ])));
    expect(find.text('VER'), findsOneWidget);
    expect(find.text('RBR'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('picture listed: photo and logo are used instead of initials', (tester) async {
    AvatarImages.available = {'assets/drivers/VER.png', 'assets/teams/red_bull_racing.png'};
    await tester.pumpWidget(wrap(const Row(children: [
      DriverAvatar(code: 'VER', team: 'Red Bull Racing', highlight: true),
      TeamBadge(team: 'Red Bull Racing'),
    ])));
    expect(find.byType(Image), findsNWidgets(2));
    expect(find.text('VER'), findsNothing);
    expect(find.bySemanticsLabel('VER'), findsOneWidget); // still read out by screen readers
  });
}
