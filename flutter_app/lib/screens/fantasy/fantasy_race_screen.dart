// Fantasy Mode: one race. Pick 5 drivers + 1 constructor within the budget (with predicted
// points, a one-line reason and the suggested team), or see the locked team and its score.
import 'package:flutter/material.dart';

import '../../models/fantasy.dart';
import '../../models/race.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatars.dart';
import '../../widgets/broadcast.dart';
import '../../widgets/common.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// Local date and time, e.g. "6 Dec 2026, 17:00".
String localTime(DateTime t) {
  final l = t.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${l.day} ${_months[l.month - 1]} ${l.year}, ${two(l.hour)}:${two(l.minute)}';
}

class FantasyRaceScreen extends StatelessWidget {
  const FantasyRaceScreen({super.key, required this.season, required this.round});
  final int season;
  final int round;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureView<FantasyRace>(
      load: () async => s.api.fantasyRace(season, round, await s.fantasyToken()),
      wrapState: (child) => PageScaffold(title: 'Fantasy', children: [child]),
      builder: (context, race) => _RaceBody(initial: race),
    );
  }
}

class _RaceBody extends StatefulWidget {
  const _RaceBody({required this.initial});
  final FantasyRace initial;
  @override
  State<_RaceBody> createState() => _RaceBodyState();
}

class _RaceBodyState extends State<_RaceBody> {
  late FantasyRace _race = widget.initial;
  // Start with the saved team, otherwise with the team carried over from the last saved race.
  late final Set<String> _picked = {...(widget.initial.team?.drivers ?? widget.initial.carried?.drivers ?? const [])};
  late String? _constructor = widget.initial.team?.constructor ?? widget.initial.carried?.constructor;
  bool _busy = false;
  String? _error;

  double get _cost =>
      _picked.fold<double>(0, (t, c) => t + (_race.driverByCode(c)?.price ?? 0)) +
      (_constructor == null ? 0 : _race.constructorByName(_constructor!)?.price ?? 0);

  int get _predicted =>
      _picked.fold<int>(0, (t, c) => t + (_race.driverByCode(c)?.predictedPoints ?? 0)) +
      (_constructor == null ? 0 : _race.constructorByName(_constructor!)?.predictedPoints ?? 0);

  bool get _complete => _picked.length == 5 && _constructor != null;
  bool get _overBudget => _cost > _race.budget + 1e-9;

