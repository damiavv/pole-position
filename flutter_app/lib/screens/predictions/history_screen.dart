// Screen 14: Prediction history. Only predictions saved before the race are
// shown; past races are never re-predicted with the current model.
import 'package:flutter/material.dart';

import '../../models/prediction.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.season});
  final int season;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late int _season = widget.season;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    // Saved predictions can also exist for a season after the data (e.g. the next season).
    final seasons = {...s.seasons, s.latestSeason + 1}.toList()..sort();
    return PageScaffold(
      title: 'History',
      trailing: SeasonPill(value: _season, seasons: seasons, onChanged: (v) => setState(() => _season = v)),
      children: [
        const DisclaimerBanner(),
        const Gap(Space.md),
        FutureView<PredictionHistory>(
          keys: [_season],
          load: () => s.api.history(_season),
          builder: (context, h) {
            if (h.races.isEmpty) {
              return EmptyView(
                icon: Icons.history_rounded,
                message: h.unseenSeason
                    ? 'No saved predictions for this season yet. Predictions made before a race will appear here.'
                    : 'No saved predictions for ${h.season}. The models were trained on 2021–2025 races, so these '
                        'seasons are not used to test them. See an unseen season (2026 onwards) instead.',
              );
            }
            final sm = h.summary;
            final done = sm['races_with_result'] ?? 0;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (h.unseenSeason) ...[
                _UnseenBanner(season: h.season),
                const Gap(Space.md),
              ],
              StatGrid(items: [
                ('Races predicted', '${sm['races_predicted'] ?? 0}'),
                ('Winner correct', done == 0 ? '–' : '${sm['winner_correct']}/$done'),
                ('Podium hits', done == 0 ? '–' : '${sm['podium_hits']}/${sm['podium_possible']}'),
              ]),
              const Gap(Space.md),
              for (final r in h.races) Padding(padding: const EdgeInsets.only(bottom: Space.md), child: _HistoryCard(r: r)),
              Text(h.note, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]);
          },
        ),
      ],
    );
  }
}

/// Explains that this season was not used to train the models.
class _UnseenBanner extends StatelessWidget {
  const _UnseenBanner({required this.season});
  final int season;
  @override
  Widget build(BuildContext context) => BlushCard(
        radius: Radii.large,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _Badge(),
          const Gap(Space.sm),
          Text(
            'The models were trained on 2021–2025 and never saw $season races. Each prediction uses only '
            'information available before the race: earlier results, qualifying and the starting grid. '
            'It was stored once and is never recalculated.',
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
          ),
        ]),
      );
}

class _Badge extends StatelessWidget {
  const _Badge();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: AppColors.primaryStrong, borderRadius: BorderRadius.circular(999)),
        child: const Text('UNSEEN SEASON',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
      );
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.r});
  final HistoryRace r;

  @override
  Widget build(BuildContext context) {
    final at = r.predictedAt;
    final date = at == null
        ? ''
        : '${at.day.toString().padLeft(2, '0')}/${at.month.toString().padLeft(2, '0')}/${at.year} '
            '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
    // Backfilled predictions were generated after the race, from pre-race information only.
    final when = r.backfilled ? 'From pre-race data · generated $date' : 'Saved before the race · $date';
    return BlushCard(
      radius: Radii.large,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('R${r.round} · ${r.event.toUpperCase()}', style: Theme.of(context).textTheme.titleSmall)),
          if (r.unseenSeason) const _Badge(),
        ]),
        Text(when, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        const Gap(Space.sm),
        _line('Predicted winner', '${r.winnerDriver} (${pct(r.winnerChance)})', r.winnerCorrect),
        _line('Predicted podium', r.podium.join(', '), null,
            trailing: r.podiumHits == null ? null : '${r.podiumHits}/3'),
        const Gap(Space.xs),
        if (r.hasResult)
          Text('Result: ${r.actualWinner ?? '–'} won · podium ${r.actualPodium.join(', ')}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))
        else
          const Text('Awaiting result', style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontStyle: FontStyle.italic)),
      ]),
    );
  }

  Widget _line(String label, String value, bool? correct, {String? trailing}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          SizedBox(width: 130, child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))),
          Expanded(
            child: Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
          if (correct != null)
            Icon(correct ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: correct ? AppColors.success : AppColors.primaryText,
                size: 20,
                semanticLabel: correct ? 'correct' : 'wrong'),
          if (trailing != null)
            Text(trailing, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
        ]),
      );
}
