// Shared building blocks used on every screen (design/DESIGN.md v2, section 6).
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'broadcast.dart';

/// "POLE" in red + "POSITION" in white, with a small red bar (timing-graphic style).
class PoleLogo extends StatelessWidget {
  const PoleLogo({super.key, this.size = 30});
  final double size;
  @override
  Widget build(BuildContext context) {
    final style = headingFont(fontSize: size, letterSpacing: 1.5);
    return Semantics(
      label: 'Pole Position',
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 6,
          height: size * 0.9,
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2)),
        ),
        const Gap(Space.sm),
        // Shrinks instead of overflowing on narrow screens or with large text.
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(TextSpan(children: [
              TextSpan(text: 'POLE', style: style.copyWith(color: AppColors.primaryText)),
              TextSpan(text: 'POSITION', style: style.copyWith(color: AppColors.textPrimary)),
            ])),
          ),
        ),
      ]),
    );
  }
}

/// Uppercase page title; shrinks for long titles. Optional widget on the right.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.headlineMedium!;
    final style = text.length > 20 ? base.copyWith(fontSize: 25) : base;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text.toUpperCase(), style: style, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ),
        if (trailing != null) ...[const Gap(Space.sm), trailing!],
      ],
    );
  }
}

/// Uppercase section heading (e.g. RACE, QUICK ACCESS).
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {super.key, this.trailing, this.top = Space.xxl});
  final String text;
  final Widget? trailing;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top, bottom: Space.md),
        child: Row(children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(text.toUpperCase(), style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
          ?trailing,
        ]),
      );
}

/// Season chip with a dropdown menu.
class SeasonPill extends StatelessWidget {
  const SeasonPill({super.key, required this.value, required this.seasons, required this.onChanged});
  final int? value;
  final List<int> seasons;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: 'Choose season',
      initialValue: value,
      onSelected: onChanged,
      color: AppColors.surfaceRaised,
      itemBuilder: (_) => [
        for (final s in seasons.reversed)
          PopupMenuItem(
            value: s,
            child: Text('$s', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.only(left: 14, right: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('${value ?? '–'}',
              style: headingFont(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 18)),
          Icon(Icons.arrow_drop_down_rounded, color: AppColors.textSecondary),
        ]),
      ),
    );
  }
}

/// Plain dark card with padding (the name is kept from v1; it is the v2 `surface` card).
class BlushCard extends StatelessWidget {
  const BlushCard({super.key, required this.child, this.padding = const EdgeInsets.all(Space.lg), this.radius = Radii.card, this.onTap, this.color});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? color; // default: surface
  @override
  Widget build(BuildContext context) => Material(
        color: color ?? AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

/// Card title (uppercase) with an optional link on the right.
class CardHeader extends StatelessWidget {
  const CardHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(title.toUpperCase(), style: Theme.of(context).textTheme.titleSmall)),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 36)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(action!),
              const Icon(Icons.chevron_right_rounded, size: 18),
            ]),
          ),
      ]);
}

/// "Predictions are estimates ..." banner shown on prediction screens.
class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({super.key, this.text = 'Predictions are estimates based on 2021–2025 results, not guarantees.'});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
        decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: Radii.cardRadius),
        child: Row(children: [
          Icon(Icons.info_outline_rounded, color: AppColors.textPrimary, size: 18),
          const Gap(Space.sm),
          Expanded(
            child: Text(text, style: TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w500)),
          ),
        ]),
      );
}

/// Pill segmented control (Winner / Podium, Drivers / Teams, ...).
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({super.key, required this.value, required this.options, required this.onChanged});
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(Space.xs),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
        child: SizedBox(
          width: double.infinity,
          child: SegmentedButton<T>(
            showSelectedIcon: false,
            segments: [
              for (final e in options.entries) ButtonSegment(value: e.key, label: Text(e.value)),
            ],
            selected: {value},
            onSelectionChanged: (s) => onChanged(s.first),
          ),
        ),
      );
}

/// Small card: big number + label, with an optional "?" for the term.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.width = 100, this.help});
  final String label;
  final String value;
  final double width;
  final String? help; // glossary term for the "?"
  @override
  Widget build(BuildContext context) => Container(
        width: width,
        padding: EdgeInsets.fromLTRB(Space.md, Space.md, help == null ? Space.md : 0, Space.md),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: Radii.cardRadius),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value,
              style: headingFont(color: AppColors.textPrimary, fontSize: 32, fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          // Same height with or without the "?" (48 dp touch target is 28 dp tall here), so tiles line up.
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 28),
            child: Row(children: [
            Expanded(
              child: Text(label.toUpperCase(),
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.3),
                  maxLines: 2),
            ),
            if (help != null) SizedBox(height: 28, child: HelpIcon(help!, size: 16)),
          ]),
          ),
        ]),
      );
}