  void _toggle(String code) {
    setState(() {
      if (_picked.contains(code)) {
        _picked.remove(code);
      } else if (_picked.length < 5) {
        _picked.add(code);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('You already have 5 drivers. Remove one first.')));
      }
      _error = null;
    });
  }

  /// Picks that differ from the carried-over team (null = nothing was carried over).
  int? get _changes {
    final c = _race.carried;
    if (c == null) return null;
    return _picked.difference(c.drivers.toSet()).length +
        (_constructor != null && _constructor != c.constructor ? 1 : 0);
  }

  bool get _isCarried {
    final c = _race.carried;
    return c != null &&
        _constructor == c.constructor &&
        _picked.length == c.drivers.length &&
        _picked.containsAll(c.drivers);
  }

  void _useCarried() {
    final c = _race.carried;
    if (c == null) return;
    setState(() {
      _picked
        ..clear()
        ..addAll(c.drivers);
      _constructor = c.constructor;
      _error = null;
    });
  }

  void _useSuggested() {
    final sg = _race.suggested;
    if (sg == null) return;
    setState(() {
      _picked
        ..clear()
        ..addAll(sg.drivers);
      _constructor = sg.constructor;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_race.isReplay) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Save and lock?'),
          content: const Text(
            'This race already happened. Saving locks your team and shows the result. '
            'You cannot change it afterwards.',
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.textPrimary),
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save and lock')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    final s = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await s.api.saveFantasyTeam(
        _race.season,
        _race.round,
        await s.fantasyToken(),
        drivers: _picked.toList(),
        constructor: _constructor!,
      );
      setState(() => _race = updated);
      if (mounted && !_race.isReplay) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Team saved. You can change it until the race starts.')));
      }
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_race.canEdit) return _TeamView(race: _race);
    final r = _race;
    final left = r.budget - _cost;
    final missing = 5 - _picked.length;
    final saveHint = !_complete
        ? 'Pick ${[
            if (missing > 0) '$missing more driver${missing == 1 ? '' : 's'}',
            if (_constructor == null) 'a constructor',
          ].join(' and ')}'
        : _overBudget
        ? 'Over budget by ${money(-left)}'
        : null;
    return PageScaffold(
      title: 'Fantasy',
      bottom: Container(
        color: AppColors.background,
        padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.md),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.xs),
                  child: Text(
                    _error!,
                    style: TextStyle(color: AppColors.primaryText, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              if (saveHint != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.xs),
                  child: Text(
                    saveHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ),
              FilledButton(
                onPressed: _busy || saveHint != null ? null : _save,
                child: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(r.isReplay ? 'Save and lock team' : 'Save team'),
              ),
            ],
          ),
        ),
      ),
      children: [
        _RaceHeader(race: r),
        const Gap(Space.md),
        if (r.carried != null) ...[
          _CarriedCard(
            carried: r.carried!,
            changes: _changes!,
            overBy: _overBudget ? -left : null,
            onReset: _isCarried ? null : _useCarried,
          ),
          const Gap(Space.md),
        ],
        BlushCard(
          radius: Radii.large,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${money(_cost)} of ${money(r.budget)}',
                      style: headingFont(color: AppColors.textPrimary, fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    left >= 0 ? '${money(left)} left' : 'Over by ${money(-left)}',
                    style: TextStyle(
                      color: left >= 0 ? AppColors.textSecondary : AppColors.warning,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const Gap(Space.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (_cost / r.budget).clamp(0.0, 1.0),
                  minHeight: 10,
                  backgroundColor: AppColors.surfaceRaised,
                  color: _overBudget ? AppColors.warning : AppColors.primary,
                ),
              ),
              const Gap(Space.sm),
              Text(
                'Drivers ${_picked.length}/5 · Constructor ${_constructor == null ? '0' : '1'}/1 · Predicted $_predicted pts',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const Gap(Space.sm),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: r.suggested == null ? null : _useSuggested,
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: const Text('Suggested team'),
                    ),
                  ),
                  const Gap(Space.sm),
                  TextButton(
                    onPressed: () => setState(() {
                      _picked.clear();
                      _constructor = null;
                    }),
                    style: TextButton.styleFrom(foregroundColor: AppColors.textPrimary),
                    child: const Text('Clear'),
                  ),
                ],
              ),
              if (r.suggested != null)
                Text(
                  'Suggested: ${r.suggested!.drivers.join(', ')} + ${r.suggested!.constructor} · '
                  '${money(r.suggested!.cost)} · ${r.suggested!.predictedPoints} predicted pts',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                ),
            ],
          ),
        ),
        const SectionHeading('Drivers', top: Space.lg),
        Text(
          'In predicted order. Tap to add or remove (5 drivers).',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const Gap(Space.sm),
        BlushCard(
          radius: Radii.large,
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
          child: Column(
            children: [
              for (final d in r.drivers)
                _PickRow(
                  selected: _picked.contains(d.driver),
                  team: d.team,
                  leading: DriverAvatar(
                    code: d.driver,
                    team: d.team,
                    size: 36,
                    highlight: d.driver == AppScope.of(context).favouriteDriver,
                  ),
                  title: d.driverName,
                  subtitle: '${d.team}\n${d.reason}',
                  price: d.price,
                  predicted: d.predictedPoints,
                  onTap: () => _toggle(d.driver),
                ),
            ],
          ),
        ),
        const SectionHeading('Constructor', top: Space.lg),
        BlushCard(
          radius: Radii.large,
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
          child: Column(
            children: [
              for (final c in r.constructors)
                _PickRow(
                  selected: _constructor == c.team,
                  team: c.team,
                  leading: TeamBadge(team: c.team, size: 36),
                  title: c.team,
                  subtitle: 'Drivers: ${c.drivers.join(', ')} · scores both drivers\' points',
                  price: c.price,
                  predicted: c.predictedPoints,
                  onTap: () => setState(() {
                    _constructor = _constructor == c.team ? null : c.team;
                    _error = null;
                  }),
                ),
            ],
          ),
        ),
        const Gap(Space.md),
        const DisclaimerBanner(text: 'Predicted points are estimates from the prediction models, not guarantees.'),
      ],
    );
  }
}

