// Driver list for the selected season (Home quick access "Driver statistics").
import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/avatars.dart';
import '../../widgets/common.dart';
import '../nav.dart';
import 'driver_details_screen.dart';

class DriversListScreen extends StatelessWidget {
  const DriversListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final season = s.season!;
    return PageScaffold(
      title: 'Drivers',
      trailing: SeasonPill(value: season, seasons: s.seasons, onChanged: s.setSeason),
      children: [
        FutureView(
          keys: [season],
          load: () => s.api.driverStandings(season),
          builder: (context, st) => Column(children: [
            for (final r in st.rows)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: BlushCard(
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
                  onTap: () => push(context, DriverDetailsScreen(code: r.driver!, season: season)),
                  child: Row(children: [
                    DriverAvatar(code: r.driver!, team: r.team, highlight: r.driver == s.favouriteDriver),
                    const Gap(Space.md),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.driverName!.toUpperCase(), style: Theme.of(context).textTheme.titleSmall),
                        Text(r.team, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      ]),
                    ),
                    Text('${pts(r.points)} pts',
                        style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  ]),
                ),
              ),
          ]),
        ),
      ],
    );
  }
}
