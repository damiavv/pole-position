// Fantasy Mode (Feature 2): tab root. Signed out: what it is + sign in.
// Signed in: season points vs the suggested team, and one row per race.
// Single player only: no leagues, friends, chat or leaderboards.
import 'package:flutter/material.dart';

import '../../models/fantasy.dart';
import '../../models/race.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/accordion.dart' show ShortcutRow;
import '../../widgets/avatars.dart';
import '../../widgets/broadcast.dart';
import '../../widgets/common.dart';
import '../nav.dart';
import 'fantasy_race_screen.dart';
import 'fantasy_rules_screen.dart';
import 'sign_in_screen.dart';

class FantasyHub extends StatelessWidget {
  const FantasyHub({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return ListenableBuilder(
      listenable: s.auth,
      builder: (context, _) {
        if (!s.auth.signedIn) return const _SignedOut();
        return FutureView<FantasyRules>(
          load: s.api.fantasyRules,
          wrapState: (child) => PageScaffold(title: 'Fantasy', children: [child]),
          builder: (context, rules) => rules.seasons.isEmpty
              ? const PageScaffold(
                  title: 'Fantasy',
                  children: [EmptyView(message: 'No season is open in Fantasy Mode yet.')],
                )
              : _SeasonView(rules: rules),
        );
      },
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PageScaffold(
      title: 'Fantasy',
      children: [
        BlushCard(
          radius: Radii.large,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('FANTASY MODE', style: Theme.of(context).textTheme.titleMedium),
              const Gap(Space.sm),
              Text(
                'Pick 5 drivers and 1 team within a \$100M budget, then score points from the real race. '
                'New to fantasy games? Each driver shows the points our prediction models expect and a '
                'one-line reason, and "Suggested team" builds the best predicted team for you.',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 13, height: 1.35),
              ),
            ],
          ),
        ),
        const Gap(Space.lg),
        if (s.auth.available) ...[
          FilledButton(onPressed: () => push(context, const SignInScreen()), child: const Text('Sign in')),
          const Gap(Space.sm),
          OutlinedButton(
            onPressed: () => push(context, const SignInScreen(createAccount: true)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: BorderSide(color: AppColors.textPrimary),
              shape: const StadiumBorder(),
            ),
            child: const Text('Create account'),
          ),
        ] else
          const DisclaimerBanner(
            text:
                'Login is not set up in this version of the app yet, so Fantasy Mode is not available. '
                'Statistics and predictions work without an account.',
          ),
        const Gap(Space.lg),
        ShortcutRow(
          title: 'How it works',
          icon: Icons.menu_book_rounded,
          onTap: () => push(context, const FantasyRulesScreen()),
        ),
      ],
    );
  }
}

class _SeasonView extends StatefulWidget {
  const _SeasonView({required this.rules});
  final FantasyRules rules;
  @override
  State<_SeasonView> createState() => _SeasonViewState();
}

class _SeasonViewState extends State<_SeasonView> {
  late int _season = widget.rules.seasons.last;
  int _reload = 0; // bumped after returning from a race, to refresh the points

