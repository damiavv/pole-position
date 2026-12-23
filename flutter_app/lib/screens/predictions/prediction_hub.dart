// Screen 9: Prediction hub (prototype 6.png, changed). The race is chosen once
// in the carousel and used by all prediction screens.
// Two stages: qualifying predictions (pole / top 10) are made before
// qualifying; race winner / podium predictions use the qualifying result.
import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/accordion.dart';
import '../../widgets/common.dart';
import '../../widgets/race_carousel.dart';
import '../nav.dart';
import 'history_screen.dart';
import 'insights_screen.dart';
import 'podium_screen.dart';
import 'probability_screen.dart';
import 'qualifying_screen.dart';
import 'race_winner_screen.dart';
import 'upcoming_screen.dart';

class PredictionHub extends StatelessWidget {
  const PredictionHub({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final race = s.race;
    return PageScaffold(
      title: 'Predictions',
      trailing: SeasonPill(value: s.season, seasons: s.seasons, onChanged: s.setSeason),
      children: [
        const RaceCarousel(),
        const Gap(Space.md),
        if (race != null)
          Text('Selected: ${race.event}, round ${race.round}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        const Gap(Space.lg),
        AccordionSection(title: 'Qualifying', icon: Icons.timer_rounded, children: [
          AccordionRow(
            text: 'Pole position',
            subtitle: 'Stage 1: predicted before qualifying',
            onTap: () => push(context, const QualifyingScreen()),
          ),
          AccordionRow(
            text: 'Top 10 in qualifying',
            subtitle: 'Stage 1: predicted before qualifying',
            onTap: () => push(context, const QualifyingScreen(top10: true)),
          ),
        ]),
        AccordionSection(title: 'Race outcome', icon: Icons.emoji_events_rounded, initiallyOpen: true, children: [
          AccordionRow(
            text: 'Race winner',
            subtitle: 'Stage 2: uses the qualifying result',
            onTap: () => push(context, const RaceWinnerScreen()),
          ),
          AccordionRow(
            text: 'Podium finish',
            subtitle: 'Stage 2: uses the qualifying result',
            onTap: () => push(context, const PodiumScreen()),
          ),
        ]),
        AccordionSection(title: 'Probability visualization', icon: Icons.stacked_bar_chart_rounded, children: [
          AccordionRow(
              text: 'Winner chances', onTap: () => push(context, const ProbabilityScreen(podium: false))),
          AccordionRow(
              text: 'Podium chances', onTap: () => push(context, const ProbabilityScreen(podium: true))),
        ]),
        AccordionSection(title: 'Prediction insights', icon: Icons.lightbulb_rounded, children: [
          AccordionRow(
            text: 'Why this prediction?',
            subtitle: 'What the model looked at and how accurate it is',
            onTap: () => push(context, const InsightsScreen()),
          ),
        ]),
        AccordionSection(title: 'Prediction history', icon: Icons.history_rounded, children: [
          AccordionRow(
            text: 'Saved predictions vs results',
            onTap: () => push(context, HistoryScreen(season: s.season!)),
          ),
        ]),
        AccordionSection(title: 'What-if tool', icon: Icons.science_rounded, children: [
          AccordionRow(
            text: 'What-if grid',
            subtitle: 'Not a real race: predict qualifying, then the race, for an imaginary extra race',
            onTap: () => push(context, const UpcomingScreen()),
          ),
        ]),
        const Gap(Space.sm),
        const DisclaimerBanner(),
      ],
    );
  }
}
