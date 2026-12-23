// Unit tests for small helper functions: number formatting, event names,
// team colours and the plain-words prediction reason.
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/models/prediction.dart';
import 'package:pole_position/models/race.dart';
import 'package:pole_position/screens/predictions/insights_screen.dart';
import 'package:pole_position/theme/app_colors.dart';
import 'package:pole_position/theme/glossary.dart';
import 'package:pole_position/widgets/common.dart';

PredictedDriver driverWith(PredictionInputs inputs) => PredictedDriver(
      rank: 1, driver: 'NOR', driverName: 'Lando Norris', team: 'McLaren',
      gridPosition: inputs.gridPosition, qualifyingPosition: inputs.qualifyingPosition,
      winnerChance: 0.4, podiumChance: 0.8, inputs: inputs,
    );

void main() {
  group('number formatting', () {
    test('pct shows one decimal and hides tiny values', () {
      expect(pct(0.4295), '43.0%');
      expect(pct(0.0), '0.0%');
      expect(pct(0.0004), '<0.1%');
      expect(pct(1), '100.0%');
    });
    test('pts drops .0 for whole points', () {
      expect(pts(394), '394');
      expect(pts(12.5), '12.5');
    });
    test('num1 shows a dash for missing values', () {
      expect(num1(null), '–');
      expect(num1(8.0476), '8.0');
    });
  });

  test('event names are shortened for cards', () {
    expect(shortEventName('Abu Dhabi Grand Prix'), 'ABU DHABI GP');
    expect(const Race(season: 2026, round: 9, event: 'Barcelona Grand Prix').countryCode, 'ES');
    expect(const Race(season: 2026, round: 1, event: 'Unknown Race').countryCode, isNull);
  });

  test('team colours include the 2026 teams and have a fallback', () {
    expect(AppColors.team('Audi'), const Color(0xFF9B1B30));
    expect(AppColors.team('Cadillac F1 Team'), const Color(0xFF3C3C3C));
    expect(AppColors.team('Not A Team'), AppColors.textSecondary);
  });

  test('very dark team colours are lightened for stripes and lines on dark cards', () {
    final cadillac = AppColors.teamOnDark('Cadillac F1 Team');
    expect(cadillac.computeLuminance(), greaterThan(AppColors.team('Cadillac F1 Team').computeLuminance()));
    expect(AppColors.teamOnDark('McLaren'), AppColors.team('McLaren')); // bright colours unchanged
  });

  test('every glossary term has a one-sentence explanation', () {
    for (final e in Glossary.terms.entries) {
      expect(e.value, endsWith('.'), reason: e.key);
    }
    expect(Glossary.explain('Pole position'), contains('fastest qualifying lap'));
  });

  group('prediction reason', () {
    test('qualifying, form and last win', () {
      final d = driverWith(const PredictionInputs(
          gridPosition: 2, qualifyingPosition: 2, previousFinish: 1, recentAvgFinish: 1.7));
      expect(reasonFor(d), 'Qualified P2, strong recent form, won the last race.');
    });
    test('grid penalty is mentioned', () {
      final d = driverWith(const PredictionInputs(gridPosition: 19, qualifyingPosition: 4, recentAvgFinish: 5));
      expect(reasonFor(d), 'Qualified P4, starts P19, good recent form.');
    });
    test('pit-lane start', () {
      final d = driverWith(const PredictionInputs(gridPosition: 0, qualifyingPosition: 20, recentAvgFinish: 12));
      expect(reasonFor(d), 'Qualified P20, starts from the pit lane, weak recent form.');
    });
    test('first race of the season has no form yet', () {
      final d = driverWith(const PredictionInputs(gridPosition: 1, qualifyingPosition: 1));
      expect(reasonFor(d), 'Qualified P1, no races yet this season.');
    });
  });
}
