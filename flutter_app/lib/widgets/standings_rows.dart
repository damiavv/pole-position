// Championship rows in the timing-tower style (design/DESIGN.md v2, 5.3): position box, team stripe,
// initials avatar or team badge, name + team, points. Used by the Drivers & Teams list and Standings.
import 'package:flutter/material.dart';

import '../models/stats.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'avatars.dart';
import 'broadcast.dart';
import 'common.dart';

class StandingTile extends StatelessWidget {
  const StandingTile({super.key, required this.row, required this.onTap, this.highlight = false, this.detail});
  final StandingRow row; // driver row (driver != null) or team row
  final VoidCallback onTap;
  final bool highlight; // favourite
  final String? detail; // extra text after the team, e.g. "3 wins"

  bool get _isDriver => row.driver != null;

  @override
  Widget build(BuildContext context) {
    final name = _isDriver ? (row.driverName ?? row.driver!) : row.team;
    final sub = [if (_isDriver) row.team, ?detail].join(' · ');
    return Semantics(
      button: true,
      label: 'P${row.position}, $name${_isDriver ? ', ${row.team}' : ''}, ${pts(row.points)} points'
          '${detail == null ? '' : ', $detail'}${highlight ? ', favourite' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.xs + 2),
            child: Row(children: [
              PositionBox(row.position, size: 28),
              const Gap(Space.sm),
              Expanded(
                child: TeamStripe(
                  team: row.team,
                  child: Row(children: [
                    _isDriver
                        ? DriverAvatar(code: row.driver!, team: row.team, size: 36, highlight: highlight)
                        : TeamBadge(team: row.team, size: 36),
                    const Gap(Space.md),
                    Expanded(
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Flexible(
                                child: Text(name.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.3)),
                              ),
                              if (highlight) ...[
                                const Gap(Space.xs),
                                Icon(Icons.star_rounded, size: 16, color: AppColors.primaryText),
                              ],
                            ]),
                            if (sub.isNotEmpty)
                              Text(sub,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                          ]),
                    ),
                    const Gap(Space.sm),
                    Text('${pts(row.points)} pts', style: headingFont(fontSize: 17, color: AppColors.textPrimary)),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Small uppercase label above a group of rows.
class GroupLabel extends StatelessWidget {
  const GroupLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Space.sm, bottom: Space.xs),
        child: Text(text.toUpperCase(),
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
      );
}
