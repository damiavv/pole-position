// "Race-weekend broadcast" building blocks (design/DESIGN.md v2, sections 2.3 and 6):
// position box, team stripe, chance bar and the "?" help.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/glossary.dart';

/// Position number in a square, like a TV timing tower. P1–P3 are red.
class PositionBox extends StatelessWidget {
  const PositionBox(this.position, {super.key, this.size = 30});
  final int? position; // null = no position (e.g. did not start)
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = position;
    final top3 = p != null && p >= 1 && p <= 3;
    return Semantics(
      label: p == null ? 'No position' : 'Position $p',
      excludeSemantics: true,
      child: Container(
        constraints: BoxConstraints(minWidth: size, minHeight: size),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: top3 ? AppColors.primaryStrong : AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          p == null ? '–' : '$p',
          style: headingFont(fontSize: size * 0.58, color: top3 ? AppColors.onPrimary : AppColors.textPrimary),
        ),
      ),
    );
  }
}

/// Draws a 4 dp bar in the team colour along the left edge of [child].
class TeamStripe extends StatelessWidget {
  const TeamStripe({super.key, required this.team, required this.child, this.width = 4});
  final String? team;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            width: width,
            decoration: BoxDecoration(
              color: AppColors.teamOnDark(team),
              borderRadius: BorderRadius.circular(width),
            ),
          ),
          const Gap(Space.sm),
          Expanded(child: child),
        ]),
      );
}

/// Red bar on a dark track. [fraction] is 0–1 of the bar's width.
class ChanceBar extends StatelessWidget {
  const ChanceBar({super.key, required this.fraction, this.height = 8, this.color});
  final double fraction;
  final double height;
  final Color? color; // default: primary

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Stack(children: [
          Container(height: height, color: AppColors.surfaceRaised),
          FractionallySizedBox(
            widthFactor: fraction.clamp(0.0, 1.0),
            child: Container(height: height, color: color ?? AppColors.primary),
          ),
        ]),
      );
}

/// Small "?" button next to an F1 term; opens a one-sentence explanation.
class HelpIcon extends StatelessWidget {
  const HelpIcon(this.term, {super.key, this.text, this.size = 18});
  final String term;
  final String? text; // own text instead of the glossary entry
  final double size;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'What is "$term"?',
        onPressed: () => showHelp(context, term, text: text),
        icon: Icon(Icons.help_outline_rounded, size: size, color: AppColors.textSecondary),
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        padding: EdgeInsets.zero,
      );
}

/// Bottom sheet with a term and its explanation.
Future<void> showHelp(BuildContext context, String term, {String? text}) => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true, // covers the bottom navigation bar too
      builder: (context) => SafeArea(
        // Scrolls when the text is long or the system text size is large.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(term.toUpperCase(), style: Theme.of(context).textTheme.titleMedium),
            const Gap(Space.sm),
            Text(text ?? Glossary.explain(term), style: const TextStyle(fontSize: 15, height: 1.4)),
            const Gap(Space.lg),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Got it')),
            ),
          ]),
        ),
      ),
    );

/// Text label with a "?" next to it.
class TermLabel extends StatelessWidget {
  const TermLabel(this.label, {super.key, this.term, this.style});
  final String label;
  final String? term; // glossary key (defaults to the label)
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(child: Text(label, style: style)),
        HelpIcon(term ?? label, size: 16),
      ]);
}

/// Small rounded label, e.g. "+5 places" or "DNS". Always text, never colour alone.
class InfoBadge extends StatelessWidget {
  const InfoBadge(this.text, {super.key, this.color, this.textColor});
  final String text;
  final Color? color; // default: surfaceRaised
  final Color? textColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: color ?? AppColors.surfaceRaised, borderRadius: BorderRadius.circular(999)),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: textColor ?? (color == null ? AppColors.textPrimary : AppColors.readableOn(color!)),
            fontFeatures: tabular,
          ),
        ),
      );
}
