// Screen 4: Standings (drivers / teams), with a round slider (?after_round=N).
import 'package:flutter/material.dart';

import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/avatars.dart';
import '../../widgets/common.dart';
import '../../widgets/results_table.dart';
import '../nav.dart';
import 'driver_details_screen.dart';
import 'team_details_screen.dart';

class StandingsScreen extends StatefulWidget {
  const StandingsScreen({super.key, this.teams = false});
  final bool teams;
  @override
  State<StandingsScreen> createState() => _StandingsScreenState();
}

class _StandingsScreenState extends State<StandingsScreen> {
  late bool _teams = widget.teams;
  int? _afterRound; // null = after the last race
  double? _dragging; // slider value while dragging
  int? _season;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final season = s.season!;
    if (_season != season) {
      _season = season;
      _afterRound = null;
    }
    final total = s.races.length;
    final shown = _dragging?.round() ?? _afterRound ?? total;

    return PageScaffold(
      title: 'Standings',
      trailing: SeasonPill(value: season, seasons: s.seasons, onChanged: s.setSeason),
      children: [
        SegmentedTabs<bool>(
          value: _teams,
          options: const {false: 'Drivers', true: 'Teams'},
          onChanged: (v) => setState(() => _teams = v),
        ),
        if (total > 1) ...[
          const Gap(Space.md),
          Text('After round $shown of $total',
              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          Slider(
            min: 1,
            max: total.toDouble(),
            divisions: total - 1,
            value: shown.toDouble(),
            label: 'Round $shown',
            onChanged: (v) => setState(() => _dragging = v),
            onChangeEnd: (v) => setState(() {
              _dragging = null;
              _afterRound = v.round();
            }),
          ),
        ],
        const Gap(Space.sm),
        FutureView<Standings>(
          keys: [season, _teams, _afterRound],
          load: () => _teams
              ? s.api.teamStandings(season, afterRound: _afterRound)
              : s.api.driverStandings(season, afterRound: _afterRound),
          builder: (context, st) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _teams ? _teamTable(context, st, season) : _driverTable(context, st, season, s.favouriteDriver),
            const Gap(Space.md),
            Text(st.note, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ]),
        ),
      ],
    );
  }

  Widget _driverTable(BuildContext context, Standings st, int season, String? fav) => ResultsTable(
        columns: const [
          TableColumn('POS', flex: 2),
          TableColumn('DRIVER', flex: 9),
          TableColumn('PTS', flex: 3, align: TextAlign.right),
          TableColumn('WINS', flex: 3, align: TextAlign.right),
        ],
        rows: [
          for (final r in st.rows)
            TableRowData(
              [
                CellText('${r.position}', bold: true),
                Row(children: [
                  DriverAvatar(code: r.driver!, team: r.team, size: 28),
                  const Gap(Space.sm),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      CellText(r.driverName!, bold: true),
                      Text(r.team, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11), maxLines: 1),
                    ]),
                  ),
                ]),
                CellText(pts(r.points), bold: true),
                CellText('${r.wins}'),
              ],
              highlight: r.driver == fav,
              semanticsLabel: '${r.position}. ${r.driverName}, ${pts(r.points)} points, ${r.wins} wins',
              onTap: () => push(context, DriverDetailsScreen(code: r.driver!, season: season)),
            ),
        ],
      );

  Widget _teamTable(BuildContext context, Standings st, int season) {
    final fav = AppScope.read(context).favouriteTeam;
    return ResultsTable(
      columns: const [
        TableColumn('POS', flex: 2),
        TableColumn('TEAM', flex: 9),
        TableColumn('PTS', flex: 3, align: TextAlign.right),
        TableColumn('WINS', flex: 3, align: TextAlign.right),
      ],
      rows: [
        for (final r in st.rows)
          TableRowData(
            [
              CellText('${r.position}', bold: true),
              Row(children: [
                TeamBadge(team: r.team, size: 28),
                const Gap(Space.sm),
                Expanded(child: CellText(r.team, bold: true)),
              ]),
              CellText(pts(r.points), bold: true),
              CellText('${r.wins}'),
            ],
            highlight: r.team == fav,
            semanticsLabel: '${r.position}. ${r.team}, ${pts(r.points)} points, ${r.wins} wins',
            onTap: () => push(context, TeamDetailsScreen(team: r.team, season: season)),
          ),
      ],
    );
  }
}
