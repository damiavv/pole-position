// Colour tokens from design/DESIGN.md (section 1.2).
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const maroon = Color(0xFF552828); // app background; text on pink cards
  static const maroonDeep = Color(0xFF451F1F); // bottom navigation bar
  static const blush = Color(0xFFFFD4D4); // cards, accordions, page titles
  static const blushSelected = Color(0xFFD5B8B8); // selected segment, pressed card
  static const pink = Color(0xFFFFBDBD); // "POSITION" in logo, inactive nav icons
  static const coral = Color(0xFFFF6262); // accent
  static const logoRed = Color(0xFFFF0000); // "POLE" in logo only
  static const headerRed = Color(0xFFC8102E); // table column headers (bold, large only)
  static const white = Color(0xFFFFFFFF); // section headings on maroon
  static const mutedOnCard = Color(0xFF6B5050); // secondary text on pink cards
  static const divider = Color(0xFFE5BFBF);
  static const selectedBorder = Color(0xFFB09494);
  static const chartSurface = Color(0xFFFFF0F0);
  static const chartLine = Color(0xFFE12B91);
  static const chartBar = Color(0xFF552828);

  /// Team colours for charts and avatars (dataset team names; DESIGN.md 1.2).
  static const teams = <String, Color>{
    'Red Bull Racing': Color(0xFF3671C6),
    'Ferrari': Color(0xFFE8002D),
    'Mercedes': Color(0xFF00A19C),
    'McLaren': Color(0xFFFF8000),
    'Aston Martin': Color(0xFF229971),
    'Alpine': Color(0xFF0093CC),
    'Williams': Color(0xFF1868DB),
    'Haas F1 Team': Color(0xFF7D8285),
    'AlphaTauri': Color(0xFF2B4562),
    'RB': Color(0xFF6692FF),
    'Racing Bulls': Color(0xFF6692FF),
    'Alfa Romeo Racing': Color(0xFFB12039),
    'Alfa Romeo': Color(0xFFB12039),
    'Kick Sauber': Color(0xFF01A10E),
    // New teams in 2026 (approximate colours)
    'Audi': Color(0xFF9B1B30),
    'Cadillac F1 Team': Color(0xFF3C3C3C),
  };

  static Color team(String? name) => teams[name] ?? mutedOnCard;

  /// Black or white text, whichever reads better on [background].
  static Color onColor(Color background) =>
      background.computeLuminance() > 0.45 ? Colors.black87 : Colors.white;
}