/// Stat labels that get a "?" (glossary term for each label).
const _helpTerms = <String, String>{
  'Points': 'Points',
  'Podiums': 'Podium',
  'Avg finish': 'Average finish',
  'Avg grid': 'Grid',
  'Poles': 'Pole position',
};

/// Wrap of stat tiles that fills the available width.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.items, this.columns = 3});
  final List<(String, String)> items; // (label, value)
  final int columns;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final w = (c.maxWidth - Space.sm * (columns - 1)) / columns;
        return Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [for (final (l, v) in items) StatTile(label: l, value: v, width: w, help: _helpTerms[l])],
        );
      });
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.cards = 3});
  final int cards;
  // Skeleton cards (grey shapes) instead of a spinner (DESIGN.md v2, section 8).
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: Column(children: [
          for (var i = 0; i < cards; i++)
            Container(
              height: i == 0 ? 132 : 72,
              margin: const EdgeInsets.only(bottom: Space.md),
              padding: const EdgeInsets.all(Space.lg),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: Radii.cardRadius),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _bone(width: i == 0 ? 160 : 120, height: 14),
                const Gap(Space.sm),
                _bone(width: double.infinity, height: 10),
                if (i == 0) ...[
                  const Gap(Space.sm),
                  _bone(width: double.infinity, height: 10),
                  const Gap(Space.sm),
                  _bone(width: 200, height: 10),
                ],
              ]),
            ),
        ]),
      );

  static Widget _bone({required double width, required double height}) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(height)),
      );
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => BlushCard(
        child: Column(children: [
          Icon(Icons.cloud_off_rounded, color: AppColors.textPrimary, size: 36),
          const Gap(Space.sm),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textPrimary)),
          if (onRetry != null) ...[
            const Gap(Space.md),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ]),
      );
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.message, this.icon = Icons.inbox_rounded});
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => BlushCard(
        child: Column(children: [
          Icon(icon, color: AppColors.textSecondary, size: 36),
          const Gap(Space.sm),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
        ]),
      );
}

/// Loads data with [load] and shows loading / error (with retry) / data.
/// Reloads when any value in [keys] changes.
class FutureView<T> extends StatefulWidget {
  const FutureView({super.key, required this.load, required this.builder, this.keys = const [], this.wrapState});
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final List<Object?> keys;
  /// Wraps the loading and error views (e.g. in a PageScaffold for full pages).
  final Widget Function(Widget child)? wrapState;
  @override
  State<FutureView<T>> createState() => _FutureViewState<T>();
}

class _FutureViewState<T> extends State<FutureView<T>> {
  late Future<T> _future = widget.load();

  int? _version;

  /// Loads again when the app found new race data (AppState.refresh).
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final v = context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier?.dataVersion;
    if (_version != null && v != _version) _future = widget.load();
    _version = v;
  }

  @override
  void didUpdateWidget(covariant FutureView<T> old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.keys, widget.keys)) _future = widget.load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: _future,
        builder: (context, snap) {
          final wrap = widget.wrapState ?? (Widget w) => w;
          if (snap.connectionState != ConnectionState.done) return wrap(const LoadingView());
          if (snap.hasError) {
            return wrap(ErrorView(
              message: '${snap.error}',
              onRetry: () => setState(() => _future = widget.load()),
            ));
          }
          return widget.builder(context, snap.data as T);
        },
      );
}

/// Standard page: back button (when the page was pushed), title, scrolling body.
class PageScaffold extends StatelessWidget {
  const PageScaffold({super.key, required this.title, this.trailing, required this.children, this.bottom});
  final String title;
  final Widget? trailing;
  final List<Widget> children;
  final Widget? bottom;
  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          // The back button stays visible while the page scrolls.
          if (canPop)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.sm, Space.xs, Space.xl, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
                ),
              ),
            ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(Space.xl, canPop ? 0 : Space.md, Space.xl, Space.xxl),
              children: [
                ScreenTitle(title, trailing: trailing),
                const Gap(Space.lg),
                ...children,
              ],
            ),
          ),
        ]),
      ),
      bottomNavigationBar: bottom,
    );
  }
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// Local date and time, e.g. "6 Dec 2026, 17:00".
String localTime(DateTime t) {
  final l = t.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${l.day} ${_months[l.month - 1]} ${l.year}, ${two(l.hour)}:${two(l.minute)}';
}

String pct(double v) {
  final p = v * 100;
  if (p > 0 && p < 0.1) return '<0.1%';
  return '${p.toStringAsFixed(1)}%';
}

String pts(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

String num1(double? v) => v == null ? '–' : v.toStringAsFixed(1);
