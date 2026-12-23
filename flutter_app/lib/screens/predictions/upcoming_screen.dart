// Screen 15: Upcoming race / what-if grid (POST /predict/upcoming, save=false).
// There is no source of real upcoming qualifying results yet, so this screen
// is a what-if tool: an extra race after the last race in the data, with the
// same line-up. Drag drivers to set the qualifying order. What-if predictions
// are not saved, so they never appear in Prediction history.
// Two stages: 1) qualifying prediction from the line-up only
// (POST /predict/qualifying/upcoming), 2) race prediction from the qualifying order.
import 'package:flutter/material.dart';

import '../../models/prediction.dart';
import '../../models/race.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/avatars.dart';
import '../../widgets/common.dart';
import '../../widgets/prediction_widgets.dart';
import 'race_winner_screen.dart';

class UpcomingScreen extends StatelessWidget {
  const UpcomingScreen({super.key});

  Future<(Race, RaceResults)> _loadLastRace(AppState s) async {
    final season = s.latestSeason;
    final races = await s.api.races(season);
    final last = races.last;
    return (last, await s.api.results(season, last.round));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<(Race, RaceResults)>(
      load: () => _loadLastRace(s),
      wrapState: (child) => PageScaffold(title: 'What-if grid', children: [child]),
      builder: (context, data) => _WhatIf(last: data.$1, results: data.$2),
    );
  }
}

class _WhatIf extends StatefulWidget {
  const _WhatIf({required this.last, required this.results});
  final Race last;
  final RaceResults results;
  @override
  State<_WhatIf> createState() => _WhatIfState();
}

