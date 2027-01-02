// Screen 9: Prediction hub (prototype 6.png, changed). The race is chosen once
// in the carousel and used by all prediction screens.
// Two stages: qualifying predictions (pole / top 10) are made before
// qualifying; race winner / podium predictions use the qualifying result.
// Redesign v2 (DESIGN.md 5.4): no accordions; one question card per option,
// in race-weekend order, each with a short preview and a link to the full page.
import 'package:flutter/material.dart';

import '../../models/prediction.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatars.dart';
import '../../widgets/broadcast.dart';
import '../../widgets/common.dart';
import '../../widgets/prediction_widgets.dart';
import '../../widgets/race_carousel.dart';
import '../../widgets/track_shape.dart';
import '../analytics/driver_details_screen.dart';
import '../nav.dart';
import 'history_screen.dart';
import 'insights_screen.dart';
import 'next_race_screen.dart';
import 'podium_screen.dart';
import 'qualifying_screen.dart';
import 'race_winner_screen.dart';
import 'upcoming_screen.dart';

class PredictionHub extends StatelessWidget {
  const PredictionHub({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final race = s.race;
    final next = s.nextRace;
    return PageScaffold(
      title: 'Predictions',
      trailing: SeasonPill(value: s.season, seasons: s.seasons, onChanged: s.setSeason),
      children: [
        // The next race first; the carousel below holds the races that already have a result.
        if (next != null) ...[
          const _StageLabel('NEXT RACE'),
          const Gap(Space.sm),
          RaceHeader(race: next.race, badge: CountdownBadge(next)),
          const Gap(Space.sm),
          StartTimeText(next),
          const Gap(Space.md),
          NextPredictionCard(next),
          const SectionHeading('Past races'),
        ],
        const RaceCarousel(),
        const Gap(Space.md),
        if (race != null) ...[
          RaceHeader(race: race),
          const Gap(Space.md),
          _PoleCard(season: race.season, round: race.round),
          const Gap(Space.md),
          _RaceCards(season: race.season, round: race.round),
        ],
        if (s.season != null) ...[
          const Gap(Space.md),
          _TrackRecordCard(season: s.season!),
        ],
        const Gap(Space.md),
        const _WhatIfCard(),
        const Gap(Space.md),
        const DisclaimerBanner(),
      ],
    );
  }
}

/// Small red line above a card title, e.g. "STAGE 1 · BEFORE QUALIFYING".
class _StageLabel extends StatelessWidget {
  const _StageLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text,
      style: TextStyle(color: AppColors.primaryText, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1));
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(color: AppColors.textSecondary, fontSize: 12));
}

// ---------- Stage 1: "Who will take pole?" ----------

class _PoleCard extends StatelessWidget {
  const _PoleCard({required this.season, required this.round});
  final int season, round;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<QualifyingPrediction>(
      keys: [season, round],
      load: () => s.api.predictQualifying(season, round),
      builder: (context, p) {
        final top = p.drivers.take(3).toList();
        final actual = p.drivers.where((d) => d.actualQualifyingPosition == 1).firstOrNull;
        return BlushCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const _StageLabel('STAGE 1 · BEFORE QUALIFYING'),
            CardHeader('Who will take pole?',
                action: 'Pole chances', onAction: () => push(context, const QualifyingScreen())),
            for (final d in top)
              ProbabilityBarRow(
                rank: d.rank,
                driver: d,
                value: d.poleChance,
                maxValue: top.first.poleChance,
                highlight: d.driver == s.favouriteDriver,
                caption: d.actualQualifyingPosition == null ? null : 'Qualified P${d.actualQualifyingPosition}',
                onTap: () => push(context, DriverDetailsScreen(code: d.driver, season: season)),
              ),
            if (actual != null) ...[
              const Gap(Space.xs),
              Text(
                actual.rank == 1
                    ? 'Result: ${actual.driverName} took pole, as predicted.'
                    : 'Result: ${actual.driverName} took pole (ranked ${actual.rank} here).',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
            const Gap(Space.xs),
            const _Note('Pole chance before qualifying (all drivers add up to 100%). Pole is hard to predict, '
                'so treat it as a rough guide.'),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => push(context, const QualifyingScreen(top10: true)),
                icon: const Icon(Icons.format_list_numbered_rounded, size: 18),
                label: const Text('Predicted top 10'),
              ),
            ),
          ]),
        );
      },
    );
  }
}

// ---------- Stage 2: win, podium, why ----------

