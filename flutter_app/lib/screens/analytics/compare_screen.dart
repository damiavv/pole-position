// Screen 8: Compare drivers (design/DESIGN.md v2, 5.3): two pickers, a one-sentence summary,
// side-by-side stats and one combined chart.
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/stats.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/avatars.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../theme/app_theme.dart';

class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key, required this.season, this.first});
  final int season;
  final String? first; // driver code picked first (from a driver page)
  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  late int _season = widget.season;
  late String? _a = widget.first;
  String? _b;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PageScaffold(
      title: 'Compare',
      trailing: SeasonPill(
        value: _season,
        seasons: s.seasons,
        onChanged: (v) => setState(() {
          _season = v;
          _a = _b = null; // drivers differ per season
        }),
      ),
      children: [
        FutureView<Standings>(
          keys: [_season],
          load: () => s.api.driverStandings(_season),
          builder: (context, st) {
            final rows = st.rows;
            if (rows.length < 2) return const EmptyView(message: 'Not enough drivers in this season.');
            final codes = rows.map((r) => r.driver!).toList();
            // Defaults: favourite driver (if raced this season) and the championship leader.
            final fav = s.favouriteDriver;
            final a = (_a != null && codes.contains(_a)) ? _a! : (fav != null && codes.contains(fav) ? fav : codes[0]);
            final b = _b ?? (a == codes[0] ? codes[1] : codes[0]);
            final teamOf = {for (final r in rows) r.driver!: r.team};
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                    child: _DriverPicker(
                        value: a, rows: rows, exclude: b, onChanged: (v) => setState(() => _a = v))),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: Space.sm),
                  child: Text('vs', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                ),
                Expanded(
                    child: _DriverPicker(
                        value: b, rows: rows, exclude: a, onChanged: (v) => setState(() => _b = v))),
              ]),
              const Gap(Space.lg),
              FutureView<Comparison>(
                keys: [_season, a, b],
                load: () => s.api.compare(_season, [a, b]),
                builder: (context, c) => _ComparisonView(c: c, teamOf: teamOf),
              ),
            ]);
          },
        ),
      ],
    );
  }
}

