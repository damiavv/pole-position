// Colour tokens from design/DESIGN.md v2 (section 2.1): "race-weekend broadcast", dark theme.
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const background = Color(0xFF121218); // app background (carbon black)
  static const surface = Color(0xFF1E1E28); // cards, bottom navigation bar
  static const surfaceRaised = Color(0xFF2A2A36); // selected card, bottom sheet, bar track, skeletons
  static const primary = Color(0xFFE63946); // racing red: bars, selected tab, icons (not small text)
  static const primaryStrong = Color(0xFFDC3341); // red fills with white text (white 4.6:1)
  static const primaryText = Color(0xFFFF5A66); // red text on dark (4.7:1 or more)
  static const onPrimary = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFFF5F5F7);
  static const textSecondary = Color(0xFFA0A0B0);
  static const divider = Color(0xFF33333F);
  static const success = Color(0xFF2EC4B6); // correct prediction, places gained
  static const warning = Color(0xFFFFB703); // places lost, outside chance
  static const gain = Color(0xFF3DDC84); // green up-arrow for places gained in race results (loss uses primaryText)

  /// Team colours (dataset team names; DESIGN.md 2.1).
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

  /// Team colour for avatars (text on it is picked with [onColor]).
  static Color team(String? name) => teams[name] ?? textSecondary;

  /// Team colour for lines and stripes on dark cards: very dark colours are lightened so
  /// they stay visible (e.g. Cadillac, AlphaTauri).
  static Color teamOnDark(String? name) {
    final c = team(name);
    if (c.computeLuminance() >= 0.06) return c;
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness + 0.32).clamp(0.0, 0.75)).toColor();
  }

  /// Black or white text, whichever reads better on [background].
  static Color onColor(Color background) =>
      background.computeLuminance() > 0.45 ? Colors.black87 : Colors.white;
}
