// Glossary (Profile -> Learn): every term from the "?" help, in one list
// (design/DESIGN.md v2, section 7).
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/glossary.dart';
import '../../widgets/common.dart';

class GlossaryScreen extends StatelessWidget {
  const GlossaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final terms = Glossary.terms.entries.toList()..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
    return PageScaffold(
      title: 'Glossary',
      children: [
        Text('Short explanations of the F1 and prediction words used in the app. '
            'The same text opens from every "?" button.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        const Gap(Space.md),
        BlushCard(
          radius: Radii.large,
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, e) in terms.indexed) ...[
              if (i > 0) Divider(height: 1, color: AppColors.divider),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.md),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.key.toUpperCase(), style: Theme.of(context).textTheme.titleSmall),
                  const Gap(Space.xs),
                  Text(e.value, style: TextStyle(color: AppColors.textPrimary, fontSize: 13, height: 1.4)),
                ]),
              ),
            ],
          ]),
        ),
      ],
    );
  }
}
