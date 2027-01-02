// Races tab: the calendar of the selected season (design/DESIGN.md v2, section 5.2).
// One card per race; tapping a card selects that race (shared with Predict) and opens it.
import 'package:flutter/material.dart';

import '../../models/race.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatars.dart';
import '../../widgets/broadcast.dart';
import '../../widgets/common.dart';
import '../../widgets/track_shape.dart';
import '../nav.dart';
import 'race_detail_screen.dart';

class RacesScreen extends StatelessWidget {
  const RacesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PageScaffold(
      title: 'Races',
      trailing: SeasonPill(value: s.season, seasons: s.seasons, onChanged: s.setSeason),
      children: [
        if (s.races.isEmpty)
          const EmptyView(message: 'No races in this season yet.')
        else ...[
          Text(
            '${s.races.length} races in ${s.season}. Tap a race for the result, qualifying and analysis.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const Gap(Space.md),
          for (final r in s.races)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: RaceCalendarCard(
                race: r,
                selected: r.round == s.round,
                onTap: () {
                  s.setRound(r.round);
                  push(context, const RaceDetailScreen());
                },
              ),
            ),
        ],
      ],
    );
  }
}

/// Calendar card: round number, flag, race name, status, track shape and the winner.
/// Every race the API lists already has results, so the status is always "Finished"
/// (no race dates or schedule for "Next" / "Upcoming", DESIGN.md section 9).
class RaceCalendarCard extends StatelessWidget {
  const RaceCalendarCard({super.key, required this.race, required this.selected, required this.onTap});
  final Race race;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${race.event}, round ${race.round}, finished',
    child: Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.cardRadius,
        side: BorderSide(color: selected ? AppColors.primary : Colors.transparent, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Text('R${race.round}', style: headingFont(fontSize: 18, color: AppColors.textSecondary)),
              ),
              FlagCircle(countryCode: race.countryCode, size: 36),
              const Gap(Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      race.shortName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: headingFont(fontSize: 18, color: AppColors.textPrimary, letterSpacing: 0.4),
                    ),
                    const Gap(2),
                    Text(
                      'Round ${race.round} · ${race.season}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                    const Gap(Space.xs),
                    const InfoBadge('FINISHED'),
                  ],
                ),
              ),
              const Gap(Space.sm),
              if (race.circuit != null) ...[
                TrackShape(circuit: race.circuit!, width: 64, height: 52),
                const Gap(Space.md),
              ],
              _Winner(race: race),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Winner's initials avatar (loaded per card; a plain circle while loading).
class _Winner extends StatefulWidget {
  const _Winner({required this.race});
  final Race race;
  @override
  State<_Winner> createState() => _WinnerState();
}

class _WinnerState extends State<_Winner> {
  late Future<RaceResults> _future = _load();

  Future<RaceResults> _load() => AppScope.read(context).api.results(widget.race.season, widget.race.round);

  @override
  void didUpdateWidget(covariant _Winner old) {
    super.didUpdateWidget(old);
    if (old.race.season != widget.race.season || old.race.round != widget.race.round) _future = _load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<RaceResults>(
    future: _future,
    builder: (context, snap) {
      final winner = snap.data?.results.where((e) => e.position == 1).firstOrNull;
      if (winner == null) {
        return Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: AppColors.surfaceRaised, shape: BoxShape.circle),
        );
      }
      final fav = AppScope.of(context).favouriteDriver;
      return Tooltip(
        message: 'Winner: ${winner.driverName}',
        child: DriverAvatar(code: winner.driver, team: winner.team, size: 34, highlight: winner.driver == fav),
      );
    },
  );
}
