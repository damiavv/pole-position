// Screen 1: Home — "This race weekend" (design/DESIGN.md v2, section 5.1).
// Shows the next race with its prediction and the last result; without a next race in the
// calendar, the latest race of the latest season. Not changed by the race selected on the other tabs. Links into the other screens select that race first (shared race picker).
import 'package:flutter/material.dart';

import '../../models/next_race.dart';
import '../../models/prediction.dart';
import '../../models/race.dart';
import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatars.dart';
import '../../widgets/broadcast.dart';
import '../../widgets/common.dart';
import '../../widgets/prediction_widgets.dart';
import '../analytics/driver_details_screen.dart';
import '../analytics/standings_screen.dart';
import '../nav.dart';
import '../predictions/next_race_screen.dart';
import '../predictions/race_winner_screen.dart';
import '../profile/profile_screen.dart';
import '../races/race_detail_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final season = s.latestSeason;
    final next = s.nextRace;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: s.refresh, // pull down to look for new results
          color: AppColors.primaryText,
          backgroundColor: AppColors.surfaceRaised,
          child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.xl, Space.md, Space.xl, Space.xxl),
          children: [
            Row(children: [
              const Expanded(child: FittedBox(alignment: Alignment.centerLeft, fit: BoxFit.scaleDown, child: PoleLogo())),
              IconButton(
                tooltip: 'Search',
                onPressed: () => push(context, const SearchScreen()),
                icon: Icon(Icons.search_rounded, color: AppColors.textPrimary, size: 28),
              ),
              const _ProfileButton(),
            ]),
            const Gap(Space.lg),
            FutureView<List<Race>>(
              keys: [season],
              load: () => s.api.races(season),
              builder: (context, races) {
                if (races.isEmpty) return const EmptyView(message: 'No races in this season yet.');
                final race = races.last; // races in the data are finished races
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (next != null) ...[
                    _HeroRaceCard(race: next.race, next: next),
                    const Gap(Space.md),
                    NextPredictionCard(next),
                  ] else ...[
                    _HeroRaceCard(race: race),
                    const Gap(Space.md),
                    _WhoWillWin(race: race),
                  ],
                  const Gap(Space.md),
                  _WhoWon(race: race, lastRace: next != null),
                  if (s.favouriteDriver != null) ...[
                    const Gap(Space.md),
                    _YourDriver(code: s.favouriteDriver!, season: season),
                  ],
                  const Gap(Space.md),
                  _ChampionshipSnapshot(season: season),
                  // Beginner mode only (experience level "New to F1", or not chosen yet; set in Profile).
                  if (s.beginnerMode) ...[const Gap(Space.md), const _NewToF1()],
                ]);
              },
            ),
          ],
          ),
        ),
      ),
    );
  }
}

/// Makes [race] the selected race on every tab, then opens [screen].
Future<void> _openFor(BuildContext context, Race race, Widget screen) async {
  final s = AppScope.read(context);
  await s.setSeason(race.season);
  s.setRound(race.round);
  if (context.mounted) await push(context, screen);
}

class _ProfileButton extends StatelessWidget {
  const _ProfileButton();
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Profile',
        onPressed: () => push(context, const ProfileScreen()),
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.divider),
          ),
          child: Icon(Icons.person_rounded, color: AppColors.textPrimary, size: 22),
        ),
      );
}

// ---------- Hero race card with the weekend timeline ----------

class _HeroRaceCard extends StatelessWidget {
  const _HeroRaceCard({required this.race, this.next});
  final Race race;
  final NextRace? next; // null = [race] is finished
  @override
  Widget build(BuildContext context) => BlushCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(next != null ? 'NEXT RACE' : 'THIS RACE WEEKEND',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
            ),
            if (next != null) CountdownBadge(next!) else const InfoBadge('FINISHED'),
          ]),
          const Gap(Space.md),
          Row(children: [
            FlagCircle(countryCode: race.countryCode, size: 44),
            const Gap(Space.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Semantics(
                  header: true,
                  child: Text(race.shortName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: headingFont(fontSize: 28, color: AppColors.textPrimary, letterSpacing: 0.5)),
                ),
                Text('Round ${race.round} · ${race.season}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              ]),
            ),
          ]),
          const Gap(Space.lg),
          WeekendTimeline(stagesDone: next?.stagesDone(DateTime.now()) ?? 3),
          if (next != null) ...[const Gap(Space.md), StartTimeText(next!)],
        ]),
      );
}

