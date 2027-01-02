// Screen 11: Podium finish (prototype 7.png, changed): "most likely podium"
// by podium chance, not exact P1/P2/P3 (the model does not predict the order).
import 'package:flutter/material.dart';

import '../../models/prediction.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common.dart';
import '../../widgets/prediction_widgets.dart';
import '../analytics/driver_details_screen.dart';
import '../nav.dart';
import 'prediction_page.dart';

class PodiumScreen extends StatelessWidget {
  const PodiumScreen({super.key});

  @override
  Widget build(BuildContext context) => PredictionPage(
        title: 'Podium finish',
        builder: (context, p) => PodiumRanking(p: p),
      );
}

class PodiumRanking extends StatelessWidget {
  const PodiumRanking({super.key, required this.p});
  final RacePrediction p;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ranked = p.byPodiumChance;
    final next = ranked.skip(3).toList(); // everyone after the most likely podium
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Gap(Space.sm),
      Center(
        child: Text('MOST LIKELY PODIUM',
            style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, letterSpacing: 2)),
      ),
      const Gap(Space.md),
      PodiumView(
        top3: ranked.take(3).toList(),
        onTap: (d) => push(context, DriverDetailsScreen(code: d.driver, season: s.statsSeason(p.season))),
      ),
      Container(height: 6, color: AppColors.background),
      const Gap(Space.md),
      Text(
        'The model estimates each driver\'s chance of finishing in the top 3. It does not predict '
        'the order on the podium, so the blocks are sorted by podium chance.',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
      const SectionHeading('All podium chances', top: Space.lg),
      BlushCard(
        radius: Radii.large,
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
        child: Column(children: [
          for (final (i, d) in next.indexed)
            ProbabilityBarRow(
              rank: i + 4,
              driver: d,
              value: d.podiumChance,
              highlight: d.driver == s.favouriteDriver,
              onTap: () => push(context, DriverDetailsScreen(code: d.driver, season: s.statsSeason(p.season))),
            ),
        ]),
      ),
      const Gap(Space.sm),
      Text('Podium chance: the estimated chance of finishing in the top 3, each between 0 and 100%. '
          'Bars use a 0–100% scale.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
    ]);
  }
}
