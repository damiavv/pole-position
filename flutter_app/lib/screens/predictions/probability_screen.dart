// Screen 12: Probability visualization (prototype 8.png, changed).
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

class ProbabilityScreen extends StatefulWidget {
  const ProbabilityScreen({super.key, this.podium = false});
  final bool podium;
  @override
  State<ProbabilityScreen> createState() => _ProbabilityScreenState();
}

class _ProbabilityScreenState extends State<ProbabilityScreen> {
  late bool _podium = widget.podium;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PredictionPage(
      title: 'Probability visualization',
      top: SegmentedTabs<bool>(
        value: _podium,
        options: const {false: 'Winner', true: 'Podium'},
        onChanged: (v) => setState(() => _podium = v),
      ),
      builder: (context, p) {
        final list = _podium ? p.byPodiumChance : p.drivers;
        double value(PredictedDriver d) => _podium ? d.podiumChance : d.winnerChance;
        // Winner bars are scaled to the top driver so small differences are visible;
        // podium bars use the full 0–100% scale.
        final maxValue = _podium ? 1.0 : (list.isEmpty ? 1.0 : value(list.first));
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          BlushCard(
            radius: Radii.large,
            padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
            child: Column(children: [
              for (final (i, d) in list.indexed)
                ProbabilityBarRow(
                  rank: i + 1,
                  driver: d,
                  value: value(d),
                  maxValue: maxValue,
                  highlight: d.driver == s.favouriteDriver,
                  onTap: () => push(context, DriverDetailsScreen(code: d.driver, season: p.season)),
                ),
            ]),
          ),
          const Gap(Space.sm),
          Text(
            _podium
                ? 'Podium chance: the estimated chance of finishing in the top 3 (each between 0 and 100%). '
                    'Bars use a 0–100% scale.'
                : 'Winner chance: the estimated chance of winning. All drivers add up to 100%. '
                    'Bars are scaled to the most likely winner.',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ]);
      },
    );
  }
}