/// Explains the carried-over team: where it comes from, what changed, and what must be fixed before saving.
class _CarriedCard extends StatelessWidget {
  const _CarriedCard({required this.carried, required this.changes, required this.overBy, required this.onReset});
  final CarriedTeam carried;
  final int changes;
  final double? overBy; // $M over the budget
  final VoidCallback? onReset; // null = the carried-over team is still selected

  @override
  Widget build(BuildContext context) => BlushCard(
    radius: Radii.large,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'YOUR TEAM FROM ROUND ${carried.fromRound}',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            if (changes > 0) ...[
              const Gap(Space.sm),
              InfoBadge('$changes CHANGE${changes == 1 ? '' : 'S'}'),
            ],
          ],
        ),
        const Gap(Space.xs),
        Text(
          'Already filled in. Keep it, or change as many picks as you like for free.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        if (carried.notRacing.isNotEmpty) ...[
          const Gap(Space.xs),
          _warning('Not in this race: ${carried.notRacing.join(', ')}. Pick a replacement.'),
        ],
        if (overBy != null) ...[
          const Gap(Space.xs),
          _warning('${money(overBy!)} over budget. Prices change every race, so swap someone to save.'),
        ],
        if (onReset != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onReset,
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const Icon(Icons.undo_rounded, size: 18),
              label: Text('Back to my round ${carried.fromRound} team'),
            ),
          ),
      ],
    ),
  );

  Widget _warning(String text) => Text(
    text,
    style: TextStyle(color: AppColors.warning, fontSize: 12, fontWeight: FontWeight.w600),
  );
}

class _RaceHeader extends StatelessWidget {
  const _RaceHeader({required this.race});
  final FantasyRace race;
  @override
  Widget build(BuildContext context) {
    final r = race;
    final modeText = r.isReplay && (r.team?.locked ?? false)
        ? 'Replay: your team is locked and scored with the real result of this race.'
        : r.isReplay
        ? 'Replay: this race already happened. Save a team as if before the race; the result stays hidden '
              'until you save, and saving locks your team.'
        : r.startTime == null
        ? 'Live race: picks lock when the race starts.'
        : 'Live race: picks lock when the race starts (${localTime(r.startTime!)}).';
    final stageText = r.predictionStage == 'before_qualifying'
        ? 'Predicted before qualifying (qualifying model); places gained are not counted yet.'
        : 'Predicted after qualifying: uses this race\'s qualifying order and grid.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            FlagCircle(countryCode: eventCountry[r.event], size: 36),
            const Gap(Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.event.toUpperCase(), style: Theme.of(context).textTheme.titleLarge!.copyWith(fontSize: 18)),
                  Text('Round ${r.round} · ${r.season}', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
        const Gap(Space.sm),
        DisclaimerBanner(text: modeText),
        const Gap(Space.xs),
        Text(stageText, style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
      ],
    );
  }
}

