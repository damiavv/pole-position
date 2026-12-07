// Chart card and chart wrappers built on fl_chart.
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// chartSurface card with a title, subtitle, chart and optional legend.
class StatChartCard extends StatelessWidget {
  const StatChartCard({super.key, required this.title, this.subtitle, required this.child, this.legend, this.height = 200});
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? legend;
  final double height;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.lg, Space.md),
        decoration: BoxDecoration(color: AppColors.chartSurface, borderRadius: Radii.cardRadius),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title.toUpperCase(), style: Theme.of(context).textTheme.titleSmall),
          if (subtitle != null) Text(subtitle!, style: const TextStyle(color: AppColors.mutedOnCard, fontSize: 12)),
          const Gap(Space.md),
          SizedBox(height: height, child: child),
          if (legend != null) ...[const Gap(Space.sm), legend!],
        ]),
      );
}

class ChartSeries {
  const ChartSeries({required this.label, required this.color, required this.spots, this.dashed = false});
  final String label;
  final Color color;
  final List<FlSpot> spots; // use FlSpot.nullSpot for gaps
  final bool dashed;
}

/// Colour + label legend (lines are also solid/dashed, so colour is not the only cue).
class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key, required this.items});
  final List<(String, Color, bool)> items; // (label, colour, dashed)
  @override
  Widget build(BuildContext context) => Wrap(
        spacing: Space.lg,
        runSpacing: Space.xs,
        children: [
          for (final (label, color, dashed) in items)
            Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 22,
                height: 10,
                child: CustomPaint(painter: _LegendLine(color, dashed)),
              ),
              const Gap(Space.xs),
              Text(label, style: const TextStyle(color: AppColors.maroon, fontSize: 12, fontWeight: FontWeight.w600)),
            ]),
        ],
      );
}

class _LegendLine extends CustomPainter {
  _LegendLine(this.color, this.dashed);
  final Color color;
  final bool dashed;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    } else {
      for (double x = 0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset((x + 4).clamp(0, size.width), y), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LegendLine old) => old.color != color || old.dashed != dashed;
}

/// The axis maximum is labelled by fl_chart even when it is not on the
/// interval (e.g. "21" right above "20"); hide it so labels don't overlap.
bool _offInterval(double v, TitleMeta meta) =>
    v == meta.max && v != meta.min && (v / meta.appliedInterval - (v / meta.appliedInterval).round()).abs() > 1e-6;

const _axisStyle = TextStyle(color: AppColors.mutedOnCard, fontSize: 10, fontWeight: FontWeight.w500);

/// Line chart with x = round. If [reversed], y is a position and P1 is at the top.
class SeriesLineChart extends StatelessWidget {
  const SeriesLineChart({
    super.key,
    required this.series,
    this.reversed = false,
    this.minY,
    this.maxY,
    this.xLabel,
    this.valueLabel,
    this.xLabelEvery = 4,
  });
  final List<ChartSeries> series;
  final bool reversed;
  final double? minY;
  final double? maxY;
  final String Function(int x)? xLabel; // tooltip title, e.g. event name
  final String Function(double y)? valueLabel; // tooltip value
  final int xLabelEvery;

  @override
  Widget build(BuildContext context) {
    double flip(double y) => reversed ? -y : y;
    final allX = [for (final s in series) for (final p in s.spots) if (p != FlSpot.nullSpot) p.x];
    if (allX.isEmpty) {
      return const Center(child: Text('No data', style: TextStyle(color: AppColors.mutedOnCard)));
    }
    final minX = allX.reduce((a, b) => a < b ? a : b);
    final maxX = allX.reduce((a, b) => a > b ? a : b);

    final bars = [
      for (final s in series)
        LineChartBarData(
          spots: [for (final p in s.spots) p == FlSpot.nullSpot ? p : FlSpot(p.x, flip(p.y))],
          color: s.color,
          barWidth: 2.5,
          isCurved: false,
          dashArray: s.dashed ? [6, 4] : null,
          dotData: FlDotData(
            show: true,
            getDotPainter: (_, _, _, _) => FlDotCirclePainter(radius: 2.5, color: s.color, strokeWidth: 0),
          ),
        ),
    ];

    return LineChart(
      LineChartData(
        minX: minX,
        maxX: maxX,
        minY: reversed ? (maxY == null ? null : -maxY!) : minY,
        maxY: reversed ? (minY == null ? null : -minY!) : maxY,
        lineBarsData: bars,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.divider, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              interval: reversed ? 5 : null,
              getTitlesWidget: (v, meta) {
                if (!reversed && _offInterval(v, meta)) return const SizedBox.shrink();
                final real = flip(v);
                final text = reversed ? 'P${real.round()}' : meta.formattedValue;
                return SideTitleWidget(meta: meta, child: Text(text, style: _axisStyle));
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (v, meta) {
                final r = v.round();
                if (v != r || (r != minX && r % xLabelEvery != 0)) return const SizedBox.shrink();
                return SideTitleWidget(meta: meta, child: Text('R$r', style: _axisStyle));
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.maroon,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (touched) => [
              for (final t in touched)
                LineTooltipItem(
                  '${t == touched.first ? '${xLabel?.call(t.x.round()) ?? 'Round ${t.x.round()}'}\n' : ''}'
                  '${series[t.barIndex].label}: ${valueLabel?.call(flip(t.y)) ?? (reversed ? 'P${flip(t.y).round()}' : flip(t.y).toStringAsFixed(0))}',
                  TextStyle(color: series.length > 1 ? AppColors.blush : AppColors.white, fontSize: 11, fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Grouped bar chart, one group per label (e.g. per season).
class GroupedBarChart extends StatelessWidget {
  const GroupedBarChart({super.key, required this.labels, required this.series});
  final List<String> labels;
  final List<(String, Color, List<double>)> series; // (name, colour, one value per label)

  @override
  Widget build(BuildContext context) {
    final maxV = [for (final s in series) ...s.$3].fold<double>(0, (a, b) => a > b ? a : b);
    return BarChart(
      BarChartData(
        maxY: maxV < 4 ? 4 : (maxV * 1.15).ceilToDouble(),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.divider, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        barGroups: [
          for (var i = 0; i < labels.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 3,
              barRods: [
                for (final s in series)
                  BarChartRodData(
                    toY: s.$3[i],
                    color: s.$2,
                    width: series.length > 2 ? 7 : 12,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                  ),
              ],
            ),
        ],
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (v, meta) => _offInterval(v, meta)
                  ? const SizedBox.shrink()
                  : SideTitleWidget(meta: meta, child: Text(meta.formattedValue, style: _axisStyle)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (v, meta) =>
                  SideTitleWidget(meta: meta, child: Text(labels[v.toInt()], style: _axisStyle)),
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.maroon,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItem: (group, _, rod, rodIndex) => BarTooltipItem(
              '${labels[group.x]} · ${series[rodIndex].$1}: ${rod.toY.toStringAsFixed(0)}',
              const TextStyle(color: AppColors.white, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
