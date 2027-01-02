// Screen 10: Race winner.
import 'package:flutter/material.dart';

import '../../models/prediction.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/avatars.dart';
import '../../widgets/common.dart';
import '../../widgets/prediction_widgets.dart';
import '../analytics/driver_details_screen.dart';
import '../nav.dart';
import 'prediction_page.dart';

class RaceWinnerScreen extends StatelessWidget {
  const RaceWinnerScreen({super.key});

  @override
  Widget build(BuildContext context) => PredictionPage(
        title: 'Race winner',
        builder: (context, p) => WinnerRanking(p: p),
      );
}

class WinnerRanking extends StatelessWidget {
  const WinnerRanking({super.key, required this.p});
  final RacePrediction p;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (p.drivers.isEmpty) return const EmptyView(message: 'No drivers in this prediction.');
    final top = p.drivers.first;
    final rest = p.drivers.skip(1).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      BlushCard(
        radius: Radii.large,
        onTap: () => push(context, DriverDetailsScreen(code: top.driver, season: s.statsSeason(p.season))),
        child: Row(children: [
          DriverAvatar(code: top.driver, team: top.team, size: 64, highlight: top.driver == s.favouriteDriver),
          const Gap(Space.lg),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('MOST LIKELY WINNER',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
              const Gap(Space.xs),
              const ChanceTag('Favourite'),
              const Gap(Space.xs),
              Text(top.driverName.toUpperCase(), style: Theme.of(context).textTheme.titleMedium),
              Text(top.team, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              Text(_startText(top), style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(pct(top.winnerChance),
                style: TextStyle(color: AppColors.textPrimary, fontSize: 32, fontWeight: FontWeight.w700)),
            Text('winner chance', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
          ]),
        ]),
      ),
      const Gap(Space.md),
      BlushCard(
        radius: Radii.large,
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
        child: Column(children: [
          for (final d in rest)
            ProbabilityBarRow(
              rank: d.rank,
              driver: d,
              value: d.winnerChance,
              maxValue: top.winnerChance,
              highlight: d.driver == s.favouriteDriver,
              tag: chanceLabel(d.rank, d.winnerChance),
              onTap: () => push(context, DriverDetailsScreen(code: d.driver, season: s.statsSeason(p.season))),
            ),
        ]),
      ),
      const Gap(Space.sm),
      Text('Winner chances of all drivers add up to 100%.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      const Gap(Space.xs),
      Text('Favourite = our top pick. Contender = 10% or more. Outside chance = under 10%. '
          'Bars are scaled to the favourite.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
    ]);
  }

  static String _startText(PredictedDriver d) {
    final g = d.gridPosition;
    final q = d.qualifyingPosition;
    final grid = g == null ? null : (g == 0 ? 'Starts from the pit lane' : 'Starts P$g');
    return [?grid, if (q != null) '${grid == null ? 'Q' : 'q'}ualified P$q'].join(' · ');
  }
}
