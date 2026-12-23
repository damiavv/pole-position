// Spacing and corner radius tokens from design/DESIGN.md v2 (section 2.3).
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
  static const double card = 16; // cards, chart cards, stat tiles
  static const double large = 16; // large cards (same radius in v2)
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
