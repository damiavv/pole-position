// Race cards in a horizontal carousel. The selected race is shared by all
// carousels (Home, Race analysis, Predictions) through AppState.
import 'package:flutter/material.dart';

import '../models/race.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'avatars.dart';

class RaceCard extends StatelessWidget {
  const RaceCard({super.key, required this.race, required this.selected, required this.onTap});
  final Race race;
  final bool selected;
  final VoidCallback onTap;
  static const width = 168.0;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        label: '${race.event}, round ${race.round}, ${race.season}',
        excludeSemantics: true,
        child: Material(
          color: selected ? AppColors.blush : AppColors.blush.withValues(alpha: 0.85),
          shape: RoundedRectangleBorder(
            borderRadius: Radii.cardRadius,
            side: BorderSide(color: selected ? AppColors.selectedBorder : Colors.transparent, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: width,
              child: Padding(
                padding: const EdgeInsets.all(Space.md),
                child: Row(children: [
                  FlagCircle(countryCode: race.countryCode, size: 30),
                  const Gap(Space.sm),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(race.shortName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall!.copyWith(fontSize: 13, height: 1.2)),
                        const Gap(2),
                        Text('Round ${race.round} · ${race.season}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.mutedOnCard, fontSize: 11, fontWeight: FontWeight.w400)),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

class RaceCarousel extends StatefulWidget {
  const RaceCarousel({super.key});
  @override
  State<RaceCarousel> createState() => _RaceCarouselState();
}

class _RaceCarouselState extends State<RaceCarousel> {
  final _controller = ScrollController();
  int? _scrolledTo;
  int? _season;

  void _scrollToSelected(AppState s) {
    final i = s.races.indexWhere((r) => r.round == s.round);
    if (i < 0 || (_scrolledTo == s.round && _season == s.season)) return;
    final jump = _season != s.season || _scrolledTo == null;
    _scrolledTo = s.round;
    _season = s.season;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_controller.hasClients) return;
      final target = (i * (RaceCard.width + Space.sm) - Space.xl)
          .clamp(0.0, _controller.position.maxScrollExtent);
      jump
          ? _controller.jumpTo(target)
          : _controller.animateTo(target, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    _scrollToSelected(s);
    if (s.races.isEmpty) {
      return const SizedBox(
          height: 40, child: Text('No races in this season yet.', style: TextStyle(color: AppColors.blush)));
    }
    return SizedBox(
      height: 76,
      // Bleed to the screen edges so cards scroll under the side margin.
      child: LayoutBuilder(
        builder: (context, c) => OverflowBox(
        maxWidth: c.maxWidth + 2 * Space.xl,
        child: ListView.separated(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Space.xl),
          itemCount: s.races.length,
          separatorBuilder: (_, _) => const Gap(Space.sm),
          itemBuilder: (_, i) {
            final r = s.races[i];
            return RaceCard(race: r, selected: r.round == s.round, onTap: () => s.setRound(r.round));
          },
        ),
        ),
      ),
    );
  }
}
