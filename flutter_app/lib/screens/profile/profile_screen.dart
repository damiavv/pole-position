// Screen 16: Profile. Favourites and default season are stored on the device with
// shared_preferences. The account card (Fantasy Mode login, Firebase Auth) is at the top.
import 'package:flutter/material.dart';

import '../../config.dart';
import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/accordion.dart' show ShortcutRow;
import '../../widgets/avatars.dart';
import '../../widgets/common.dart';
import '../fantasy/sign_in_screen.dart';
import '../nav.dart';
import '../predictions/insights_screen.dart';
import 'about_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final latest = s.latestSeason;
    return PageScaffold(
      title: 'Profile',
      children: [
        ListenableBuilder(
          listenable: s.auth,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.only(bottom: Space.md),
            child: BlushCard(
              radius: Radii.large,
              child: Row(children: [
                Icon(Icons.account_circle_rounded, color: AppColors.textPrimary, size: 32),
                const Gap(Space.md),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('ACCOUNT (FANTASY MODE)',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
                    Text(
                      !s.auth.available ? 'Login not set up' : (s.auth.userLabel ?? 'Not signed in'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ]),
                ),
                if (s.auth.available)
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: AppColors.textPrimary),
                    onPressed: s.auth.signedIn ? s.auth.signOut : () => push(context, const SignInScreen()),
                    child: Text(s.auth.signedIn ? 'Sign out' : 'Sign in'),
                  ),
              ]),
            ),
          ),
        ),
        FutureView<(Standings, Standings)>(
          keys: [latest],
          load: () async => (await s.api.driverStandings(latest), await s.api.teamStandings(latest)),
          builder: (context, data) {
            final (drivers, teams) = data;
            final favDriverRow = drivers.rows.where((r) => r.driver == s.favouriteDriver).firstOrNull;
            return Column(children: [
              _SettingCard(
                title: 'Favourite driver',
                value: favDriverRow?.driverName ?? s.favouriteDriver ?? 'None',
                leading: s.favouriteDriver == null
                    ? null
                    : DriverAvatar(code: s.favouriteDriver!, team: favDriverRow?.team, size: 36),
                options: [
                  PopupMenuItem(value: '', child: Text('None', style: TextStyle(color: AppColors.textPrimary))),
                  for (final r in drivers.rows)
                    PopupMenuItem(
                      value: r.driver,
                      child: Text('${r.driverName} (${r.team})', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                    ),
                ],
                onSelected: (v) => s.setFavouriteDriver(v.isEmpty ? null : v),
              ),
              _SettingCard(
                title: 'Favourite team',
                value: s.favouriteTeam ?? 'None',
                leading: s.favouriteTeam == null ? null : TeamBadge(team: s.favouriteTeam!, size: 36),
                options: [
                  PopupMenuItem(value: '', child: Text('None', style: TextStyle(color: AppColors.textPrimary))),
                  for (final r in teams.rows)
                    PopupMenuItem(value: r.team, child: Text(r.team, style: TextStyle(color: AppColors.textPrimary))),
                ],
                onSelected: (v) => s.setFavouriteTeam(v.isEmpty ? null : v),
              ),
            ]);
          },
        ),
        _SettingCard(
          title: 'Default season',
          value: s.defaultSeason == null ? 'Latest ($latest)' : '${s.defaultSeason}',
          options: [
            PopupMenuItem(value: '', child: Text('Latest', style: TextStyle(color: AppColors.textPrimary))),
            for (final y in s.seasons.reversed)
              PopupMenuItem(value: '$y', child: Text('$y', style: TextStyle(color: AppColors.textPrimary))),
          ],
          onSelected: (v) {
            final y = int.tryParse(v);
            s.setDefaultSeason(y);
            s.setSeason(y ?? latest);
          },
        ),
        _SettingCard(
          title: 'Appearance',
          value: switch (s.themeMode) {
            ThemeMode.dark => 'Dark',
            ThemeMode.light => 'Light',
            ThemeMode.system => 'Same as device',
          },
          leading: Icon(AppColors.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              color: AppColors.textPrimary),
          options: [
            for (final (m, label) in const [
              (ThemeMode.dark, 'Dark'),
              (ThemeMode.light, 'Light'),
              (ThemeMode.system, 'Same as device'),
            ])
              PopupMenuItem(value: m.name, child: Text(label, style: TextStyle(color: AppColors.textPrimary))),
          ],
          onSelected: (v) => s.setThemeMode(AppState.themeModeFromName(v)),
        ),
        Text('Your favourite driver is highlighted in lists and tables. Settings are saved on this device.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        const SectionHeading('About'),
        ShortcutRow(
          title: 'About the predictions',
          icon: Icons.lightbulb_rounded,
          onTap: () => push(context, const InsightsScreen()),
        ),
        ShortcutRow(
          title: 'Data and methodology',
          icon: Icons.menu_book_rounded,
          onTap: () => push(context, const AboutScreen()),
        ),
        const Gap(Space.sm),
        BlushCard(
          radius: Radii.large,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('DATA AND CREDITS', style: Theme.of(context).textTheme.titleSmall),
            const Gap(Space.xs),
            Text(
              'Race data from FastF1, seasons ${s.seasons.isEmpty ? '' : '${s.seasons.first}–${s.seasons.last}'}. '
              'Grand Prix results only (no sprint races). Not affiliated with Formula 1.',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
            ),
            const Gap(Space.sm),
            Text('App version $appVersion · Server $apiBaseUrl',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
          ]),
        ),
      ],
    );
  }
}

class _SettingCard extends StatelessWidget {
  const _SettingCard({required this.title, required this.value, required this.options, required this.onSelected, this.leading});
  final String title;
  final String value;
  final Widget? leading;
  final List<PopupMenuEntry<String>> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Space.md),
        child: Material(
          color: AppColors.surface,
          borderRadius: Radii.largeRadius,
          clipBehavior: Clip.antiAlias,
          child: PopupMenuButton<String>(
            tooltip: 'Change $title',
            color: AppColors.surface,
            onSelected: onSelected,
            itemBuilder: (_) => options,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 12),
              child: Row(children: [
                if (leading != null) ...[leading!, const Gap(Space.md)],
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title.toUpperCase(), style: Theme.of(context).textTheme.titleSmall),
                    Text(value, style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ]),
                ),
                Icon(Icons.edit_rounded, color: AppColors.textPrimary, size: 20),
              ]),
            ),
          ),
        ),
      );
}
