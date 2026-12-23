// Screen 5: Driver details (prototype 3.png, improved).
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/avatars.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../nav.dart';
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
  bool _qualifying = false; // Qualifying | Race toggle for the position chart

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
                        style: const TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  Text(
                      sel?.championshipPosition == null
                          ? '${d.selectedSeason}'
                          : 'P${sel!.championshipPosition} in the ${d.selectedSeason} championship',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                ]),
              ),
              IconButton(
                tooltip: fav ? 'Remove favourite driver' : 'Set as favourite driver',
                onPressed: () => s.setFavouriteDriver(fav ? null : d.driver),
                icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.primary, size: 30),
              ),
            ]),
            const Gap(Space.lg),
            if (sel != null)
              StatGrid(items: [
                ('Points', pts(sel.points)),
                ('Wins', '${sel.wins}'),
                ('Podiums', '${sel.podiums}'),
                ('Poles', '${sel.poles}'),
                ('Avg finish', num1(sel.avgFinish)),
                ('Avg grid', num1(sel.avgGrid)),
              ]),
            const Gap(Space.lg),
            SegmentedTabs<bool>(
              value: _qualifying,
              options: const {true: 'Qualifying', false: 'Race'},
              onChanged: (v) => setState(() => _qualifying = v),
            ),
            const Gap(Space.md),
            StatChartCard(
              title: _qualifying ? 'Qualifying position by round' : 'Finishing position by round',
              subtitle: _qualifying ? 'P1 at the top' : 'P1 at the top. Missing points = did not start.',
              child: SeriesLineChart(
                reversed: true,
                minY: 1,
                maxY: 20,
                xLabel: (r) => _eventFor(d, r),
                series: [
                  ChartSeries(
                    label: d.driver,
                    color: AppColors.primary,
                    spots: [
                      for (final r in d.rounds)
                        (_qualifying ? r.qualifyingPosition : r.position) == null
                            ? FlSpot.nullSpot
                            : FlSpot(r.round.toDouble(),
                                (_qualifying ? r.qualifyingPosition! : r.position!).toDouble().clamp(1, 20)),
                    ],
                  ),
                ],
              ),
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
                    color: AppColors.primary,
                    spots: [for (final r in d.rounds) FlSpot(r.round.toDouble(), r.cumulativePoints)],
                  ),
                ],
              ),
            ),
            const Gap(Space.md),
            StatChartCard(
              title: 'Wins, podiums and poles',
              subtitle: 'Per season (poles = qualified P1)',
              legend: const ChartLegend(items: [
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
            const Gap(Space.md),
            Text(d.note, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        );
      },
    );
  }

  String _eventFor(DriverDetails d, int round) {
    for (final r in d.rounds) {
      if (r.round == round) return r.event;
    }
    return 'Round $round';
  }
}
