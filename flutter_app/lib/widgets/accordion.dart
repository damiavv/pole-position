// Accordion sections (the prototype's main menu pattern) and shortcut rows.
// Built by hand rather than with ExpansionTile, to get the prototype's shape.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class AccordionSection extends StatefulWidget {
  const AccordionSection({super.key, required this.title, required this.children, this.initiallyOpen = false, this.icon});
  final String title;
  final List<Widget> children;
  final bool initiallyOpen;
  final IconData? icon;
  @override
  State<AccordionSection> createState() => _AccordionSectionState();
}

class _AccordionSectionState extends State<AccordionSection> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Material(
        color: AppColors.surface,
        borderRadius: Radii.largeRadius,
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          Semantics(
            expanded: _open,
            button: true,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
                  child: Row(children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, color: AppColors.textPrimary, size: 22),
                      const Gap(Space.md),
                    ],
                    Expanded(
                      child: Text(widget.title.toUpperCase(), style: Theme.of(context).textTheme.titleMedium),
                    ),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(Icons.expand_more_rounded, color: AppColors.textPrimary),
                    ),
                  ]),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _open
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.sm),
                    child: Column(children: widget.children),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ]),
      ),
    );
  }
}

/// Row inside an accordion: optional leading widget, uppercase text, chevron.
class AccordionRow extends StatelessWidget {
  const AccordionRow({super.key, required this.text, this.leading, this.trailingText, this.onTap, this.subtitle});
  final String text;
  final String? subtitle;
  final Widget? leading;
  final String? trailingText;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Column(children: [
        const Divider(),
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              if (leading != null) ...[leading!, const Gap(Space.md)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(text.toUpperCase(),
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
                  if (subtitle != null)
                    Text(subtitle!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ]),
              ),
              if (trailingText != null)
                Text(trailingText!,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
              if (onTap != null) const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
            ]),
          ),
        ),
      ]);
}

/// Accordion-style row that navigates directly (Home quick access).
class ShortcutRow extends StatelessWidget {
  const ShortcutRow({super.key, required this.title, required this.icon, required this.onTap});
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Space.md),
        child: Material(
          color: AppColors.surface,
          borderRadius: Radii.largeRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
                child: Row(children: [
                  Icon(icon, color: AppColors.textPrimary, size: 22),
                  const Gap(Space.md),
                  Expanded(child: Text(title.toUpperCase(), style: Theme.of(context).textTheme.titleMedium)),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textPrimary),
                ]),
              ),
            ),
          ),
        ),
      );
}
