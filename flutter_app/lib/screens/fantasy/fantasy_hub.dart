// Fantasy Mode (Feature 2): tab root. Signed out: what it is + sign in.
// Signed in: season points vs the suggested team, and one row per race.
// Single player only: no leagues, friends, chat or leaderboards.
import 'package:flutter/material.dart';

import '../../models/fantasy.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/accordion.dart' show ShortcutRow;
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
              const Text(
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
              side: const BorderSide(color: AppColors.textPrimary),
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
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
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
              SectionHeading('${fs.season} races', top: Space.md),
              const Text(
                'Replay races already happened: pick a team as if before the race. The result stays hidden '
                'until you save, and saving locks the team.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const Gap(Space.md),
              for (final r in fs.races.reversed) _RaceRow(race: r, onTap: () => _open(r.round)),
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
          const Text(
            'SEASON TOTAL',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1),
          ),
          Text(
            '${fs.totalPoints} pts',
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 32, fontWeight: FontWeight.w700),
          ),
          Text(
            fs.racesScored == 0
                ? 'No races scored yet. Pick a team for a race below.'
                : '${fs.racesScored} race${fs.racesScored == 1 ? '' : 's'} scored · suggested teams: ${fs.suggestedTotalPoints} pts '
                      '(${diff >= 0 ? '+' : ''}$diff for you)',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _RaceRow extends StatelessWidget {
  const _RaceRow({required this.race, required this.onTap});
  final FantasySeasonRace race;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, strong) = switch (race.status) {
      'scored' => ('${race.points} pts', true),
      'saved' => ('Team saved', false),
      'locked' => ('Locked', false),
      'missed' => ('Missed', false),
      _ => ('Pick team', true),
    };
    final sub = [
      'Round ${race.round}',
      race.mode == 'live' ? 'Live' : 'Replay',
      if (race.status == 'scored' && race.suggestedPoints != null) 'suggested ${race.suggestedPoints} pts',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: BlushCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    race.event,
                    style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  Text(sub, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: strong ? AppColors.textPrimary : AppColors.textSecondary,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textPrimary),
          ],
        ),
      ),
    );
  }
}