class _WhatIfState extends State<_WhatIf> {
  late List<ResultRow> _order;
  QualifyingPrediction? _quali; // stage 1
  RacePrediction? _prediction; // stage 2
  String? _error;
  Future<void> Function()? _retry; // the request that failed
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    // Start from the qualifying order of the last race.
    _order = [...widget.results.results]
      ..sort((a, b) => (a.qualifyingPosition ?? 99).compareTo(b.qualifyingPosition ?? 99));
    _prediction = null;
    _error = null;
  }

  Future<void> _predict() async {
    final s = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final p = await s.api.predictUpcoming(
        season: widget.last.season,
        round: widget.last.round + 1,
        event: 'What-if race',
        save: false,
        entries: [
          for (final (i, e) in _order.indexed)
            UpcomingEntry(driver: e.driver, driverName: e.driverName, team: e.team, qualifyingPosition: i + 1),
        ],
      );
      setState(() => _prediction = p);
    } catch (e) {
      setState(() {
        _error = '$e';
        _retry = _predict;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _predictQualifying() async {
    final s = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final q = await s.api.predictQualifyingUpcoming(
        season: widget.last.season,
        round: widget.last.round + 1,
        event: 'What-if race',
        entries: [for (final e in _order) LineupEntry(driver: e.driver, driverName: e.driverName, team: e.team)],
      );
      setState(() => _quali = q);
    } catch (e) {
      setState(() {
        _error = '$e';
        _retry = _predictQualifying;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Stage 1 -> stage 2: use the predicted qualifying order (by pole chance).
  void _usePredictedOrder() {
    final rank = {for (final d in _quali!.drivers) d.driver: d.rank};
    setState(() {
      _order.sort((a, b) => (rank[a.driver] ?? 99).compareTo(rank[b.driver] ?? 99));
      _prediction = null;
    });
  }

  void _move(int from, int to) {
    setState(() {
      final e = _order.removeAt(from);
      _order.insert(to, e);
      _prediction = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _prediction;
    final q = _quali;
    final s = AppScope.of(context);
    final buttonStyle = OutlinedButton.styleFrom(
      foregroundColor: AppColors.textPrimary,
      side: const BorderSide(color: AppColors.textPrimary),
      shape: const StadiumBorder(),
    );
    return PageScaffold(
      title: 'What-if grid',
      children: [
        const DisclaimerBanner(text: 'What-if tool: this is an imaginary race, not a real one. Real races and their '
            'predictions are in the race carousel.'),
        const Gap(Space.sm),
        const DisclaimerBanner(),
        const Gap(Space.md),
        Text(
          'An extra race after ${widget.last.event} ${widget.last.season}, with the same line-up. '
          'Form and points come from the ${widget.last.season} season. What-if results are not saved.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const SectionHeading('Stage 1 · before qualifying', top: Space.lg),
        const Text(
          'Predict qualifying from the line-up only (recent qualifying, form and points).',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const Gap(Space.sm),
        OutlinedButton.icon(
          onPressed: _busy ? null : _predictQualifying,
          style: buttonStyle,
          icon: const Icon(Icons.timer_outlined),
          label: const Text('Predict qualifying'),
        ),
        if (q != null && q.drivers.isNotEmpty) ...[
          const Gap(Space.md),
          Text(
            'Most likely pole: ${q.drivers.first.driverName} (${pct(q.drivers.first.poleChance)}). '
            'Pole is hard to predict; the top 10 is more reliable.',
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const Gap(Space.sm),
          BlushCard(
            radius: Radii.large,
            padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Padding(
                padding: EdgeInsets.only(top: Space.sm),
                child: Text('PREDICTED TOP 10 (TOP-10 CHANCE)',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
              ),
              for (final (i, d) in q.byTop10Chance.take(10).indexed)
                ProbabilityBarRow(
                  rank: i + 1,
                  driver: d,
                  value: d.top10Chance,
                  highlight: d.driver == s.favouriteDriver,
                ),
            ]),
          ),
          const Gap(Space.sm),
          OutlinedButton(
            onPressed: _busy ? null : _usePredictedOrder,
            style: buttonStyle,
            child: const Text('Use predicted order as qualifying order'),
          ),
        ],
        const SectionHeading('Stage 2 · after qualifying', top: Space.lg),
        const Text(
          'Drag drivers (or use the arrows) to set the qualifying order; the grid follows it. '
          'Then predict the race winner and podium.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const Gap(Space.md),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: _busy ? null : _predict,
              icon: _busy
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_graph_rounded),
              label: const Text('Predict'),
            ),
          ),
          const Gap(Space.sm),
          OutlinedButton(
            onPressed: _busy ? null : () => setState(_reset),
            style: buttonStyle,
            child: const Text('Reset'),
          ),
        ]),
        if (_error != null) ...[const Gap(Space.md), ErrorView(message: _error!, onRetry: _retry ?? _predict)],
        if (p != null) ...[
          const SectionHeading('Predicted chances', top: Space.lg),
          WinnerRanking(p: p),
          const SectionHeading('Most likely podium'),
          PodiumView(top3: p.byPodiumChance.take(3).toList()),
          Container(height: 6, color: AppColors.background),
        ],
        const SectionHeading('Qualifying order', top: Space.lg),
        Material(
          color: AppColors.surface,
          borderRadius: Radii.largeRadius,
          clipBehavior: Clip.antiAlias,
          child: ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: _order.length,
            onReorderItem: _move, // newIndex already adjusted for the removed item
            itemBuilder: (context, i) {
              final e = _order[i];
              return Container(
                key: ValueKey(e.driver),
                color: AppColors.surface,
                padding: const EdgeInsets.only(left: Space.lg),
                child: Row(children: [
                  SizedBox(
                    width: 34,
                    child: Text('P${i + 1}',
                        style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                  DriverAvatar(code: e.driver, team: e.team, size: 30),
                  const Gap(Space.sm),
                  Expanded(
                    child: Text(e.driverName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                  IconButton(
                    tooltip: 'Move ${e.driver} up',
                    visualDensity: VisualDensity.compact,
                    onPressed: i == 0 ? null : () => _move(i, i - 1),
                    color: AppColors.textPrimary,
                    disabledColor: AppColors.surfaceRaised,
                    icon: const Icon(Icons.keyboard_arrow_up_rounded),
                  ),
                  IconButton(
                    tooltip: 'Move ${e.driver} down',
                    visualDensity: VisualDensity.compact,
                    onPressed: i == _order.length - 1 ? null : () => _move(i, i + 1),
                    color: AppColors.textPrimary,
                    disabledColor: AppColors.surfaceRaised,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                  ReorderableDragStartListener(
                    index: i,
                    child: const Padding(
                      padding: EdgeInsets.all(Space.md),
                      child: Icon(Icons.drag_handle_rounded, color: AppColors.textSecondary),
                    ),
                  ),
                ]),
              );
            },
          ),
        ),
      ],
    );
  }
}
