// Screen 1: Home (prototype 1.png, improved).
import 'package:flutter/material.dart';

import '../../models/prediction.dart';
import '../../models/race.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/accordion.dart';
import '../../widgets/avatars.dart';
import '../../widgets/common.dart';
import '../../widgets/prediction_widgets.dart';
import '../../widgets/race_carousel.dart';
import '../analytics/driver_details_screen.dart';
import '../analytics/drivers_list_screen.dart';
import '../analytics/race_analysis_screen.dart';
import '../nav.dart';
import '../predictions/podium_screen.dart';
import '../predictions/race_winner_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final race = s.race;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.xl, Space.md, Space.xl, Space.xxl),
          children: [
            Row(children: [
              const Expanded(child: FittedBox(alignment: Alignment.centerLeft, fit: BoxFit.scaleDown, child: PoleLogo())),
              IconButton(
                tooltip: 'Search',
                onPressed: () => push(context, const SearchScreen()),
                icon: const Icon(Icons.search_rounded, color: AppColors.textPrimary, size: 28),
              ),
            ]),
            SectionHeading('Race',
                top: Space.lg,
                trailing: SeasonPill(value: s.season, seasons: s.seasons, onChanged: s.setSeason)),
            const RaceCarousel(),
            if (race != null) ...[
              const Gap(Space.lg),
              _PredictionPreview(race: race),
              const Gap(Space.md),
              _ResultsPreview(race: race),
            ],
            const SectionHeading('Quick access'),
            ShortcutRow(
              title: 'Driver statistics',
              icon: Icons.person_search_rounded,
              onTap: () => push(context, const DriversListScreen()),
            ),
            ShortcutRow(
              title: 'Race results',
              icon: Icons.flag_rounded,
              onTap: () => push(context, const RaceAnalysisScreen()),
            ),
            ShortcutRow(
              title: 'Podium prediction',
              icon: Icons.emoji_events_rounded,
              onTap: () => push(context, const PodiumScreen()),
            ),
          ],
        ),
      ),
    );
  }
}

class _PredictionPreview extends StatelessWidget {
  const _PredictionPreview({required this.race});
  final Race race;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<RacePrediction>(
      keys: [race.season, race.round],
      load: () => s.api.predict(race.season, race.round),
      builder: (context, p) {
        final top = p.drivers.take(3).toList();
        return BlushCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CardHeader('Predicted winner',
                action: 'Full prediction', onAction: () => push(context, const RaceWinnerScreen())),
            for (var i = 0; i < top.length; i++)
              ProbabilityBarRow(
                rank: i + 1,
                driver: top[i],
                value: top[i].winnerChance,
                maxValue: top.first.winnerChance,
                highlight: top[i].driver == s.favouriteDriver,
              ),
            const Text('Winner chance. Estimates, not guarantees.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
          ]),
        );
      },
    );
  }
}

class _ResultsPreview extends StatelessWidget {
  const _ResultsPreview({required this.race});
  final Race race;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView(
      keys: [race.season, race.round],
      load: () => s.api.results(race.season, race.round),
      builder: (context, r) {
        final podium = r.results.where((e) => e.position != null && e.position! <= 3).toList();
        return BlushCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CardHeader('Race result',
                action: 'Full results', onAction: () => push(context, const RaceAnalysisScreen())),
            for (final e in podium)
              InkWell(
                onTap: () => push(context, DriverDetailsScreen(code: e.driver, season: race.season)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    SizedBox(
                      width: 30,
                      child: Text('P${e.position}',
                          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                    ),
                    DriverAvatar(code: e.driver, team: e.team, size: 32, highlight: e.driver == s.favouriteDriver),
                    const Gap(Space.md),
                    Expanded(
                      child: Text(e.driverName.toUpperCase(),
                          style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                    Text(e.team, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ]),
                ),
              ),
          ]),
        );
      },
    );
  }
}
