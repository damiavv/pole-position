// Screen 7: Race analysis (includes the prototype's Race Results, 5.png).
import 'package:flutter/material.dart';

import '../../models/race.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/avatars.dart';
import '../../widgets/common.dart';
import '../../widgets/race_carousel.dart';
import '../../widgets/results_table.dart';
import '../nav.dart';
import 'driver_details_screen.dart';

class RaceAnalysisScreen extends StatefulWidget {
  const RaceAnalysisScreen({super.key});
  @override
  State<RaceAnalysisScreen> createState() => _RaceAnalysisScreenState();
}

class _RaceAnalysisScreenState extends State<RaceAnalysisScreen> {
  bool _gridView = false; // Results | Grid vs finish

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final race = s.race;
    return PageScaffold(
      title: 'Race analysis',
      trailing: SeasonPill(value: s.season, seasons: s.seasons, onChanged: s.setSeason),
      children: [
        const RaceCarousel(),
        const Gap(Space.lg),
        SegmentedTabs<bool>(
          value: _gridView,
          options: const {false: 'Results', true: 'Grid vs finish'},
          onChanged: (v) => setState(() => _gridView = v),
        ),
        const Gap(Space.md),
        if (race == null)
          const EmptyView(message: 'No races in this season yet.')
        else
          FutureView<RaceResults>(
            keys: [race.season, race.round],
            load: () => s.api.results(race.season, race.round),
            builder: (context, r) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.event.toUpperCase(), style: Theme.of(context).textTheme.titleLarge!.copyWith(fontSize: 16)),
              const Gap(Space.sm),
              _gridView ? _GridVsFinish(r: r) : _ResultsTable(r: r),
              const Gap(Space.md),
              const Text(
                  'Drivers who did not finish are listed in the position given in the data. DNS = did not start.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]),
          ),
      ],
    );
  }
}

class _ResultsTable extends StatelessWidget {
  const _ResultsTable({required this.r});
  final RaceResults r;
  @override
  Widget build(BuildContext context) {
    final fav = AppScope.of(context).favouriteDriver;
    return ResultsTable(
      columns: const [
        TableColumn('POS', flex: 3),
        TableColumn('DRIVER', flex: 6),
        TableColumn('TEAM', flex: 6),
        TableColumn('GRID', flex: 3, align: TextAlign.right),
        TableColumn('PTS', flex: 3, align: TextAlign.right),
      ],
      rows: [
        for (final e in r.results)
          TableRowData(
            [
              CellText(e.position == null ? 'DNS' : '${e.position}', bold: true),
              Row(children: [
                DriverAvatar(code: e.driver, team: e.team, size: 26),
                const Gap(6),
                Flexible(child: CellText(e.driver, bold: true)),
              ]),
              CellText(e.team, muted: true),
              CellText(gridLabel(e.gridPosition)),
              CellText(pts(e.points), bold: e.points > 0),
            ],
            highlight: e.driver == fav,
            semanticsLabel:
                '${e.position == null ? 'Did not start' : 'P${e.position}'}, ${e.driverName}, ${e.team}, grid ${gridLabel(e.gridPosition)}, ${pts(e.points)} points',
            onTap: () => push(context, DriverDetailsScreen(code: e.driver, season: r.season)),
          ),
      ],
    );
  }
}

String gridLabel(int? grid) => grid == null ? '–' : (grid == 0 ? 'PL' : '$grid');

class _GridVsFinish extends StatelessWidget {
  const _GridVsFinish({required this.r});
  final RaceResults r;
  @override
  Widget build(BuildContext context) {
    final field = r.results.length;
    return BlushCard(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
      radius: Radii.large,
      child: Column(children: [
        for (final (i, e) in r.results.indexed) ...[
          if (i > 0) const Divider(),
          _row(e, field),
        ],
        const Gap(Space.sm),
        const Text('PL = pit-lane start (counted as the back of the grid).',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
      ]),
    );
  }

  Widget _row(ResultRow e, int field) {
    final grid = e.gridPosition == null ? null : (e.gridPosition == 0 ? field : e.gridPosition!);
    final change = (grid == null || e.position == null) ? null : grid - e.position!;
    final (icon, color, text) = switch (change) {
      null => (Icons.remove_rounded, AppColors.textSecondary, '–'),
      > 0 => (Icons.arrow_upward_rounded, const Color(0xFF1E7B34), '+$change'),
      < 0 => (Icons.arrow_downward_rounded, AppColors.warning, '$change'),
      _ => (Icons.remove_rounded, AppColors.textSecondary, '0'),
    };
    return Semantics(
      label: '${e.driverName}: grid ${gridLabel(e.gridPosition)}, finished ${e.position ?? 'did not start'}, '
          '${change == null ? '' : change >= 0 ? 'gained $change' : 'lost ${-change}'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          DriverAvatar(code: e.driver, team: e.team, size: 32),
          const Gap(Space.md),
          Expanded(
            child: Text(e.driverName.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          Text('${gridLabel(e.gridPosition)} → ${e.position == null ? 'DNS' : 'P${e.position}'}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
          const Gap(Space.md),
          SizedBox(
            width: 52,
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Icon(icon, size: 16, color: color),
              Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
            ]),
          ),
        ]),
      ),
    );
  }
}
