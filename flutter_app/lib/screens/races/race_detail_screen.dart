// Race detail (design/DESIGN.md v2, section 5.2): tabs Result | Qualifying | Analysis for the
// selected race (shared AppState). Replaces the v1 "Race analysis" screen.
// Data: GET /results/{season}/{round} (no race times, so points instead of gaps; DNS only,
// because drivers who did not finish get a back-of-field position in the data).
import 'package:flutter/material.dart';

import '../../models/race.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatars.dart';
import '../../widgets/broadcast.dart';
import '../../widgets/common.dart';
import '../analytics/driver_details_screen.dart';
import '../nav.dart';

enum RaceTab { result, qualifying, analysis }

class RaceDetailScreen extends StatefulWidget {
  const RaceDetailScreen({super.key, this.initialTab = RaceTab.result});
  final RaceTab initialTab;
  @override
  State<RaceDetailScreen> createState() => _RaceDetailScreenState();
}

class _RaceDetailScreenState extends State<RaceDetailScreen> {
  late RaceTab _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final race = s.race;
    if (race == null) {
      return const PageScaffold(
        title: 'Race',
        children: [EmptyView(message: 'No race selected.')],
      );
    }
    return PageScaffold(
      title: race.event,
      children: [
        Row(
          children: [
            FlagCircle(countryCode: race.countryCode, size: 28),
            const Gap(Space.sm),
            Expanded(
              child: Text(
                'Round ${race.round} · ${race.season}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
            const InfoBadge('FINISHED'),
          ],
        ),
        const Gap(Space.lg),
        SegmentedTabs<RaceTab>(
          value: _tab,
          options: const {RaceTab.result: 'Result', RaceTab.qualifying: 'Qualifying', RaceTab.analysis: 'Analysis'},
          onChanged: (v) => setState(() => _tab = v),
        ),
        const Gap(Space.md),
        FutureView<RaceResults>(
          keys: [race.season, race.round],
          load: () => s.api.results(race.season, race.round),
          builder: (context, r) => switch (_tab) {
            RaceTab.result => _ResultTab(r: r),
            RaceTab.qualifying => _QualifyingTab(r: r),
            RaceTab.analysis => _AnalysisTab(r: r),
          },
        ),
      ],
    );
  }
}

String gridLabel(int? grid) => grid == null ? '–' : (grid == 0 ? 'PL' : '$grid');

/// Starting place used for "places gained": a pit-lane start (grid 0) counts as the back of the grid.
int? startPlace(ResultRow e, int field) =>
    e.gridPosition == null ? null : (e.gridPosition == 0 ? field : e.gridPosition!);

/// Grid place minus finishing place (positive = places gained); null if unknown or did not start.
int? placesGained(ResultRow e, int field) {
  final start = startPlace(e, field);
  return (start == null || e.position == null) ? null : start - e.position!;
}

/// "+5 places" (success), "−3 places" (warning), "DNS"; null when nothing to show.
Widget? changeBadge(ResultRow e, int field) {
  if (e.position == null) return const InfoBadge('DNS');
  final g = placesGained(e, field);
  if (g == null || g == 0) return null;
  final word = g.abs() == 1 ? 'place' : 'places';
  return g > 0 ? InfoBadge('+$g $word', color: AppColors.success) : InfoBadge('−${-g} $word', color: AppColors.warning);
}

/// Arrow and number next to the finishing position: green up = places gained, red down = places lost,
/// grey dash = same place (or no start). The number is always shown, so colour is not the only signal.
class PlacesChange extends StatelessWidget {
  const PlacesChange({super.key, required this.gained});
  final int? gained;

  @override
  Widget build(BuildContext context) {
    final g = gained;
    final (icon, color, label, text) = switch (g) {
      null => (Icons.remove_rounded, AppColors.textSecondary, 'No change shown', ''),
      0 => (Icons.remove_rounded, AppColors.textSecondary, 'Same place as the start', ''),
      > 0 => (Icons.arrow_upward_rounded, AppColors.gain, 'Gained $g ${g == 1 ? 'place' : 'places'}', '$g'),
      _ => (Icons.arrow_downward_rounded, AppColors.primaryText, 'Lost ${-g} ${g == -1 ? 'place' : 'places'}', '${-g}'),
    };
    return Semantics(
      label: label,
      excludeSemantics: true,
      // Shrinks for two-digit numbers or large system text instead of overflowing.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: color),
          if (text.isNotEmpty) Text(text, style: headingFont(fontSize: 15, color: color)),
        ]),
      ),
    );
  }
}

