// Screen 5: Driver details (design/DESIGN.md v2, 5.3): header, 4 tiles, finishing-position chart,
// "Compare with another driver", and the rest behind "Show details".
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/avatars.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/results_table.dart';
import '../nav.dart';
import 'compare_screen.dart';
import 'team_details_screen.dart';

class DriverDetailsScreen extends StatefulWidget {
  const DriverDetailsScreen({super.key, required this.code, this.season});
  final String code;
  final int? season; // null = the driver's latest season
  @override
  State<DriverDetailsScreen> createState() => _DriverDetailsScreenState();
}

class _DriverDetailsScreenState extends State<DriverDetailsScreen> {
  late int? _season = widget.season;
  bool _details = false; // "Show details" open

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<DriverDetails>(
      keys: [widget.code, _season],
      load: () => s.api.driver(widget.code, season: _season),
      wrapState: (child) => PageScaffold(title: widget.code, children: [child]),
      builder: (context, d) {
        final sel = d.selected;
        final team = sel?.teams.isNotEmpty == true ? sel!.teams.last : d.team;
        final fav = s.favouriteDriver == d.driver;
        return PageScaffold(
          title: d.driverName,
          trailing: SeasonPill(
            value: d.selectedSeason,
            seasons: [for (final x in d.seasons) x.season],
            onChanged: (v) => setState(() => _season = v),
          ),
          children: [
            Row(children: [
              DriverAvatar(code: d.driver, team: team, size: 64),
              const Gap(Space.lg),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  InkWell(
                    onTap: () => push(context, TeamDetailsScreen(team: team, season: d.selectedSeason)),
                    child: Text(sel?.teams.join(' / ') ?? team,
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  Text(
                      sel?.championshipPosition == null
                          ? '${d.selectedSeason}'
                          : 'P${sel!.championshipPosition} in the ${d.selectedSeason} championship',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                ]),
              ),
              IconButton(
                tooltip: fav ? 'Remove favourite driver' : 'Set as favourite driver',
                onPressed: () => s.setFavouriteDriver(fav ? null : d.driver),
                icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.primaryText, size: 30),
              ),
            ]),
            const Gap(Space.lg),
            if (sel != null)
              StatGrid(columns: 2, items: [
                ('Points', pts(sel.points)),
                ('Wins', '${sel.wins}'),
                ('Podiums', '${sel.podiums}'),
                ('Avg finish', num1(sel.avgFinish)),
              ]),
            const Gap(Space.md),
            StatChartCard(
              title: 'How has ${_surname(d.driverName)} finished this season?',
              subtitle: 'Position (P1 = best) in each race of ${d.selectedSeason}. Gaps = did not start.',
              child: _positionChart(d, qualifying: false),
            ),
            const Gap(Space.md),
            FilledButton.icon(
              onPressed: () => push(context, CompareScreen(season: d.selectedSeason, first: d.driver)),
              icon: const Icon(Icons.compare_arrows_rounded),
              label: const Text('Compare with another driver'),
            ),
            const Gap(Space.sm),
            OutlinedButton.icon(
              onPressed: () => setState(() => _details = !_details),
              icon: Icon(_details ? Icons.expand_less_rounded : Icons.expand_more_rounded),
              label: Text(_details ? 'Hide details' : 'Show details'),
            ),
            if (_details) ...[
              const Gap(Space.md),
              if (sel != null)
                StatGrid(columns: 2, items: [
                  ('Poles', '${sel.poles}'),
                  ('Avg grid', num1(sel.avgGrid)),
                  ('Best finish', sel.bestFinish == null ? '–' : 'P${sel.bestFinish}'),
                  ('Races', '${sel.races}'),
                ]),
              const SectionHeading('Results by round', top: Space.lg),
              _resultsTable(d),
              const Gap(Space.md),
              StatChartCard(
                title: 'Qualifying position by round',
                subtitle: 'P1 at the top',
                child: _positionChart(d, qualifying: true),
              ),
              const Gap(Space.md),
              StatChartCard(
                title: 'Points progression',
                subtitle: 'Cumulative Grand Prix points in ${d.selectedSeason}',
                child: SeriesLineChart(
                  minY: 0,
                  xLabel: (r) => _eventFor(d, r),
                  valueLabel: (v) => '${pts(v)} pts',
                  series: [
                    ChartSeries(
                      label: d.driver,
                      color: AppColors.primaryText,
                      spots: [for (final r in d.rounds) FlSpot(r.round.toDouble(), r.cumulativePoints)],
                    ),
                  ],
                ),
              ),
              const Gap(Space.md),
              StatChartCard(
                title: 'Wins, podiums and poles',
                subtitle: 'Per season (poles = qualified P1)',
                legend: ChartLegend(items: [
                  ('Wins', AppColors.primary, false),
                  ('Podiums', AppColors.success, false),
                  ('Poles', AppColors.warning, false),
                ]),
                child: GroupedBarChart(
                  labels: [for (final x in d.seasons) "'${x.season % 100}"],
                  series: [
                    ('Wins', AppColors.primary, [for (final x in d.seasons) x.wins.toDouble()]),
                    ('Podiums', AppColors.success, [for (final x in d.seasons) x.podiums.toDouble()]),
                    ('Poles', AppColors.warning, [for (final x in d.seasons) x.poles.toDouble()]),
                  ],
                ),
              ),
            ],
            const Gap(Space.md),
            Text(d.note, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        );
      },
    );
  }

  static String _surname(String name) => name.split(' ').last;

  Widget _positionChart(DriverDetails d, {required bool qualifying}) => SeriesLineChart(
        reversed: true,
        minY: 1,
        maxY: 20,
        xLabel: (r) => _eventFor(d, r),
        series: [
          ChartSeries(
            label: d.driver,
            color: AppColors.primaryText,
            spots: [
              for (final r in d.rounds)
                (qualifying ? r.qualifyingPosition : r.position) == null
                    ? FlSpot.nullSpot
                    : FlSpot(r.round.toDouble(),
                        (qualifying ? r.qualifyingPosition! : r.position!).toDouble().clamp(1, 20)),
            ],
          ),
        ],
      );

  Widget _resultsTable(DriverDetails d) {
    String p(int? v) => v == null ? '–' : '$v';
    return ResultsTable(
      columns: const [
        TableColumn('RD', flex: 2),
        TableColumn('RACE', flex: 7),
        TableColumn('QUALI', flex: 3, align: TextAlign.right),
        TableColumn('GRID', flex: 3, align: TextAlign.right),
        TableColumn('FIN', flex: 3, align: TextAlign.right),
        TableColumn('PTS', flex: 3, align: TextAlign.right),
      ],
      rows: [
        for (final r in d.rounds)
          TableRowData(
            [
              CellText('${r.round}', muted: true),
              CellText(r.event.replaceAll(' Grand Prix', ''), bold: true),
              CellText(p(r.qualifyingPosition)),
              CellText(r.gridPosition == 0 ? 'PL' : p(r.gridPosition)),
              CellText(r.position == null ? 'DNS' : '${r.position}', bold: true),
              CellText(pts(r.points), bold: r.points > 0),
            ],
            semanticsLabel: 'Round ${r.round}, ${r.event}: qualified ${p(r.qualifyingPosition)}, '
                'started ${r.gridPosition == 0 ? 'pit lane' : p(r.gridPosition)}, '
                'finished ${r.position ?? 'did not start'}, ${pts(r.points)} points',
          ),
      ],
    );
  }

  String _eventFor(DriverDetails d, int round) {
    for (final r in d.rounds) {
      if (r.round == round) return r.event;
    }
    return 'Round $round';
  }
}
