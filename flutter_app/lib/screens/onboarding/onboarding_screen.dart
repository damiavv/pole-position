// First-launch introduction (DESIGN.md v2, section 4): three short screens,
// skippable, shown once and reopened from Profile ("Show the introduction again").
// 1 experience level (Beginner mode), 2 favourite driver and team (optional),
// 3 how predictions work -> Start. Choices are saved straight away in AppState.
import 'package:flutter/material.dart';

import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/avatars.dart';
import '../../widgets/common.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pages = 3;
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final last = _page == _pages - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.sm, 0),
            child: Row(children: [
              for (var i = 0; i < _pages; i++)
                Container(
                  width: i == _page ? 24 : 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: i == _page ? AppColors.primary : AppColors.surfaceRaised,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              const Gap(Space.sm),
              Text('Step ${_page + 1} of $_pages', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              const Spacer(),
              if (!last)
                TextButton(
                  onPressed: s.finishIntro,
                  style: TextButton.styleFrom(foregroundColor: AppColors.textPrimary),
                  child: const Text('Skip'),
                ),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey(_page), // each step starts at the top
              padding: const EdgeInsets.fromLTRB(Space.xl, Space.lg, Space.xl, Space.lg),
              child: switch (_page) {
                0 => const _LevelPage(),
                1 => const _FavouritesPage(),
                _ => const _PredictionsPage(),
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.lg),
            child: Row(children: [
              if (_page > 0) ...[
                TextButton(
                  onPressed: () => setState(() => _page--),
                  style: TextButton.styleFrom(foregroundColor: AppColors.textPrimary),
                  child: const Text('Back'),
                ),
                const Gap(Space.md),
              ],
              Expanded(
                child: FilledButton(
                  onPressed: last ? s.finishIntro : () => setState(() => _page++),
                  child: Text(last ? 'Start' : 'Next'),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.text);
  final String title, text;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Semantics(header: true, child: Text(title.toUpperCase(), style: Theme.of(context).textTheme.headlineMedium!.copyWith(fontSize: 28))),
        const Gap(Space.sm),
        Text(text, style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4)),
        const Gap(Space.lg),
      ]);
}

// ---------- 1. Experience level ----------

class _LevelPage extends StatelessWidget {
  const _LevelPage();

  static const _options = [
    ('new', Icons.school_rounded, 'Short explanations as you go, like "New to F1?" on Home.'),
    ('casual', Icons.sports_motorsports_rounded, 'You watch some races and know the basics.'),
    ('expert', Icons.speed_rounded, 'You know the sport well: no extra explanations.'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const PoleLogo(size: 34),
      const Gap(Space.xl),
      const _Heading('How well do you know F1?',
          'This sets how much the app explains. You can change it later in Profile.'),
      for (final (level, icon, text) in _options)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.md),
          child: _ChoiceCard(
            selected: s.experienceLevel == level,
            onTap: () => s.setExperienceLevel(level),
            child: Row(children: [
              Icon(icon, color: AppColors.textPrimary),
              const Gap(Space.md),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(AppState.experienceLevels[level]!.toUpperCase(), style: Theme.of(context).textTheme.titleSmall),
                  Text(text, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ]),
              ),
              if (s.experienceLevel == level) Icon(Icons.check_circle_rounded, color: AppColors.primaryText),
            ]),
          ),
        ),
      Text('Whatever you choose, every "?" button explains a word in plain language.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
    ]);
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({required this.selected, required this.onTap, required this.child});
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.largeRadius,
          side: BorderSide(color: selected ? AppColors.primary : AppColors.divider, width: selected ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(Space.lg), child: child),
        ),
      );
}

// ---------- 2. Favourite driver and team ----------

class _FavouritesPage extends StatelessWidget {
  const _FavouritesPage();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final season = s.latestSeason;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const _Heading('Pick your favourite driver and team',
          'Optional. Your favourites are highlighted everywhere and pinned at the top of lists. '
              'Tap again to remove.'),
      FutureView<(Standings, Standings)>(
        keys: [season],
        load: () async => (await s.api.driverStandings(season), await s.api.teamStandings(season)),
        builder: (context, data) {
          final (drivers, teams) = data;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('DRIVERS ($season)', style: Theme.of(context).textTheme.titleSmall),
            const Gap(Space.sm),
            Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
              for (final r in drivers.rows)
                _Pick(
                  label: (r.driverName ?? r.driver!).split(' ').last, // surname
                  tooltip: r.driverName ?? r.driver!,
                  selected: s.favouriteDriver == r.driver,
                  onTap: () => s.setFavouriteDriver(s.favouriteDriver == r.driver ? null : r.driver),
                  icon: DriverAvatar(code: r.driver!, team: r.team, size: 44, highlight: s.favouriteDriver == r.driver),
                ),
            ]),
            const Gap(Space.lg),
            Text('TEAMS ($season)', style: Theme.of(context).textTheme.titleSmall),
            const Gap(Space.sm),
            Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
              for (final r in teams.rows)
                _Pick(
                  label: r.team,
                  tooltip: r.team,
                  width: 92,
                  selected: s.favouriteTeam == r.team,
                  onTap: () => s.setFavouriteTeam(s.favouriteTeam == r.team ? null : r.team),
                  icon: TeamBadge(team: r.team, size: 44),
                ),
            ]),
          ]);
        },
      ),
    ]);
  }
}

class _Pick extends StatelessWidget {
  const _Pick({
    required this.label,
    required this.tooltip,
    required this.selected,
    required this.onTap,
    required this.icon,
    this.width = 64,
  });
  final String label, tooltip;
  final bool selected;
  final VoidCallback onTap;
  final Widget icon;
  final double width;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          selected: selected,
          label: tooltip,
          excludeSemantics: true,
          child: Material(
            color: selected ? AppColors.surfaceRaised : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: selected ? AppColors.primary : Colors.transparent, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: width,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.sm, horizontal: 4),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    icon,
                    const Gap(Space.xs),
                    Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.textPrimary, fontSize: 10, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

// ---------- 3. How predictions work ----------

class _PredictionsPage extends StatelessWidget {
  const _PredictionsPage();

  static const _points = [
    (Icons.timer_rounded, 'Before qualifying', 'Who is likely to take pole position (stage 1).'),
    (Icons.emoji_events_rounded, 'After qualifying', "Each driver's chance to win and to finish on the podium (stage 2)."),
    (Icons.history_rounded, 'Track record', 'How often our top pick really won, on races the models never saw.'),
    (Icons.science_rounded, 'What-if grid', 'Move drivers around an imaginary grid and see the chances change.'),
  ];

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const _Heading('How predictions work',
            "We estimate each driver's chances using qualifying and recent form. They're estimates, not guarantees."),
        BlushCard(
          radius: Radii.large,
          child: Column(children: [
            for (final (i, (icon, title, text)) in _points.indexed) ...[
              if (i > 0) const Gap(Space.md),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, color: AppColors.primaryText),
                const Gap(Space.md),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title.toUpperCase(), style: Theme.of(context).textTheme.titleSmall),
                    Text(text, style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                  ]),
                ),
              ]),
            ],
          ]),
        ),
        const Gap(Space.md),
        Text('Races can be affected by crashes, weather and strategy, which the models cannot see. '
            'This app is not for betting.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      ]);
}