/// Practice → Qualifying → Race. [stagesDone] = how many stages are finished (0–3).
class WeekendTimeline extends StatelessWidget {
  const WeekendTimeline({super.key, required this.stagesDone});
  final int stagesDone;
  static const stages = ['Practice', 'Qualifying', 'Race'];

  @override
  Widget build(BuildContext context) {
    final label = [
      for (var i = 0; i < stages.length; i++)
        '${stages[i]} ${i < stagesDone ? 'done' : i == stagesDone ? 'next' : 'later'}'
    ].join(', ');
    return Semantics(
      label: 'Weekend: $label',
      excludeSemantics: true,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < stages.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 11),
                child: Container(height: 2, color: i < stagesDone ? AppColors.primary : AppColors.divider),
              ),
            ),
          _Stage(label: stages[i], done: i < stagesDone, current: i == stagesDone),
        ],
      ]),
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({required this.label, required this.done, required this.current});
  final String label;
  final bool done;
  final bool current;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: done ? AppColors.primaryStrong : AppColors.surfaceRaised,
            shape: BoxShape.circle,
            border: current ? Border.all(color: AppColors.primary, width: 2) : null,
          ),
          child: done ? const Icon(Icons.check_rounded, size: 16, color: AppColors.onPrimary) : null,
        ),
        const Gap(Space.xs),
        Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: done || current ? AppColors.textPrimary : AppColors.textSecondary)),
      ]);
}

// ---------- "Who will win?" ----------

class _WhoWillWin extends StatelessWidget {
  const _WhoWillWin({required this.race});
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
            CardHeader('Who will win?',
                action: 'See full prediction', onAction: () => _openFor(context, race, const RaceWinnerScreen())),
            for (var i = 0; i < top.length; i++)
              ProbabilityBarRow(
                rank: i + 1,
                driver: top[i],
                value: top[i].winnerChance,
                maxValue: top.first.winnerChance,
                highlight: top[i].driver == s.favouriteDriver,
              ),
            Row(children: [
              Flexible(
                child: Text('Win chance before the race. Estimates, not guarantees.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ),
              HelpIcon('Win chance', size: 16),
            ]),
          ]),
        );
      },
    );
  }
}

// ---------- "Who won?" ----------

class _WhoWon extends StatelessWidget {
  const _WhoWon({required this.race, this.lastRace = false});
  final Race race;
  final bool lastRace; // true = the card above is about the next race, so name this one
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<RaceResults>(
      keys: [race.season, race.round],
      load: () => s.api.results(race.season, race.round),
      builder: (context, r) {
        final podium = r.results.where((e) => e.position != null && e.position! <= 3).toList()
          ..sort((a, b) => a.position!.compareTo(b.position!));
        return BlushCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CardHeader(lastRace ? 'Last race' : 'Who won?', action: 'Full result', onAction: () => _openFor(context, race, const RaceDetailScreen())),
            if (lastRace)
              Text('${race.event} · Round ${race.round} · ${race.season}',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            if (podium.isEmpty)
              Text('No result yet.', style: TextStyle(color: AppColors.textSecondary))
            else
              for (final e in podium)
                _DriverLine(
                  position: e.position,
                  code: e.driver,
                  name: e.driverName,
                  team: e.team,
                  trailing: '${pts(e.points)} pts',
                  big: e.position == 1,
                  highlight: e.driver == s.favouriteDriver,
                  onTap: () => push(context, DriverDetailsScreen(code: e.driver, season: race.season)),
                ),
          ]),
        );
      },
    );
  }
}

/// Timing-tower line: position box, team stripe, avatar, name + team, value on the right.
class _DriverLine extends StatelessWidget {
  const _DriverLine({
    required this.position,
    required this.code,
    required this.name,
    required this.team,
    required this.trailing,
    this.big = false,
    this.highlight = false,
    this.onTap,
  });
  final int? position;
  final String? code; // null for a team
  final String name;
  final String team;
  final String trailing;
  final bool big;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.xs),
            child: Row(children: [
              PositionBox(position, size: 28),
              const Gap(Space.sm),
              Expanded(
                child: TeamStripe(
                  team: team,
                  child: Row(children: [
                    if (code != null)
                      DriverAvatar(code: code!, team: team, size: big ? 40 : 32, highlight: highlight)
                    else
                      TeamBadge(team: team, size: 32),
                    const Gap(Space.md),
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: big ? 15 : 13,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3)),
                        if (code != null)
                          Text(team,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      ]),
                    ),
                    const Gap(Space.sm),
                    Text(trailing, style: headingFont(fontSize: 17, color: AppColors.textPrimary)),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      );
}

