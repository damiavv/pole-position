// Probability bars and the "most likely podium" visual.
import 'package:flutter/material.dart';

import '../models/prediction.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'avatars.dart';
import 'common.dart';

class ProbabilityBarRow extends StatelessWidget {
  const ProbabilityBarRow({
    super.key,
    required this.rank,
    required this.driver,
    required this.value,
    this.maxValue = 1,
    this.highlight = false,
    this.onTap,
    this.caption,
  });
  final int rank;
  final DriverLike driver; // race or qualifying prediction
  final double value; // 0–1
  final double maxValue; // scale bars to the largest value in the list
  final bool highlight;
  final VoidCallback? onTap;
  final String? caption; // short note next to the name, e.g. "Qualified P3"

  @override
  Widget build(BuildContext context) {
    final fraction = maxValue <= 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);
    return Semantics(
      label: '$rank. ${driver.driverName}, ${driver.team}, ${pct(value)}${caption == null ? '' : ', $caption'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.sm),
          child: Row(children: [
            SizedBox(
              width: 26,
              child: Text('$rank',
                  style: const TextStyle(color: AppColors.maroon, fontWeight: FontWeight.w700, fontSize: 14)),
            ),
            DriverAvatar(code: driver.driver, team: driver.team, size: 36, highlight: highlight),
            const Gap(Space.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(driver.driverName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.maroon, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
                  ),
                  if (caption != null) ...[
                    const Gap(Space.sm),
                    Text(caption!, style: const TextStyle(color: AppColors.mutedOnCard, fontSize: 11)),
                  ],
                ]),
                const Gap(Space.xs),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Stack(children: [
                    Container(height: 10, color: AppColors.blushSelected),
                    FractionallySizedBox(
                      widthFactor: fraction,
                      child: Container(height: 10, color: AppColors.coral),
                    ),
                  ]),
                ),
              ]),
            ),
            const Gap(Space.md),
            SizedBox(
              width: 54,
              child: Text(pct(value),
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: AppColors.maroon, fontWeight: FontWeight.w700, fontSize: 14)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Three coral blocks; the tallest is the highest podium chance.
/// Not P1/P2/P3: the model does not predict exact finishing positions.
class PodiumView extends StatelessWidget {
  const PodiumView({super.key, required this.top3, this.compact = false, this.onTap});
  final List<PredictedDriver> top3; // ordered by podium chance, highest first
  final bool compact;
  final void Function(PredictedDriver)? onTap;

  @override
  Widget build(BuildContext context) {
    if (top3.length < 3) return const SizedBox.shrink();
    final heights = compact ? [96.0, 74.0, 58.0] : [150.0, 118.0, 92.0];
    final order = [1, 0, 2]; // second-highest on the left, highest in the middle
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final i in order)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              child: _PodiumBlock(
                driver: top3[i],
                height: heights[i],
                compact: compact,
                onTap: onTap == null ? null : () => onTap!(top3[i]),
              ),
            ),
          ),
      ],
    );
  }
}

class _PodiumBlock extends StatelessWidget {
  const _PodiumBlock({required this.driver, required this.height, required this.compact, this.onTap});
  final PredictedDriver driver;
  final double height;
  final bool compact;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final onCard = compact; // compact version sits on a pink card
    final nameColor = onCard ? AppColors.maroon : AppColors.white;
    return Semantics(
      label: '${driver.driverName}, podium chance ${pct(driver.podiumChance)}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          DriverAvatar(code: driver.driver, team: driver.team, size: compact ? 40 : 56),
          const Gap(Space.xs),
          Text(compact ? driver.driver : driver.driverName.split(' ').last.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: nameColor, fontWeight: FontWeight.w700, fontSize: compact ? 12 : 14)),
          if (!compact)
            Text(driver.team,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.pink, fontSize: 11)),
          const Gap(Space.xs),
          Container(
            height: height,
            width: double.infinity,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: Space.md),
            decoration: const BoxDecoration(
              color: AppColors.coral,
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Column(children: [
              Text(pct(driver.podiumChance),
                  style: TextStyle(color: AppColors.maroon, fontWeight: FontWeight.w700, fontSize: compact ? 15 : 22)),
              if (!compact)
                const Text('podium\nchance',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.maroon, fontSize: 11, fontWeight: FontWeight.w600, height: 1.1)),
            ]),
          ),
        ]),
      ),
    );
  }
}
