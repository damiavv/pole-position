// Screen 3: Analytics hub (prototype 2.png): accordion menu.
import 'package:flutter/material.dart';

import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../widgets/accordion.dart';
import '../../widgets/avatars.dart';
import '../../widgets/common.dart';
import '../nav.dart';
import 'compare_screen.dart';
import '../races/race_detail_screen.dart';
import 'driver_details_screen.dart';
import 'standings_screen.dart';
import 'team_details_screen.dart';

class AnalyticsHub extends StatelessWidget {
  const AnalyticsHub({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final season = s.season!;
    return PageScaffold(
      title: 'Drivers & Teams',
      trailing: SeasonPill(value: season, seasons: s.seasons, onChanged: s.setSeason),
      children: [
        FutureView<(Standings, Standings)>(
          keys: [season],
          load: () async => (await s.api.driverStandings(season), await s.api.teamStandings(season)),
          builder: (context, data) {
            final (drivers, teams) = data;
            return Column(children: [
              AccordionSection(title: 'Standings', icon: Icons.leaderboard_rounded, children: [
                AccordionRow(
                    text: 'Driver standings',
                    onTap: () => push(context, const StandingsScreen(teams: false))),
                AccordionRow(
                    text: 'Team standings', onTap: () => push(context, const StandingsScreen(teams: true))),
              ]),
              AccordionSection(title: 'Driver statistics', icon: Icons.person_rounded, children: [
                for (final r in drivers.rows)
                  AccordionRow(
                    text: r.driverName!,
                    subtitle: r.team,
                    trailingText: 'P${r.position}',
                    leading: DriverAvatar(
                        code: r.driver!, team: r.team, size: 36, highlight: r.driver == s.favouriteDriver),
                    onTap: () => push(context, DriverDetailsScreen(code: r.driver!, season: season)),
                  ),
              ]),
              AccordionSection(title: 'Team statistics', icon: Icons.groups_rounded, children: [
                for (final r in teams.rows)
                  AccordionRow(
                    text: r.team,
                    trailingText: 'P${r.position}',
                    leading: TeamBadge(team: r.team, size: 36),
                    onTap: () => push(context, TeamDetailsScreen(team: r.team, season: season)),
                  ),
              ]),
              AccordionSection(title: 'Race analysis', icon: Icons.flag_rounded, children: [
                for (final r in s.races)
                  AccordionRow(
                    text: r.shortName,
                    subtitle: 'Round ${r.round} · ${r.season}',
                    leading: FlagCircle(countryCode: r.countryCode, size: 32),
                    onTap: () {
                      s.setRound(r.round);
                      push(context, const RaceDetailScreen());
                    },
                  ),
              ]),
              AccordionSection(title: 'Compare drivers', icon: Icons.compare_arrows_rounded, children: [
                AccordionRow(
                  text: 'Compare two drivers',
                  subtitle: 'Head-to-head, points and averages',
                  onTap: () => push(context, CompareScreen(season: season)),
                ),
              ]),
            ]);
          },
        ),
      ],
    );
  }
}