class _DriverPicker extends StatelessWidget {
  const _DriverPicker({required this.value, required this.rows, required this.exclude, required this.onChanged});
  final String value;
  final List<StandingRow> rows;
  final String exclude;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    final row = rows.firstWhere((r) => r.driver == value);
    return PopupMenuButton<String>(
      tooltip: 'Choose driver',
      onSelected: onChanged,
      color: AppColors.surface,
      itemBuilder: (_) => [
        for (final r in rows)
          if (r.driver != exclude)
            PopupMenuItem(
              value: r.driver,
              child: Row(children: [
                DriverAvatar(code: r.driver!, team: r.team, size: 28),
                const Gap(Space.sm),
                Text(r.driverName!, style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
              ]),
            ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 6),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
        child: Row(children: [
          DriverAvatar(code: row.driver!, team: row.team, size: 32),
          const Gap(Space.sm),
          Expanded(
            child: Text(row.driverName!.split(' ').last.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
          Icon(Icons.arrow_drop_down_rounded, color: AppColors.textPrimary),
        ]),
      ),
    );
  }
}

class _ComparisonView extends StatelessWidget {
  const _ComparisonView({required this.c, required this.teamOf});
  final Comparison c;
  final Map<String, String> teamOf;

  @override
  Widget build(BuildContext context) {
    final a = c.drivers[0];
    final b = c.drivers[1];
    final ca = AppColors.teamOnDark(a.team);
    final cb = AppColors.teamOnDark(b.team);
    final sameColour = ca == cb; // teammates: second line dashed
    String fmt(int? v) => v == null ? '–' : '$v';

    final stats = <(String, String, String, bool?)>[
      // (label, A, B, A better? null = no winner)
      ('Points', pts(a.summary.points), pts(b.summary.points), _better(a.summary.points, b.summary.points)),
      ('Wins', '${a.summary.wins}', '${b.summary.wins}', _better(a.summary.wins, b.summary.wins)),
      ('Podiums', '${a.summary.podiums}', '${b.summary.podiums}', _better(a.summary.podiums, b.summary.podiums)),
      ('Best finish', fmt(a.summary.bestFinish), fmt(b.summary.bestFinish),
          _better(b.summary.bestFinish ?? 99, a.summary.bestFinish ?? 99)),
      ('Avg finish', num1(a.summary.avgFinish), num1(b.summary.avgFinish),
          _better(b.summary.avgFinish ?? 99, a.summary.avgFinish ?? 99)),
      ('Avg grid', num1(a.summary.avgGrid), num1(b.summary.avgGrid),
          _better(b.summary.avgGrid ?? 99, a.summary.avgGrid ?? 99)),
      ('Races', '${a.summary.races}', '${b.summary.races}', null),
    ];

    final ha = c.headToHead[a.driver] ?? 0;
    final hb = c.headToHead[b.driver] ?? 0;
    final surnameA = a.driverName.split(' ').last;
    final surnameB = b.driverName.split(' ').last;
    final summary = c.racesCompared == null
        ? null
        : ha == hb
            ? '$surnameA and $surnameB each finished ahead in $ha of ${c.racesCompared} races.'
            : '${ha > hb ? surnameA : surnameB} finished ahead of ${ha > hb ? surnameB : surnameA} in '
                '${ha > hb ? ha : hb} of ${c.racesCompared} races.';

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (c.racesCompared != null)
        BlushCard(
          child: Column(children: [
            Text('HEAD-TO-HEAD', style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1)),
            const Gap(Space.xs),
            Text('${a.driver}  $ha – $hb  ${b.driver}',
                style: headingFont(color: AppColors.textPrimary, fontSize: 34)),
            Text(summary!,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            Text('Who finished ahead in the races both drivers started.',
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ]),
        ),
      const Gap(Space.md),
      BlushCard(
        padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.sm),
        child: Column(children: [
          Row(children: [
            DriverAvatar(code: a.driver, team: a.team, size: 36),
            const Spacer(),
            DriverAvatar(code: b.driver, team: b.team, size: 36),
          ]),
          const Gap(Space.xs),
          for (final (label, va, vb, aBetter) in stats) _SideBySide(label: label, a: va, b: vb, aBetter: aBetter),
          const Gap(Space.xs),
          Text('Bold colour = better value.', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        ]),
      ),
      const Gap(Space.md),
      StatChartCard(
        title: 'Points progression',
        subtitle: 'Cumulative Grand Prix points in ${c.season}',
        legend: ChartLegend(items: [(a.driver, ca, false), (b.driver, cb, sameColour)]),
        child: SeriesLineChart(
          minY: 0,
          valueLabel: (v) => pts(v),
          xLabel: (r) => a.rounds.firstWhere((x) => x.round == r, orElse: () => b.rounds.firstWhere((x) => x.round == r)).event,
          series: [
            ChartSeries(label: a.driver, color: ca, spots: [for (final r in a.rounds) FlSpot(r.round.toDouble(), r.cumulativePoints)]),
            ChartSeries(
                label: b.driver,
                color: cb,
                dashed: sameColour,
                spots: [for (final r in b.rounds) FlSpot(r.round.toDouble(), r.cumulativePoints)]),
          ],
        ),
      ),
    ]);
  }

  static bool? _better(num a, num b) => a == b ? null : a > b;
}

/// One stat: driver A's value on the left, the label in the middle, driver B's value on the right.
/// The better value is bold and red (colour is not the only signal: the note says "bold = better").
class _SideBySide extends StatelessWidget {
  const _SideBySide({required this.label, required this.a, required this.b, required this.aBetter});
  final String label;
  final String a;
  final String b;
  final bool? aBetter; // null = equal / no winner

  @override
  Widget build(BuildContext context) {
    TextStyle style(bool better) => headingFont(
        fontSize: 22,
        fontWeight: better ? FontWeight.w800 : FontWeight.w500,
        color: better ? AppColors.primaryText : AppColors.textPrimary);
    return Semantics(
      label: '$label: $a versus $b',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.divider))),
        child: Row(children: [
          Expanded(child: Text(a, style: style(aBetter == true))),
          Text(label.toUpperCase(),
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
          Expanded(child: Text(b, textAlign: TextAlign.right, style: style(aBetter == false))),
        ]),
      ),
    );
  }
}
