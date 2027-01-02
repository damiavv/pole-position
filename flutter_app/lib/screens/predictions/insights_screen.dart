// Screen 13: Prediction insights: why this prediction, what the model looks
// at, and how accurate it is (from GET /model/info).
import 'package:flutter/material.dart';

import '../../models/prediction.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/avatars.dart';
import '../../widgets/common.dart';
import '../../widgets/race_carousel.dart';
import '../../widgets/track_shape.dart';

/// One plain-words line explaining a driver's prediction.
String reasonFor(PredictedDriver d) {
  final i = d.inputs;
  final parts = <String>[];
  if (i.qualifyingPosition != null) parts.add('Qualified P${i.qualifyingPosition}');
  final g = i.gridPosition;
  if (g == 0) {
    parts.add('starts from the pit lane');
  } else if (g != null && g != i.qualifyingPosition) {
    parts.add('starts P$g');
  }
  final f = i.recentAvgFinish;
  if (f == null) {
    parts.add('no races yet this season');
  } else if (f <= 3) {
    parts.add('strong recent form');
  } else if (f <= 6) {
    parts.add('good recent form');
  } else if (f > 10) {
    parts.add('weak recent form');
  } else {
    parts.add('mid-field recent form');
  }
  if (i.previousFinish == 1) parts.add('won the last race');
  final s = parts.join(', ');
  return s.isEmpty ? '' : '${s[0].toUpperCase()}${s.substring(1)}.';
}

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final race = s.race;
    return PageScaffold(
      title: 'Insights',
      trailing: SeasonPill(value: s.season, seasons: s.seasons, onChanged: s.setSeason),
      children: [
        const RaceCarousel(),
        const Gap(Space.md),
        if (race != null) ...[RaceHeader(race: race), const Gap(Space.md)],
        const DisclaimerBanner(),
        if (race != null) ...[
          const SectionHeading('Why this prediction?', top: Space.lg),
          FutureView<RacePrediction>(
            keys: [race.season, race.round],
            load: () => s.api.predict(race.season, race.round),
            builder: (context, p) => Column(children: [
              for (final d in p.drivers.take(3))
                Padding(padding: const EdgeInsets.only(bottom: Space.md), child: _WhyCard(d: d)),
            ]),
          ),
        ],
        FutureView<ModelInfo>(
          load: s.api.modelInfo,
          builder: (context, m) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionHeading('What the model looks at', top: Space.md),
            _ImportanceCard(m: m),
            const SectionHeading('How accurate is it?'),
            AccuracyCard(m: m),
          ]),
        ),
      ],
    );
  }
}

class _WhyCard extends StatelessWidget {
  const _WhyCard({required this.d});
  final PredictedDriver d;

  @override
  Widget build(BuildContext context) {
    final i = d.inputs;
    String pos(int? v) => v == null ? 'none yet' : (v == 0 ? 'pit lane' : 'P$v');
    final facts = [
      ('Qualifying', pos(i.qualifyingPosition)),
      ('Grid', pos(i.gridPosition)),
      ('Previous race', pos(i.previousFinish)),
      ('Avg finish (last 3)', i.recentAvgFinish == null ? 'none yet' : 'P${i.recentAvgFinish!.toStringAsFixed(1)}'),
      ('Driver points before', i.driverPointsBefore == null ? '–' : pts(i.driverPointsBefore!)),
      ('Team points before', i.constructorPointsBefore == null ? '–' : pts(i.constructorPointsBefore!)),
    ];
    return BlushCard(
      radius: Radii.large,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          DriverAvatar(code: d.driver, team: d.team, size: 40),
          const Gap(Space.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${d.rank}. ${d.driverName.toUpperCase()}', style: Theme.of(context).textTheme.titleSmall),
              Text('Winner ${pct(d.winnerChance)} · Podium ${pct(d.podiumChance)}',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]),
          ),
        ]),
        const Gap(Space.sm),
        Text(reasonFor(d), style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
        const Gap(Space.sm),
        Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          for (final (label, value) in facts)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(8)),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '$label: ', style: TextStyle(color: AppColors.textSecondary)),
                TextSpan(text: value, style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
              ]), style: const TextStyle(fontSize: 12)),
            ),
        ]),
      ]),
    );
  }
}

class _ImportanceCard extends StatelessWidget {
  const _ImportanceCard({required this.m});
  final ModelInfo m;
  @override
  Widget build(BuildContext context) {
    // Both models agree on the top 4 (DESIGN.md / ML report); show the winner model's order.
    final order = (m.importance['winner'] ?? const <String>[]).take(4).toList();
    return BlushCard(
      radius: Radii.large,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          'The ${m.winnerModel} (winner) and ${m.podiumModel} (podium) models use 8 pre-race values. '
          'The most important, from most to least:',
          style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
        ),
        const Gap(Space.sm),
        for (final (i, f) in order.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                child: Text('${i + 1}',
                    style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 12)),
              ),
              const Gap(Space.sm),
              Text(featureLabels[f] ?? f,
                  style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
            ]),
          ),
        const Gap(Space.sm),
        Text('Points before the race add little, and the "no history" flags almost nothing.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      ]),
    );
  }
}

/// 2025 test results vs the grid-position baseline, in plain language.
class AccuracyCard extends StatelessWidget {
  const AccuracyCard({super.key, required this.m});
  final ModelInfo m;

  @override
  Widget build(BuildContext context) {
    Widget block(String title, List<TestResult> rows) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title.toUpperCase(), style: Theme.of(context).textTheme.titleSmall),
        const Gap(Space.xs),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              Expanded(
                child: Text(r.isBaseline ? 'Grid rule (baseline)' : r.model,
                    style: TextStyle(
                        color: AppColors.textPrimary, fontSize: 13, fontWeight: r.isBaseline ? FontWeight.w400 : FontWeight.w600)),
              ),
              Text('${r.correct}  (${(r.rate * 100).toStringAsFixed(1)}%)',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
            ]),
          ),
      ]);
    }

    return BlushCard(
      radius: Radii.large,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Tested on the 24 races of 2025 (models trained on 2021–2024):',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
        const Gap(Space.md),
        block('Winner: top pick won', m.test['winner'] ?? const []),
        const Gap(Space.md),
        block('Podium: top 3 picks on the podium', m.test['podium'] ?? const []),
        const Gap(Space.md),
        Text(
          'In 2025 the simple grid rule (the driver starting first wins; the first three on the grid make the '
          'podium) was right slightly more often than the models. In the earlier test seasons (2022–2024) the '
          'models were slightly better. The difference is small, and 24 races is a small test.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ]),
    );
  }
}
