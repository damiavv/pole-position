// Race track outlines: TrackShape draws one circuit, RaceHeader is the card with the flag,
// race name and track used on the race page and the prediction pages.
import 'package:flutter/material.dart';

import '../models/circuits.dart';
import '../models/race.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'avatars.dart';
import 'common.dart';

/// Outline of a circuit, scaled to fit [width] x [height] without distortion.
class TrackShape extends StatelessWidget {
  const TrackShape({super.key, required this.circuit, required this.width, required this.height, this.strokeWidth = 2});
  final Circuit circuit;
  final double width, height, strokeWidth;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: 'Track shape: ${circuit.name}',
        child: CustomPaint(
          size: Size(width, height),
          painter: _TrackPainter(circuit, AppColors.textPrimary, strokeWidth),
        ),
      );
}

class _TrackPainter extends CustomPainter {
  const _TrackPainter(this.circuit, this.color, this.strokeWidth);
  final Circuit circuit;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final p = circuit.points;
    final outline = Path()
      ..addPolygon([for (var i = 0; i < p.length; i += 2) Offset(p[i].toDouble(), p[i + 1].toDouble())], true);
    final b = outline.getBounds();
    final sx = (size.width - strokeWidth) / b.width;
    final sy = (size.height - strokeWidth) / b.height;
    final scale = sx < sy ? sx : sy;
    final matrix = Matrix4.identity()
      ..translateByDouble(size.width / 2 - b.center.dx * scale, size.height / 2 - b.center.dy * scale, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    canvas.drawPath(
      outline.transform(matrix.storage),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.circuit != circuit || old.color != color || old.strokeWidth != strokeWidth;
}

/// Card with the race on the left (flag, name, season and round, circuit) and its track on the right.
class RaceHeader extends StatelessWidget {
  const RaceHeader({super.key, required this.race, this.badge});
  final Race race;
  final Widget? badge; // e.g. "FINISHED"

  @override
  Widget build(BuildContext context) {
    final circuit = race.circuit;
    final small = TextStyle(color: AppColors.textSecondary, fontSize: 12);
    return BlushCard(
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              FlagCircle(countryCode: race.countryCode, size: 34),
              const Gap(Space.md),
              Expanded(
                child: Text(race.event.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: headingFont(fontSize: 21, color: AppColors.textPrimary).copyWith(height: 1.05)),
              ),
            ]),
            const Gap(Space.sm),
            Text('${race.season} season · Round ${race.round}', maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
            if (circuit != null) ...[
              const Gap(2),
              Text(circuit.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: small),
            ],
            if (badge != null) ...[const Gap(Space.sm), badge!],
          ]),
        ),
        if (circuit != null) ...[
          const Gap(Space.md),
          TrackShape(circuit: circuit, width: 120, height: 96, strokeWidth: 3),
        ],
      ]),
    );
  }
}