  Future<void> _open(int round) async {
    await push(context, FantasyRaceScreen(season: _season, round: round));
    if (mounted) setState(() => _reload++);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PageScaffold(
      title: 'Fantasy',
      trailing: widget.rules.seasons.length > 1
          ? SeasonPill(value: _season, seasons: widget.rules.seasons, onChanged: (v) => setState(() => _season = v))
          : null,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Signed in as ${s.auth.userLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.textPrimary),
              onPressed: s.auth.signOut,
              child: const Text('Sign out'),
            ),
          ],
        ),
        FutureView<FantasySeason>(
          keys: [_season, _reload],
          load: () async => s.api.fantasySeason(_season, await s.fantasyToken()),
          builder: (context, fs) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SummaryCard(fs: fs),
              const Gap(Space.md),
              ShortcutRow(
                title: 'How it works',
                icon: Icons.menu_book_rounded,
                onTap: () => push(context, const FantasyRulesScreen()),
              ),
              if (fs.nextRound != null) ...[
                _TeamCard(fs: fs, onPlay: () => _open(fs.nextRound!)),
                const Gap(Space.md),
              ],
              SectionHeading('${fs.season} races', top: Space.md),
              Text(
                'Replay races already happened: save a team as if before the race. The result stays hidden '
                'until you save, and saving locks the team for that race.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const Gap(Space.md),
              for (final r in fs.races)
                _RaceRow(race: r, next: r.round == fs.nextRound, onTap: () => _open(r.round)),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.fs});
  final FantasySeason fs;
  @override
  Widget build(BuildContext context) {
    final diff = fs.totalPoints - fs.suggestedTotalPoints;
    return BlushCard(
      radius: Radii.large,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SEASON TOTAL',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1),
          ),
          Text(
            '${fs.totalPoints} pts',
            style: headingFont(color: AppColors.textPrimary, fontSize: 36, fontWeight: FontWeight.w700),
          ),
          Text(
            fs.racesScored == 0
                ? 'No races scored yet. Build your team to start the season.'
                : '${fs.racesScored} race${fs.racesScored == 1 ? '' : 's'} scored · suggested teams: ${fs.suggestedTotalPoints} pts '
                      '(${diff >= 0 ? '+' : ''}$diff for you)',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// The user's team for the season (latest saved picks) and the next race to play with it.
class _TeamCard extends StatelessWidget {
  const _TeamCard({required this.fs, required this.onPlay});
  final FantasySeason fs;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final team = fs.currentTeam;
    final next = fs.races.where((r) => r.round == fs.nextRound).firstOrNull;
    final event = next == null ? '' : shortEventName(next.event);
    return BlushCard(
      radius: Radii.large,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('YOUR TEAM', style: Theme.of(context).textTheme.titleSmall),
          const Gap(Space.sm),
          if (team != null) ...[
            // Driver colours come from that race's line-up (drivers can change team during a season).
            FutureView<Map<String, String>>(
              keys: [fs.season, team.round],
              load: () async => {
                for (final e in (await s.api.results(fs.season, team.round)).results) e.driver: e.team,
              },
              builder: (context, teamOf) => Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  for (final d in team.drivers)
                    DriverAvatar(code: d, team: teamOf[d], size: 40, highlight: d == s.favouriteDriver),
                  TeamBadge(team: team.constructor, size: 40),
                ],
              ),
            ),
            const Gap(Space.sm),
          ],
          Text(
            team == null
                ? 'Build one team and keep it through the season. You can change it for free before every race.'
                : 'Last saved for round ${team.round}. It is filled in at the next race: keep it or change any pick.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const Gap(Space.md),
          FilledButton(
            onPressed: onPlay,
            child: Text(
              team == null ? 'Build your team · $event' : 'Next race · $event',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Same look as the Races calendar: round, flag, short name, then the points or status.
class _RaceRow extends StatelessWidget {
  const _RaceRow({required this.race, required this.next, required this.onTap});
  final FantasySeasonRace race;
  final bool next; // next race to play: red border
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = switch (race.status) {
      'saved' => 'SAVED',
      'locked' => 'LOCKED',
      'missed' => 'MISSED',
      _ => next ? 'NEXT' : 'OPEN',
    };
    final sub = [
      'Round ${race.round}',
      race.mode == 'live' ? 'Live' : 'Replay',
      if (race.status == 'scored' && race.suggestedPoints != null) 'suggested ${race.suggestedPoints} pts',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Semantics(
        button: true,
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: Radii.cardRadius,
            side: BorderSide(color: next ? AppColors.primary : Colors.transparent, width: 2),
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
                  FlagCircle(countryCode: eventCountry[race.event], size: 36),
                  const Gap(Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shortEventName(race.event),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: headingFont(fontSize: 18, color: AppColors.textPrimary, letterSpacing: 0.4),
                        ),
                        const Gap(2),
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const Gap(Space.sm),
                  if (race.status == 'scored')
                    Text('${race.points} pts', style: headingFont(fontSize: 18, color: AppColors.textPrimary))
                  else if (race.status == 'open' && next)
                    InfoBadge(label, color: AppColors.primaryStrong, textColor: AppColors.onPrimary)
                  else
                    InfoBadge(label),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