class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.selected,
    required this.team,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.predicted,
    required this.onTap,
  });
  final bool selected;
  final String team; // team-colour stripe
  final Widget leading;
  final String title;
  final String subtitle;
  final double price;
  final int predicted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: '$title, ${money(price)}, $predicted predicted points${selected ? ', selected' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.card),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.sm),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceRaised : null,
            borderRadius: BorderRadius.circular(Radii.card),
          ),
          child: TeamStripe(
            team: team,
            child: Row(
            children: [
              leading,
              const Gap(Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    Text(subtitle, style: TextStyle(color: AppColors.textSecondary, fontSize: 11, height: 1.3)),
                  ],
                ),
              ),
              const Gap(Space.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    money(price),
                    style: headingFont(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  Text('$predicted pts', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                ],
              ),
              const Gap(Space.sm),
              Icon(
                selected ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                color: selected ? AppColors.textPrimary : AppColors.textSecondary,
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Locked team: the score after the race (or "waiting for the result").
class _TeamView extends StatelessWidget {
  const _TeamView({required this.race});
  final FantasyRace race;

  @override
  Widget build(BuildContext context) {
    final r = race;
    final team = r.team;
    final res = r.result;
    if (team == null) {
      return PageScaffold(
        title: 'Fantasy',
        children: [
          _RaceHeader(race: r),
          const Gap(Space.lg),
          const EmptyView(
            message: 'This race has started and you did not pick a team.',
            icon: Icons.lock_clock_rounded,
          ),
        ],
      );
    }
    final scores = {for (final d in res?.drivers ?? const <DriverScore>[]) d.driver: d};
    final con = r.constructorByName(team.constructor);
    return PageScaffold(
      title: 'Fantasy',
      children: [
        _RaceHeader(race: r),
        const Gap(Space.md),
        BlushCard(
          radius: Radii.large,
          child: res == null
              ? Text(
                  'Your team is locked (predicted ${team.predictedPoints} pts). Points appear after the race result is added.',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR POINTS',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      '${res.totalPoints} pts',
                      style: headingFont(color: AppColors.textPrimary, fontSize: 36, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Drivers ${res.driverPoints} + constructor ${res.constructorPoints} · predicted ${team.predictedPoints}',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                    const Gap(Space.sm),
                    Text(
                      _compare(res.totalPoints, res.suggestedPoints),
                      style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
        ),
        const SectionHeading('Your team', top: Space.lg),
        BlushCard(
          radius: Radii.large,
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
          child: Column(
            children: [
              for (final code in team.drivers)
                _ScoreRow(
                  team: r.driverByCode(code)?.team,
                  leading: DriverAvatar(code: code, team: r.driverByCode(code)?.team, size: 36),
                  title: r.driverByCode(code)?.driverName ?? code,
                  detail: res == null
                      ? 'Predicted ${r.driverByCode(code)?.predictedPoints ?? 0} pts'
                      : _driverDetail(scores[code]),
                  points: scores[code]?.points,
                ),
              _ScoreRow(
                team: team.constructor,
                leading: TeamBadge(team: team.constructor, size: 36),
                title: team.constructor,
                detail: res == null
                    ? 'Constructor · predicted ${con?.predictedPoints ?? 0} pts'
                    : 'Constructor · total of ${con?.drivers.join(' + ') ?? 'both drivers'}',
                points: res?.constructorPoints,
              ),
            ],
          ),
        ),
        if (res?.suggestedTeam != null) ...[
          const SectionHeading('Suggested team'),
          BlushCard(
            radius: Radii.large,
            child: Text(
              '${res!.suggestedTeam!.drivers.join(', ')} + ${res.suggestedTeam!.constructor}\n'
              'Predicted ${res.suggestedTeam!.predictedPoints} pts · real ${res.suggestedPoints} pts',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ],
    );
  }

  static String _compare(int you, int suggested) {
    if (you > suggested) return 'You beat the suggested team by ${you - suggested} pts.';
    if (you == suggested) return 'Same score as the suggested team ($suggested pts).';
    return 'The suggested team scored $suggested pts (${suggested - you} more).';
  }

  static String _driverDetail(DriverScore? s) {
    if (s == null || s.finish == null) return 'Did not start · 0 pts';
    final start = s.grid == null ? '' : (s.grid == 0 ? 'Pit lane → ' : 'P${s.grid} → ');
    final gained = s.placesGained > 0 ? ' + ${s.placesGained} gained' : '';
    return '${start}P${s.finish} · ${s.finishPoints} for the finish$gained';
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({required this.team, required this.leading, required this.title, required this.detail, this.points});
  final String? team; // team-colour stripe
  final Widget leading;
  final String title;
  final String detail;
  final int? points;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.sm, horizontal: Space.xs),
    child: TeamStripe(
      team: team,
      child: Row(
      children: [
        leading,
        const Gap(Space.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700),
              ),
              Text(detail, style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
            ],
          ),
        ),
        if (points != null)
          Text(
            '$points pts',
            style: headingFont(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
          ),
      ],
      ),
    ),
  );
}
