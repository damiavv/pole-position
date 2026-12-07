// Spacing and corner radius tokens from design/DESIGN.md (sections 1.4 and 1.5).
import 'package:flutter/material.dart';

class Space {
  Space._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20; // screen side margin
  static const double xxl = 28;
}

class Radii {
  Radii._();
  static const double card = 12; // race cards, chart cards, stat tiles
  static const double large = 20; // accordions, table cards
  static final cardRadius = BorderRadius.circular(card);
  static final largeRadius = BorderRadius.circular(large);
}

/// Vertical gap.
class Gap extends StatelessWidget {
  const Gap(this.size, {super.key});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(height: size, width: size);
}
