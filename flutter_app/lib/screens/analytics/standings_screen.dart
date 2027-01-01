// Screen 4: Standings (drivers / teams), with a round slider (?after_round=N); timing-tower rows (v2).
import 'package:flutter/material.dart';

import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common.dart';
import '../../widgets/standings_rows.dart';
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
              style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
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
            _list(context, st, season, _teams),
            const Gap(Space.md),
            Text(st.note, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ]),
        ),
      ],
    );
  }

  Widget _list(BuildContext context, Standings st, int season, bool teams) {
    final s = AppScope.read(context);
    return BlushCard(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
      child: Column(children: [
        for (final r in st.rows)
          StandingTile(
            row: r,
            detail: '${r.wins} ${r.wins == 1 ? 'win' : 'wins'}',
            highlight: teams ? r.team == s.favouriteTeam : r.driver == s.favouriteDriver,
            onTap: () => push(
                context,
                teams
                    ? TeamDetailsScreen(team: r.team, season: season)
                    : DriverDetailsScreen(code: r.driver!, season: season)),
          ),
      ]),
    );
  }
}
