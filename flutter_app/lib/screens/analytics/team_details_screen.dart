// Screen 6: Team details (prototype 4.png style).
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/accordion.dart';
import '../../widgets/avatars.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../nav.dart';
import 'driver_details_screen.dart';

class TeamDetailsScreen extends StatefulWidget {
  const TeamDetailsScreen({super.key, required this.team, this.season});
  final String team;
  final int? season;
  @override
  State<TeamDetailsScreen> createState() => _TeamDetailsScreenState();
}

/// The team, plus the other top teams of that season for the comparison chart.
typedef _TeamData = (TeamDetails team, List<TeamDetails> rivals);

class _TeamDetailsScreenState extends State<TeamDetailsScreen> {
  late int? _season = widget.season;

  Future<_TeamData> _load(AppState s) async {
    final t = await s.api.team(widget.team, season: _season);
    final standings = await s.api.teamStandings(t.selectedSeason);
    // Chart: this team + the top teams of the season (4 lines at most).
    final others = standings.rows.map((r) => r.team).where((n) => n != t.team).take(3).toList();
    final rivals = await Future.wait(others.map((n) => s.api.team(n, season: t.selectedSeason)));
    return (t, rivals);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<_TeamData>(
      keys: [widget.team, _season],
      load: () => _load(s),
      wrapState: (child) => PageScaffold(title: widget.team, children: [child]),
      builder: (context, data) {
        final (t, rivals) = data;
        final sel = t.selected;
        final fav = s.favouriteTeam == t.team;
        final lines = [t, ...rivals];
        // Teams with the same colour (e.g. RB / Racing Bulls) get a dashed line.
        final usedColours = <Color>{};
        final series = [
          for (final x in lines)
            ChartSeries(
              label: x.team,
              color: AppColors.teamOnDark(x.team),
              dashed: !usedColours.add(AppColors.teamOnDark(x.team)),
              spots: [for (final r in x.rounds) FlSpot(r.round.toDouble(), r.cumulativePoints)],
            ),
        ];
        return PageScaffold(
          title: t.team,
          trailing: SeasonPill(
            value: t.selectedSeason,
            seasons: [for (final x in t.seasons) x.season],
            onChanged: (v) => setState(() => _season = v),
          ),
          children: [
            Row(children: [
              TeamBadge(team: t.team, size: 64),
              const Gap(Space.lg),
              Expanded(
                child: Text(
                  sel?.championshipPosition == null
                      ? '${t.selectedSeason}'
                      : 'P${sel!.championshipPosition} in the ${t.selectedSeason} constructors\' championship',
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                tooltip: fav ? 'Remove favourite team' : 'Set as favourite team',
                onPressed: () => s.setFavouriteTeam(fav ? null : t.team),
                icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.primary, size: 30),
              ),
            ]),
            if (t.relatedNames.isNotEmpty) ...[
              const Gap(Space.sm),
              Text('Also raced as: ${t.relatedNames.join(', ')} (separate entries in the data).',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ],
            const Gap(Space.lg),
            if (sel != null)
              StatGrid(columns: 4, items: [
                ('Points', pts(sel.points)),
                ('Wins', '${sel.wins}'),
                ('Podiums', '${sel.podiums}'),
                ('Position', sel.championshipPosition == null ? '–' : 'P${sel.championshipPosition}'),
              ]),
            const Gap(Space.lg),
            StatChartCard(
              title: 'Constructor points by round',
              subtitle: 'Cumulative points, ${t.selectedSeason}: ${t.team} and the top teams',
              height: 220,
              legend: ChartLegend(items: [for (final x in series) (x.label, x.color, x.dashed)]),
              child: SeriesLineChart(minY: 0, series: series, valueLabel: (v) => pts(v)),
            ),
            const Gap(Space.md),
            StatChartCard(
              title: 'Wins and podiums per season',
              legend: const ChartLegend(items: [
                ('Wins', AppColors.primary, false),
                ('Podiums', AppColors.success, false),
              ]),
              child: GroupedBarChart(
                labels: [for (final x in t.seasons) "'${x.season % 100}"],
                series: [
                  ('Wins', AppColors.primary, [for (final x in t.seasons) x.wins.toDouble()]),
                  ('Podiums', AppColors.success, [for (final x in t.seasons) x.podiums.toDouble()]),
                ],
              ),
            ),
            const SectionHeading('Drivers this season', top: Space.xl),
            if (sel != null)
              BlushCard(
                padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, Space.xs),
                child: Column(children: [
                  for (final (i, d) in sel.drivers.indexed)
                    i == 0
                        ? _driverRow(context, d, t)
                        : AccordionRow(
                            text: d.driverName,
                            subtitle: '${d.races} races',
                            trailingText: '${pts(d.points)} pts',
                            leading: DriverAvatar(code: d.driver, team: t.team, size: 36),
                            onTap: () => push(context, DriverDetailsScreen(code: d.driver, season: t.selectedSeason)),
                          ),
                ]),
              ),
            const Gap(Space.md),
            Text(t.note, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        );
      },
    );
  }

  // First row without the divider above it.
  Widget _driverRow(BuildContext context, TeamDriver d, TeamDetails t) => InkWell(
        onTap: () => push(context, DriverDetailsScreen(code: d.driver, season: t.selectedSeason)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            DriverAvatar(code: d.driver, team: t.team, size: 36),
            const Gap(Space.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.driverName.toUpperCase(),
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
                Text('${d.races} races', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ]),
            ),
            Text('${pts(d.points)} pts',
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
          ]),
        ),
      );
}