/// Column labels above a list, with optional "?" help.
class _ListHeader extends StatelessWidget {
  const _ListHeader({required this.left, this.leftTerm, required this.right, this.rightTerm});
  final String left;
  final String? leftTerm;
  final String right;
  final String? rightTerm;
  static const _style = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1,
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: leftTerm == null
            ? Text(left, style: _style)
            : Align(
                alignment: Alignment.centerLeft,
                child: TermLabel(left, term: leftTerm, style: _style),
              ),
      ),
      rightTerm == null ? Text(right, style: _style) : TermLabel(right, term: rightTerm, style: _style),
    ],
  );
}

/// Timing-tower row: position box, team stripe, avatar, name + team (+ badges), value on the right.
class TowerRow extends StatelessWidget {
  const TowerRow({
    super.key,
    required this.position,
    required this.e,
    required this.value,
    this.badges = const [],
    this.semanticsLabel,
    this.change,
  });
  final int? position;
  final ResultRow e;
  final String value;
  final List<Widget> badges;
  final String? semanticsLabel;
  final Widget? change; // places gained/lost next to the position box (Result tab)

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: semanticsLabel != null,
      child: InkWell(
        onTap: () => push(context, DriverDetailsScreen(code: e.driver, season: s.season)),
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.xs + 2),
            child: Row(
              children: [
                PositionBox(position, size: 28),
                if (change != null) SizedBox(width: 40, child: change),
                const Gap(Space.sm),
                Expanded(
                  child: TeamStripe(
                    team: e.team,
                    child: Row(
                      children: [
                        DriverAvatar(code: e.driver, team: e.team, size: 32, highlight: e.driver == s.favouriteDriver),
                        const Gap(Space.md),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.driverName.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const Gap(2),
                              Wrap(
                                spacing: Space.xs + 2,
                                runSpacing: 2,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(e.team, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                  ...badges,
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Gap(Space.sm),
                        Text(value, style: headingFont(fontSize: 17, color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- Result ----------

class _ResultTab extends StatelessWidget {
  const _ResultTab({required this.r});
  final RaceResults r;
  @override
  Widget build(BuildContext context) {
    final field = r.results.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlushCard(
          padding: const EdgeInsets.fromLTRB(Space.md, Space.xs, Space.md, Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _ListHeader(left: 'POSITION · DRIVER', right: 'POINTS', rightTerm: 'Points'),
              for (final e in r.results)
                TowerRow(
                  position: e.position,
                  e: e,
                  value: pts(e.points),
                  badges: [if (e.position == null) const InfoBadge('DNS')],
                  change: PlacesChange(gained: placesGained(e, field)),
                  semanticsLabel:
                      '${e.position == null ? 'Did not start' : 'P${e.position}'}, ${e.driverName}, ${e.team}, '
                      'grid ${gridLabel(e.gridPosition)}, ${pts(e.points)} points',
                ),
            ],
          ),
        ),
        const Gap(Space.md),
        const Row(
          children: [
            Expanded(
              child: Text(
                'Arrows: places gained (up) or lost (down) from the starting place. DNS = did not start.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ),
            HelpIcon('Places gained', size: 16),
          ],
        ),
        const Text(
          'Drivers who did not finish are listed in the position given in the data.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}

// ---------- Qualifying ----------

class _QualifyingTab extends StatelessWidget {
  const _QualifyingTab({required this.r});
  final RaceResults r;
  @override
  Widget build(BuildContext context) {
    final rows = [...r.results]..sort((a, b) => (a.qualifyingPosition ?? 999).compareTo(b.qualifyingPosition ?? 999));
    final pole = rows.where((e) => e.qualifyingPosition == 1).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pole != null) ...[
          BlushCard(
            child: Row(
              children: [
                const Icon(Icons.timer_rounded, color: AppColors.primary),
                const Gap(Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const TermLabel(
                        'POLE POSITION',
                        term: 'Pole position',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      Text(
                        pole.driverName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: headingFont(fontSize: 22, color: AppColors.textPrimary),
                      ),
                      Text(pole.team, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
                DriverAvatar(code: pole.driver, team: pole.team, size: 44),
              ],
            ),
          ),
          const Gap(Space.md),
        ],
        BlushCard(
          padding: const EdgeInsets.fromLTRB(Space.md, Space.xs, Space.md, Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _ListHeader(left: 'QUALIFYING ORDER', leftTerm: 'Qualifying', right: 'GRID', rightTerm: 'Grid'),
              for (final e in rows)
                TowerRow(
                  position: e.qualifyingPosition,
                  e: e,
                  value: gridLabel(e.gridPosition),
                  badges: [
                    if (e.qualifyingPosition == 1)
                      const InfoBadge('POLE', color: AppColors.primaryStrong, textColor: AppColors.onPrimary),
                    if (e.qualifyingPosition == null) const InfoBadge('NO TIME'),
                    if (e.gridPosition == 0)
                      const InfoBadge('PIT LANE')
                    else if (e.gridPosition != null &&
                        e.qualifyingPosition != null &&
                        e.gridPosition != e.qualifyingPosition)
                      InfoBadge('STARTS P${e.gridPosition}', color: AppColors.warning),
                  ],
                  semanticsLabel:
                      '${e.qualifyingPosition == null ? 'No qualifying time' : 'Qualified P${e.qualifyingPosition}'}, '
                      '${e.driverName}, ${e.team}, grid ${gridLabel(e.gridPosition)}',
                ),
            ],
          ),
        ),
        const Gap(Space.md),
        const Text(
          'The grid can differ from qualifying because of penalties or pit-lane starts (PL). '
          'NO TIME = no qualifying time in the data.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}

// ---------- Analysis ----------

class _AnalysisTab extends StatelessWidget {
  const _AnalysisTab({required this.r});
  final RaceResults r;
  @override
  Widget build(BuildContext context) {
    final field = r.results.length;
    final moves = [
      for (final e in r.results)
        if (placesGained(e, field) != null) (e, placesGained(e, field)!),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    final maxAbs = moves.fold<int>(1, (m, x) => x.$2.abs() > m ? x.$2.abs() : m);
    final best = moves.isEmpty ? null : moves.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlushCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CardHeader('Who gained the most places?'),
              if (best != null && best.$2 > 0)
                Text(
                  '${best.$1.driverName} gained ${best.$2} ${best.$2 == 1 ? 'place' : 'places'} '
                  '(grid ${gridLabel(best.$1.gridPosition)} → P${best.$1.position}).',
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                ),
              const Gap(Space.md),
              for (final (e, g) in moves) _GainBar(e: e, gained: g, maxAbs: maxAbs),
              const Gap(Space.sm),
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Right = places gained, left = places lost (starting place minus finishing place). '
                    'A driver who did not finish counts with the position given in the data.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ),
                  HelpIcon('Places gained', size: 16),
                ],
              ),
            ],
          ),
        ),
        const Gap(Space.md),
        BlushCard(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Space.sm),
                child: Row(
                  children: [Expanded(child: Text('START → FINISH', style: _ListHeader._style))],
                ),
              ),
              for (final (i, e) in r.results.indexed) ...[
                if (i > 0) const Divider(height: 1),
                _StartFinishRow(e: e, field: field),
              ],
              const Gap(Space.sm),
              const Text(
                'PL = pit-lane start (counted as the back of the grid).',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One driver in the "places gained" chart: bars grow right (gained, success) or left (lost, warning)
/// from the centre line. Colour is never the only signal: the number is written next to the bar.
class _GainBar extends StatelessWidget {
  const _GainBar({required this.e, required this.gained, required this.maxAbs});
  final ResultRow e;
  final int gained;
  final int maxAbs;

  @override
  Widget build(BuildContext context) {
    final frac = gained.abs() / maxAbs;
    final label = gained > 0 ? '+$gained' : '$gained';
    final color = gained > 0 ? AppColors.success : AppColors.warning;
    Widget half(bool right) => Expanded(
      child: Align(
        alignment: right ? Alignment.centerLeft : Alignment.centerRight,
        child: FractionallySizedBox(
          widthFactor: (right ? gained > 0 : gained < 0) ? frac : 0,
          child: Container(
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.horizontal(
                left: right ? Radius.zero : const Radius.circular(4),
                right: right ? const Radius.circular(4) : Radius.zero,
              ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      label: '${e.driverName}: ${gained >= 0 ? 'gained $gained' : 'lost ${-gained}'} places',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: Text(e.driver, style: headingFont(fontSize: 14, color: AppColors.textPrimary)),
            ),
            half(false),
            Container(width: 1, height: 18, color: AppColors.divider),
            half(true),
            SizedBox(
              width: 34,
              child: Text(
                gained == 0 ? '0' : label,
                textAlign: TextAlign.right,
                style: headingFont(fontSize: 14, color: gained == 0 ? AppColors.textSecondary : color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StartFinishRow extends StatelessWidget {
  const _StartFinishRow({required this.e, required this.field});
  final ResultRow e;
  final int field;
  @override
  Widget build(BuildContext context) {
    final change = placesGained(e, field);
    return Semantics(
      label:
          '${e.driverName}: grid ${gridLabel(e.gridPosition)}, finished ${e.position ?? 'did not start'}, '
          '${change == null
              ? ''
              : change >= 0
              ? 'gained $change'
              : 'lost ${-change}'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            DriverAvatar(code: e.driver, team: e.team, size: 30),
            const Gap(Space.md),
            Expanded(
              child: Text(
                e.driverName.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '${gridLabel(e.gridPosition)} → ${e.position == null ? 'DNS' : 'P${e.position}'}',
              style: headingFont(fontSize: 15, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
            ),
            const Gap(Space.md),
            SizedBox(
              width: 70,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(fit: BoxFit.scaleDown, child: changeBadge(e, field) ?? const InfoBadge('±0')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
