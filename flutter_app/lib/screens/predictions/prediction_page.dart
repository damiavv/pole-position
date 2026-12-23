// Shared layout for prediction screens: title, race carousel, disclaimer and
// the prediction for the selected race.
import 'package:flutter/material.dart';

import '../../models/prediction.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common.dart';
import '../../widgets/race_carousel.dart';
import 'qualifying_screen.dart' show StageNote;

class PredictionPage extends StatelessWidget {
  const PredictionPage({super.key, required this.title, required this.builder, this.top});
  final String title;
  final Widget? top; // e.g. segmented control above the content
  final Widget Function(BuildContext context, RacePrediction p) builder;

  @override
  Widget build(BuildContext context) => PredictionLayout<RacePrediction>(
        title: title,
        // Race predictions are stage 2: they use the qualifying result.
        top: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const StageNote(stage: 2),
          if (top != null) ...[const Gap(Space.md), top!],
        ]),
        load: (s, season, round) => s.api.predict(season, round),
        builder: builder,
      );
}

/// Same layout for any prediction type (race or qualifying).
class PredictionLayout<T extends PredictionHeader> extends StatelessWidget {
  const PredictionLayout({super.key, required this.title, required this.load, required this.builder, this.top});
  final String title;
  final Widget? top;
  final Future<T> Function(AppState s, int season, int round) load;
  final Widget Function(BuildContext context, T p) builder;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final race = s.race;
    return PageScaffold(
      title: title,
      trailing: SeasonPill(value: s.season, seasons: s.seasons, onChanged: s.setSeason),
      children: [
        const RaceCarousel(),
        const Gap(Space.md),
        const DisclaimerBanner(),
        const Gap(Space.md),
        if (top != null) ...[top!, const Gap(Space.md)],
        if (race == null)
          const EmptyView(message: 'No races in this season yet.')
        else
          FutureView<T>(
            keys: [race.season, race.round],
            load: () => load(s, race.season, race.round),
            builder: (context, p) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(p.event.toUpperCase(), style: Theme.of(context).textTheme.titleLarge!.copyWith(fontSize: 16)),
              const Gap(Space.sm),
              builder(context, p),
              const Gap(Space.md),
              Text(
                p.unseenSeason
                    ? 'Unseen season: the models were trained on 2021–2025 and never saw ${p.season} races, '
                        'so this prediction is a fair test of the models.'
                    : 'This race is part of the data the models were trained on (2021–2025), so its prediction '
                        'looks more accurate than a prediction for a new race would be.',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
            ]),
          ),
      ],
    );
  }
}
