// Fantasy Mode: how it works (rules, prices and scoring guide), from GET /fantasy/rules.
import 'package:flutter/material.dart';

import '../../models/fantasy.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common.dart';

class FantasyRulesScreen extends StatelessWidget {
  const FantasyRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<FantasyRules>(
      load: s.api.fantasyRules,
      wrapState: (child) => PageScaffold(title: 'How it works', children: [child]),
      builder: (context, r) => PageScaffold(
        title: 'How it works',
        children: [
          _RuleCard(
            icon: Icons.groups_rounded,
            title: 'Your team',
            text:
                'Pick ${r.teamDrivers} drivers and 1 constructor (team). '
                'Together they must cost no more than ${money(r.budget)}. Single player: you play against '
                'the suggested team, not against other people.',
          ),
          if (r.teamRule.isNotEmpty)
            _RuleCard(icon: Icons.swap_horiz_rounded, title: 'From race to race', text: r.teamRule),
          _RuleCard(icon: Icons.sell_rounded, title: 'Prices', text: r.priceRule),
          _RuleCard(icon: Icons.emoji_events_rounded, title: 'Scoring', text: r.scoringRule),
          BlushCard(
            radius: Radii.large,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FINISHING POSITION POINTS',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const Gap(Space.sm),
                Wrap(
                  spacing: Space.sm,
                  runSpacing: Space.sm,
                  children: [
                    for (final e in r.finishPoints.entries)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceRaised,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'P${e.key}: ${e.value}',
                          style: TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
                const Gap(Space.sm),
                Text(
                  'Example: starts P8, finishes P5 → 10 + 3 places gained = 13 points.',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 12),
                ),
              ],
            ),
          ),
          const Gap(Space.md),
          _RuleCard(icon: Icons.lock_clock_rounded, title: 'When picks lock', text: r.lockRule),
          _RuleCard(
            icon: Icons.auto_graph_rounded,
            title: 'Predicted points and suggested team',
            text:
                '${r.predictionRule} The "Suggested team" button picks the team with the most predicted '
                'points that fits the budget. After the race you can see how your team did against it.',
          ),
          const DisclaimerBanner(
            text:
                'Fantasy Mode is a learning game inside Pole Position. It is not the official F1 game and '
                'involves no money or prizes.',
          ),
        ],
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.md),
    child: BlushCard(
      radius: Radii.large,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.textPrimary, size: 22),
          const Gap(Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
                const Gap(Space.xs),
                Text(text, style: TextStyle(color: AppColors.textPrimary, fontSize: 13, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
