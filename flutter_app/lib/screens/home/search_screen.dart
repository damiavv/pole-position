// Screen 2: Search. Searches drivers, teams and races of the selected season
// (lists from the standings and race endpoints; no extra backend endpoint).
import 'package:flutter/material.dart';

import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/accordion.dart';
import '../../widgets/avatars.dart';
import '../../widgets/common.dart';
import '../analytics/driver_details_screen.dart';
import '../analytics/race_analysis_screen.dart';
import '../analytics/team_details_screen.dart';
import '../nav.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final season = s.season!;
    return PageScaffold(
      title: 'Search',
      trailing: SeasonPill(value: season, seasons: s.seasons, onChanged: s.setSeason),
      children: [
        TextField(
          autofocus: true,
          style: const TextStyle(color: AppColors.textPrimary),
          cursorColor: AppColors.textPrimary,
          decoration: const InputDecoration(
            hintText: 'Driver, team or race',
            prefixIcon: Icon(Icons.search_rounded, color: AppColors.textPrimary),
          ),
          onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
        ),
        const Gap(Space.lg),
        FutureView<(Standings, Standings)>(
          keys: [season],
          load: () async =>
              (await s.api.driverStandings(season), await s.api.teamStandings(season)),
          builder: (context, data) {
            final (drivers, teams) = data;
            bool hit(String t) => _query.isEmpty || t.toLowerCase().contains(_query);
            final d = drivers.rows.where((r) => hit('${r.driverName} ${r.driver} ${r.team}')).toList();
            final t = teams.rows.where((r) => hit(r.team)).toList();
            final races = s.races.where((r) => hit(r.event)).toList();
            if (d.isEmpty && t.isEmpty && races.isEmpty) {
              return EmptyView(message: 'Nothing found for "$_query" in $season.', icon: Icons.search_off_rounded);
            }
            return Column(children: [
              if (d.isNotEmpty)
                AccordionSection(title: 'Drivers (${d.length})', initiallyOpen: true, children: [
                  for (final r in d)
                    AccordionRow(
                      text: r.driverName!,
                      subtitle: r.team,
                      leading: DriverAvatar(code: r.driver!, team: r.team, size: 36),
                      onTap: () => push(context, DriverDetailsScreen(code: r.driver!, season: season)),
                    ),
                ]),
              if (t.isNotEmpty)
                AccordionSection(title: 'Teams (${t.length})', initiallyOpen: _query.isNotEmpty, children: [
                  for (final r in t)
                    AccordionRow(
                      text: r.team,
                      leading: TeamBadge(team: r.team, size: 36),
                      onTap: () => push(context, TeamDetailsScreen(team: r.team, season: season)),
                    ),
                ]),
              if (races.isNotEmpty)
                AccordionSection(title: 'Races (${races.length})', initiallyOpen: _query.isNotEmpty, children: [
                  for (final r in races)
                    AccordionRow(
                      text: r.shortName,
                      subtitle: 'Round ${r.round} · ${r.season}',
                      leading: FlagCircle(countryCode: r.countryCode, size: 32),
                      onTap: () {
                        s.setRound(r.round);
                        push(context, const RaceAnalysisScreen());
                      },
                    ),
                ]),
            ]);
          },
        ),
      ],
    );
  }
}
