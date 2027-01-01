// Drivers & Teams tab (design/DESIGN.md v2, section 5.3): Drivers | Teams switch, search, and the list in
// championship order with the favourite pinned at the top. Replaces the v1 accordion "Analytics" hub.
import 'package:flutter/material.dart';

import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common.dart';
import '../../widgets/standings_rows.dart';
import '../nav.dart';
import 'compare_screen.dart';
import 'driver_details_screen.dart';
import 'standings_screen.dart';
import 'team_details_screen.dart';

class DriversTeamsScreen extends StatefulWidget {
  const DriversTeamsScreen({super.key});
  @override
  State<DriversTeamsScreen> createState() => _DriversTeamsScreenState();
}

class _DriversTeamsScreenState extends State<DriversTeamsScreen> {
  bool _teams = false;
  String _query = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(StandingRow r) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [r.driverName, r.driver, r.team].any((v) => v != null && v.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final season = s.season!;
    return PageScaffold(
      title: 'Drivers & Teams',
      trailing: SeasonPill(value: season, seasons: s.seasons, onChanged: s.setSeason),
      children: [
        SegmentedTabs<bool>(
          value: _teams,
          options: const {false: 'Drivers', true: 'Teams'},
          onChanged: (v) => setState(() => _teams = v),
        ),
        const Gap(Space.md),
        TextField(
          controller: _search,
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: _teams ? 'Search teams' : 'Search drivers or teams',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() {
                      _search.clear();
                      _query = '';
                    }),
                  ),
          ),
        ),
        const Gap(Space.md),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => push(context, StandingsScreen(teams: _teams)),
              icon: const Icon(Icons.leaderboard_rounded, size: 20),
              label: const Text('Full standings'),
            ),
          ),
          const Gap(Space.sm),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => push(context, CompareScreen(season: season)),
              icon: const Icon(Icons.compare_arrows_rounded, size: 20),
              label: const Text('Compare drivers'),
            ),
          ),
        ]),
        const Gap(Space.md),
        FutureView<Standings>(
          keys: [season, _teams],
          load: () => _teams ? s.api.teamStandings(season) : s.api.driverStandings(season),
          builder: (context, st) {
            final fav = _teams ? s.favouriteTeam : s.favouriteDriver;
            bool isFav(StandingRow r) => fav != null && (_teams ? r.team == fav : r.driver == fav);
            void open(StandingRow r) => push(
                context,
                _teams
                    ? TeamDetailsScreen(team: r.team, season: season)
                    : DriverDetailsScreen(code: r.driver!, season: season));
            final rows = st.rows.where(_matches).toList();
            final pinned = _query.isEmpty ? st.rows.where(isFav).firstOrNull : null;
            if (rows.isEmpty) {
              return EmptyView(
                  icon: Icons.search_off_rounded,
                  message: 'No ${_teams ? 'team' : 'driver'} matches "$_query" in $season.');
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (pinned != null) ...[
                GroupLabel(_teams ? 'Your team' : 'Your driver'),
                BlushCard(
                  padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
                  child: StandingTile(row: pinned, highlight: true, onTap: () => open(pinned)),
                ),
                const Gap(Space.sm),
              ],
              GroupLabel('Championship order · after round ${st.afterRound}'),
              BlushCard(
                padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
                child: Column(children: [
                  for (final r in rows) StandingTile(row: r, highlight: isFav(r), onTap: () => open(r)),
                ]),
              ),
              const Gap(Space.md),
              Text(st.note, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]);
          },
        ),
      ],
    );
  }
}
