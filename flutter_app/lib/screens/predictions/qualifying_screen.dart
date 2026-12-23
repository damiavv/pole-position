// Qualifying prediction (Feature 1): pole position and top-10 chances, made
// only from information available BEFORE qualifying (stage 1). The race
// winner / podium prediction uses the qualifying result (stage 2).
// GET /predict/qualifying/{season}/{round} and GET /model/info -> qualifying.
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

class QualifyingScreen extends StatefulWidget {
  const QualifyingScreen({super.key, this.top10 = false});
  final bool top10;
  @override
  State<QualifyingScreen> createState() => _QualifyingScreenState();
}

class _QualifyingScreenState extends State<QualifyingScreen> {
  late bool _top10 = widget.top10;

  @override
  Widget build(BuildContext context) {
    return PredictionLayout<QualifyingPrediction>(
      title: 'Qualifying',
      top: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const StageNote(stage: 1),
        const Gap(Space.md),
        SegmentedTabs<bool>(
          value: _top10,
          options: const {false: 'Pole', true: 'Top 10'},
          onChanged: (v) => setState(() => _top10 = v),
        ),
      ]),
      load: (s, season, round) => s.api.predictQualifying(season, round),
      builder: (context, p) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _top10 ? Top10Ranking(p: p) : PoleRanking(p: p),
        _QualifyingAccuracy(top10: _top10),
      ]),
    );
  }
}

/// Explains the two prediction stages. Stage 1 = before qualifying, stage 2 = after.
class StageNote extends StatelessWidget {
  const StageNote({super.key, required this.stage});
  final int stage;

  @override
  Widget build(BuildContext context) {
    final text = stage == 1
        ? 'Stage 1 · before qualifying: made only from earlier races (recent qualifying, form, points '
            'and this circuit in earlier seasons). After qualifying, the race winner and podium '
            'prediction (stage 2) uses the real qualifying order.'
        : 'Stage 2 · after qualifying: uses the qualifying order and starting grid of this race. '
            'Before qualifying, see the qualifying prediction (stage 1).';
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.surfaceRaised),
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(stage == 1 ? Icons.timer_outlined : Icons.flag_rounded, color: AppColors.textPrimary, size: 18),
        const Gap(Space.sm),
        Expanded(child: Text(text, style: const TextStyle(color: AppColors.textPrimary, fontSize: 12))),
      ]),
    );
  }
}

String? _qualified(QualifyingDriver d) =>
    d.actualQualifyingPosition == null ? null : 'Qualified P${d.actualQualifyingPosition}';

class PoleRanking extends StatelessWidget {
  const PoleRanking({super.key, required this.p});
  final QualifyingPrediction p;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (p.drivers.isEmpty) return const EmptyView(message: 'No drivers in this prediction.');
    final top = p.drivers.first;
    final rest = p.drivers.skip(1).toList();
    QualifyingDriver? actualPole;
    for (final d in p.drivers) {
      if (d.actualQualifyingPosition == 1) actualPole = d;
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      BlushCard(
        radius: Radii.large,
        onTap: () => push(context, DriverDetailsScreen(code: top.driver, season: p.season)),
        child: Row(children: [
          DriverAvatar(code: top.driver, team: top.team, size: 64, highlight: top.driver == s.favouriteDriver),
          const Gap(Space.lg),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('MOST LIKELY POLE',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
              Text(top.driverName.toUpperCase(), style: Theme.of(context).textTheme.titleMedium),
              Text(top.team, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              if (_qualified(top) != null)
                Text(_qualified(top)!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(pct(top.poleChance),
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 32, fontWeight: FontWeight.w700)),
            const Text('pole chance', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
          ]),
        ]),
      ),
      if (actualPole != null) ...[
        const Gap(Space.sm),
        Text(
          actualPole.driver == top.driver
              ? 'Result: ${actualPole.driverName} took pole, as predicted.'
              : 'Result: ${actualPole.driverName} took pole (ranked ${actualPole.rank} here).',
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
      const Gap(Space.md),
      BlushCard(
        radius: Radii.large,
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
        child: Column(children: [
          for (final d in rest)
            ProbabilityBarRow(
              rank: d.rank,
              driver: d,
              value: d.poleChance,
              maxValue: top.poleChance,
              caption: _qualified(d),
              highlight: d.driver == s.favouriteDriver,
              onTap: () => push(context, DriverDetailsScreen(code: d.driver, season: p.season)),
            ),
        ]),
      ),
      const Gap(Space.sm),
      const Text(
        'Pole chances of all drivers add up to 100%. Pole position is hard to predict before qualifying, '
        'so treat this as a rough guide; the top-10 prediction is more reliable.',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
    ]);
  }
}

class Top10Ranking extends StatelessWidget {
  const Top10Ranking({super.key, required this.p});
  final QualifyingPrediction p;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = p.byTop10Chance;
    if (list.isEmpty) return const EmptyView(message: 'No drivers in this prediction.');
    final predicted = list.take(10).toList();
    final hits = predicted.where((d) => (d.actualQualifyingPosition ?? 99) <= 10).length;

    Widget row(int i, QualifyingDriver d) => ProbabilityBarRow(
          rank: i + 1,
          driver: d,
          value: d.top10Chance,
          caption: _qualified(d),
          highlight: d.driver == s.favouriteDriver,
          onTap: () => push(context, DriverDetailsScreen(code: d.driver, season: p.season)),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (p.hasResult) ...[
        Text('Result: $hits of the predicted top 10 qualified in the top 10.',
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
        const Gap(Space.sm),
      ],
      BlushCard(
        radius: Radii.large,
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Padding(
            padding: EdgeInsets.only(top: Space.sm),
            child: Text('PREDICTED TOP 10',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
          ),
          for (final (i, d) in predicted.indexed) row(i, d),
          if (list.length > 10) ...[
            const Divider(color: AppColors.surfaceRaised, height: Space.lg),
            const Text('OUTSIDE THE PREDICTED TOP 10',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
            for (final (i, d) in list.skip(10).indexed) row(i + 10, d),
          ],
        ]),
      ),
      const Gap(Space.sm),
      const Text(
        'Top-10 chance: the estimated chance of qualifying in the top 10 (each between 0 and 100%). '
        'Bars use a 0–100% scale.',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
    ]);
  }
}

/// Test results of the qualifying model against the previous-race baseline.
class _QualifyingAccuracy extends StatelessWidget {
  const _QualifyingAccuracy({required this.top10});
  final bool top10;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<ModelInfo>(
      load: s.api.modelInfo,
      builder: (context, m) {
        final q = m.qualifying;
        if (q == null) return const SizedBox.shrink();
        final key = top10 ? 'top10' : 'pole';
        Widget block(String title, List<TestResult> rows) => Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                for (final r in rows)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(children: [
                      Expanded(
                        child: Text(r.isBaseline ? 'Previous-race order (baseline)' : r.model,
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      ),
                      Text('${r.correct} (${pct(r.rate)})',
                          style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w700)),
                    ]),
                  ),
              ]),
            );
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SectionHeading('How accurate is it?'),
          BlushCard(
            radius: Radii.large,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(
                top10
                    ? 'Top-10 precision: how many of the predicted top 10 really qualified in the top 10.'
                    : 'Pole hit rate: races where the most likely pole sitter really took pole.',
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
              ),
              const Gap(Space.sm),
              block('2025 test season', q.test2025[key] ?? const []),
              block('2026 unseen season', q.test2026[key] ?? const []),
            ]),
          ),
        ]);
      },
    );
  }
}
