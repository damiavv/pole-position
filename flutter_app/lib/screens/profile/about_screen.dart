// Screen 17: About / methodology: a short plain-language explanation of the
// data, the two models, and their accuracy and limits (matches the FYP report).
import 'package:flutter/material.dart';

import '../../models/prediction.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common.dart';
import '../predictions/insights_screen.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PageScaffold(
      title: 'About',
      children: [
        FutureView<ModelInfo>(
          load: s.api.modelInfo,
          builder: (context, m) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _Section('The data',
                'Results of every Formula 1 Grand Prix from ${s.seasons.first} to ${s.seasons.last} (one row per '
                'driver per race), collected with the FastF1 Python library. It includes the qualifying position, '
                'grid position, finishing position and points. Sprint races are not included, so points totals are '
                'lower than the official championship.'),
            _Section('The predictions',
                'Before a race, the app estimates each driver\'s chance of winning and of finishing on the podium. '
                'It uses only information known before the race: qualifying and grid position, points so far this '
                'season, the previous finish and the average finish over the last three races.'),
            _Section('The models',
                'Winner: ${m.winnerModel}. Podium: ${m.podiumModel}. Both were chosen by comparing several models '
                'on earlier seasons (training on past seasons and testing on the next one), and then retrained on '
                '${m.trainedSeasons.first}–${m.trainedSeasons.last}. The chances are scaled so that winner chances '
                'add up to 100% in each race.'),
            if (m.qualifying != null)
              _Section('Qualifying (stage 1)',
                  'Before qualifying, two more models estimate each driver\'s chance of taking pole position '
                  '(${m.qualifying!.poleModel}) and of qualifying in the top 10 (${m.qualifying!.top10Model}). They use '
                  'recent qualifying results, form, points and the driver\'s results at the same circuit in earlier '
                  'seasons. Pole position is hard to predict; the top-10 prediction is more reliable.'),
            const SectionHeading('Accuracy', top: Space.md),
            AccuracyCard(m: m),
            const Gap(Space.md),
            const _Section('Limits',
                'Predictions are estimates, not guarantees. The models do not know about weather, crashes, '
                'penalties, car upgrades or strategy. Races from 2021–2025 were used to train the models, so their '
                'predictions look better than predictions for new races would be. Races from 2026 onwards were '
                'not used in training (unseen season). This app is not for betting.'),
          ]),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.text);
  final String title;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Space.md),
        child: BlushCard(
          radius: Radii.large,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title.toUpperCase(), style: Theme.of(context).textTheme.titleSmall),
            const Gap(Space.xs),
            Text(text, style: TextStyle(color: AppColors.textPrimary, fontSize: 13, height: 1.4)),
          ]),
        ),
      );
}