// ---------- Your driver ----------

class _YourDriver extends StatelessWidget {
  const _YourDriver({required this.code, required this.season});
  final String code;
  final int season;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<DriverDetails?>(
      keys: [code, season],
      load: () async {
        try {
          return await s.api.driver(code, season: season);
        } catch (_) {
          return null; // e.g. the favourite did not race this season
        }
      },
      builder: (context, d) {
        final stats = d?.selected;
        final raced = d != null && stats != null && d.selectedSeason == season;
        final last = raced && d.rounds.isNotEmpty ? d.rounds.last : null;
        return BlushCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CardHeader('Your driver',
                action: raced ? 'View stats' : null,
                onAction: () => push(context, DriverDetailsScreen(code: code, season: season))),
            Row(children: [
              DriverAvatar(code: code, team: d?.team, size: 48, highlight: true),
              const Gap(Space.md),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text((d?.driverName ?? code).toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                  if (d != null)
                    Text(d.team, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ]),
              ),
            ]),
            const Gap(Space.md),
            if (!raced)
              Text('No races in $season.', style: TextStyle(color: AppColors.textSecondary))
            else
              Row(children: [
                Expanded(
                  child: _MiniStat(
                    label: 'Last race',
                    value: last == null ? '–' : last.position == null ? 'DNS' : 'P${last.position}',
                    detail: last == null ? null : shortEventName(last.event),
                  ),
                ),
                const Gap(Space.sm),
                Expanded(
                  child: _MiniStat(
                    label: 'Championship',
                    value: stats.championshipPosition == null ? '–' : 'P${stats.championshipPosition}',
                    detail: '${pts(stats.points)} pts',
                  ),
                ),
              ]),
          ]),
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, this.detail});
  final String label;
  final String value;
  final String? detail;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(),
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
          Text(value, style: headingFont(fontSize: 28, color: AppColors.textPrimary)),
          if (detail != null)
            Text(detail!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ]),
      );
}

// ---------- Championship snapshot ----------

class _ChampionshipSnapshot extends StatelessWidget {
  const _ChampionshipSnapshot({required this.season});
  final int season;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<(Standings, Standings)>(
      keys: [season],
      load: () async => (await s.api.driverStandings(season), await s.api.teamStandings(season)),
      builder: (context, data) {
        final (drivers, teams) = data;
        Future<void> openStandings(bool teamsTab) async {
          await s.setSeason(season);
          if (context.mounted) await push(context, StandingsScreen(teams: teamsTab));
        }

        return BlushCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CardHeader('Championship', action: 'Full standings', onAction: () => openStandings(false)),
            Text('$season · after round ${drivers.afterRound}',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const Gap(Space.md),
            const _SubHeading('Drivers'),
            for (final r in drivers.rows.take(3))
              _DriverLine(
                position: r.position,
                code: r.driver,
                name: r.driverName ?? r.driver ?? '',
                team: r.team,
                trailing: '${pts(r.points)} pts',
                highlight: r.driver == s.favouriteDriver,
                onTap: () => push(context, DriverDetailsScreen(code: r.driver!, season: season)),
              ),
            const Gap(Space.md),
            const _SubHeading('Teams'),
            for (final r in teams.rows.take(3))
              _DriverLine(
                position: r.position,
                code: null,
                name: r.team,
                team: r.team,
                trailing: '${pts(r.points)} pts',
                onTap: () => openStandings(true),
              ),
            const Gap(Space.sm),
            Text('Grand Prix points only. Sprint points are not included.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ]),
        );
      },
    );
  }
}

class _SubHeading extends StatelessWidget {
  const _SubHeading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Space.xs),
        child: Text(text.toUpperCase(),
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
      );
}

// ---------- New to F1? ----------

const weekendExplainer =
    'A Grand Prix weekend has three parts. Practice: drivers learn the track and set up their cars. '
    'Qualifying: each driver tries to set the fastest lap; the fastest starts first (pole position) and '
    'the rest line up behind in order. Race: on Sunday; the top 10 finishers score points for '
    'the drivers\' and the teams\' championships.';

class _NewToF1 extends StatelessWidget {
  const _NewToF1();
  @override
  Widget build(BuildContext context) => BlushCard(
        onTap: () => showHelp(context, 'Grand Prix weekend', text: weekendExplainer),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.school_rounded, color: AppColors.primary),
          ),
          const Gap(Space.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('NEW TO F1?', style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
              Text('What is a Grand Prix weekend?',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
        ]),
      );
}
