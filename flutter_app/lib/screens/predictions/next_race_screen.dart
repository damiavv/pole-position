// The next race (GET /upcoming, held in AppState.nextRace): the card with the top 3 for Home and
// Predict, and the full page with every driver. Before qualifying it shows the pole / top-10
// chances, after qualifying the winner / podium chances.
import 'package:flutter/material.dart';

import '../../models/next_race.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/broadcast.dart';
import '../../widgets/common.dart';
import '../../widgets/prediction_widgets.dart';
import '../../widgets/track_shape.dart';
import '../nav.dart';
import 'podium_screen.dart';
import 'qualifying_screen.dart';
import 'race_winner_screen.dart';

/// "IN 5 DAYS" / "TODAY" / "RACE STARTED".
class CountdownBadge extends StatelessWidget {
  const CountdownBadge(this.next, {super.key});
  final NextRace next;
  @override
  Widget build(BuildContext context) =>
      InfoBadge(next.countdown(DateTime.now()), color: AppColors.primaryStrong, textColor: AppColors.onPrimary);
}

/// "Race starts 7 Mar 2027, 12:00 (your time)", or what happens after the start.
class StartTimeText extends StatelessWidget {
  const StartTimeText(this.next, {super.key});
  final NextRace next;
  @override
  Widget build(BuildContext context) => Text(
        next.started(DateTime.now())
            ? 'The race has started. The result appears here a few hours after the finish.'
            : 'Race starts ${localTime(next.startTime)} (your time)',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
      );
}

/// Top 3 of the next race: win chances after qualifying, pole chances before it.
class NextPredictionCard extends StatelessWidget {
  const NextPredictionCard(this.next, {super.key});
  final NextRace next;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final race = next.prediction?.drivers.take(3).toList();
    final pole = next.qualifying.drivers.take(3).toList();
    return BlushCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardHeader(race != null ? 'Who will win?' : 'Who will take pole?',
            action: 'Full prediction', onAction: () => push(context, const NextRaceScreen())),
        if (race != null)
          for (final d in race)
            ProbabilityBarRow(
              rank: d.rank,
              driver: d,
              value: d.winnerChance,
              maxValue: race.first.winnerChance,
              highlight: d.driver == s.favouriteDriver,
            )
        else
          for (final d in pole)
            ProbabilityBarRow(
              rank: d.rank,
              driver: d,
              value: d.poleChance,
              maxValue: pole.first.poleChance,
              highlight: d.driver == s.favouriteDriver,
            ),
        const Gap(Space.xs),
        Row(children: [
          Flexible(
            child: Text(
              race != null
                  ? 'Win chance, using the qualifying result. Estimates, not guarantees.'
                  : 'Pole chance from earlier races. The winner and podium prediction appears after qualifying.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ),
          HelpIcon(race != null ? 'Win chance' : 'Pole position', size: 16),
        ]),
      ]),
    );
  }
}

enum _Tab { winner, podium, pole, top10 }

/// Every driver's chances for the next race.
class NextRaceScreen extends StatefulWidget {
  const NextRaceScreen({super.key});
  @override
  State<NextRaceScreen> createState() => _NextRaceScreenState();
}

class _NextRaceScreenState extends State<NextRaceScreen> {
  _Tab? _tab; // null = the first tab of the current stage

  @override
  Widget build(BuildContext context) {
    final next = AppScope.of(context).nextRace;
    if (next == null) {
      // The result came in while this page was open.
      return const PageScaffold(
          title: 'Next race', children: [EmptyView(message: 'There is no next race in the calendar yet.')]);
    }
    final race = next.prediction;
    final tab = _tab ?? (race != null ? _Tab.winner : _Tab.pole);
    return PageScaffold(title: 'Next race', children: [
      RaceHeader(race: next.race, badge: CountdownBadge(next)),
      const Gap(Space.sm),
      StartTimeText(next),
      const Gap(Space.md),
      const DisclaimerBanner(),
      const Gap(Space.md),
      SegmentedTabs<_Tab>(
        value: tab,
        options: race != null
            ? const {_Tab.winner: 'Winner', _Tab.podium: 'Podium', _Tab.pole: 'Pole', _Tab.top10: 'Top 10'}
            : const {_Tab.pole: 'Pole', _Tab.top10: 'Top 10'},
        onChanged: (t) => setState(() => _tab = t),
      ),
      const Gap(Space.md),
      switch (tab) {
        _Tab.winner when race != null => WinnerRanking(p: race),
        _Tab.podium when race != null => PodiumRanking(p: race),
        _Tab.top10 => Top10Ranking(p: next.qualifying),
        _ => PoleRanking(p: next.qualifying),
      },
      const Gap(Space.md),
      Text(
        tab == _Tab.winner || tab == _Tab.podium
            ? 'Predicted ${localTime(next.predictedAt!)}, from the qualifying order. Grid penalties are not '
                'included, because they are only known at the race.'
            : 'Made only from earlier races, with the drivers of the latest race. New or replaced drivers '
                'appear after qualifying.',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
    ]);
  }
}