class _RaceCards extends StatelessWidget {
  const _RaceCards({required this.season, required this.round});
  final int season, round;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<RacePrediction>(
      keys: [season, round],
      load: () => s.api.predict(season, round),
      builder: (context, p) {
        if (p.drivers.isEmpty) return const EmptyView(message: 'No drivers in this prediction.');
        final top = p.drivers.take(3).toList();
        final podium = p.byPodiumChance.take(3).toList();
        void open(String code) => push(context, DriverDetailsScreen(code: code, season: season));
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          BlushCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _StageLabel('STAGE 2 · AFTER QUALIFYING'),
              CardHeader('Who will win?',
                  action: 'All drivers', onAction: () => push(context, const RaceWinnerScreen())),
              for (final d in top)
                ProbabilityBarRow(
                  rank: d.rank,
                  driver: d,
                  value: d.winnerChance,
                  maxValue: top.first.winnerChance,
                  highlight: d.driver == s.favouriteDriver,
                  tag: chanceLabel(d.rank, d.winnerChance),
                  onTap: () => open(d.driver),
                ),
              Row(children: [
                const Flexible(child: _Note('Win chance, using the qualifying result. All drivers add up to 100%.')),
                HelpIcon('Win chance', size: 16),
              ]),
            ]),
          ),
          const Gap(Space.md),
          BlushCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _StageLabel('STAGE 2 · AFTER QUALIFYING'),
              CardHeader('Who will finish on the podium?',
                  action: 'Podium chances', onAction: () => push(context, const PodiumScreen())),
              const Gap(Space.sm),
              PodiumView(top3: podium, compact: true, onTap: (d) => open(d.driver)),
              const Gap(Space.sm),
              Row(children: [
                const Flexible(
                    child: _Note('Most likely podium: the 3 highest podium chances. The order on the podium '
                        'is not predicted.')),
                HelpIcon('Podium chance', size: 16),
              ]),
            ]),
          ),
          const Gap(Space.md),
          BlushCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CardHeader('Why?', action: 'See why', onAction: () => push(context, const InsightsScreen())),
              for (final d in top) _ReasonLine(d: d, onTap: () => open(d.driver)),
              const Gap(Space.xs),
              const _Note('Reasons come from the values the model uses: qualifying, grid, recent finishes and points.'),
            ]),
          ),
        ]);
      },
    );
  }
}

class _ReasonLine extends StatelessWidget {
  const _ReasonLine({required this.d, this.onTap});
  final PredictedDriver d;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.xs + 2),
          child: Row(children: [
            DriverAvatar(code: d.driver, team: d.team, size: 32, highlight: d.driver == AppScope.of(context).favouriteDriver),
            const Gap(Space.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.driverName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                Text(reasonFor(d), style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      );
}

// ---------- Track record ----------

class _TrackRecordCard extends StatelessWidget {
  const _TrackRecordCard({required this.season});
  final int season;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<PredictionHistory>(
      keys: [season],
      load: () => s.api.history(season),
      builder: (context, h) {
        final done = h.summary['races_with_result'] ?? 0;
        final won = h.summary['winner_correct'] ?? 0;
        final hits = h.summary['podium_hits'] ?? 0;
        final possible = h.summary['podium_possible'] ?? 0;
        return BlushCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CardHeader('Track record',
                action: 'Prediction history', onAction: () => push(context, HistoryScreen(season: season))),
            if (done == 0)
              _Note(h.races.isEmpty
                  ? 'No stored predictions for $season. The models learned from the 2021–2025 races, so '
                      'those seasons cannot test them fairly. Choose 2026 to see how they did on races they never saw.'
                  : 'No results yet for the stored $season predictions.')
            else ...[
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('$won/$done',
                    style: headingFont(color: AppColors.textPrimary, fontSize: 36, fontWeight: FontWeight.w700)),
                const Gap(Space.md),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('Our top pick won $won of $done races this season.',
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                ),
              ]),
              const Gap(Space.xs),
              _Note('$hits of $possible top-3 picks finished on the podium.'),
              if (h.unseenSeason) ...[
                const Gap(Space.sm),
                Row(children: [
                  InfoBadge('UNSEEN SEASON', color: AppColors.primaryStrong, textColor: AppColors.onPrimary),
                  const Gap(Space.sm),
                  const Expanded(child: _Note('The models never saw these races in training.')),
                ]),
              ],
            ],
          ]),
        );
      },
    );
  }
}

// ---------- What-if tool ----------

class _WhatIfCard extends StatelessWidget {
  const _WhatIfCard();
  @override
  Widget build(BuildContext context) => BlushCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CardHeader('Try it: change the grid',
              action: 'What-if grid', onAction: () => push(context, const UpcomingScreen())),
          InfoBadge('NOT A REAL RACE'),
          const Gap(Space.sm),
          const _Note('Predict qualifying for an imaginary extra race, use that order or move drivers '
              'around, then predict the race. Nothing is saved.'),
        ]),
      );
}
