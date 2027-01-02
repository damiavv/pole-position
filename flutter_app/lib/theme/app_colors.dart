// Colour tokens from design/DESIGN.md v2 (section 2.1): "race-weekend broadcast".
// Dark theme (default) and light theme: every token is a getter that returns the colour of the
// current [brightness]. The app changes [brightness] and rebuilds every screen (see main.dart).
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  /// Theme in use; set by the app from the Appearance setting (Profile).
  static Brightness brightness = Brightness.dark;
  static bool get isDark => brightness == Brightness.dark;

  static Color _pick(int dark, int light) => Color(isDark ? dark : light);

  static Color get background => _pick(0xFF121218, 0xFFF4F4F7); // app background (carbon black / light grey)
  static Color get surface => _pick(0xFF1E1E28, 0xFFFFFFFF); // cards, bottom navigation bar
  static Color get surfaceRaised => _pick(0xFF2A2A36, 0xFFE9E9EF); // selected card, bottom sheet, bar track, skeletons
  static Color get primary => _pick(0xFF912046, 0xFF912046); // dark red: bars, borders, selected tab, icons (not text on dark)
  static Color get primaryStrong => _pick(0xFF912046, 0xFF912046); // red fills with white text (white 8.4:1)
  static Color get primaryText => _pick(0xFFD64C7C, 0xFF912046); // red text, links, line charts, favourite star (4.1:1 on dark cards / 7.7:1 or more on light)
  static const onPrimary = Color(0xFFFFFFFF);
  static Color get navIcon => _pick(0xFFEDC5D3, 0xFF912046); // icon of the selected tab
  static Color get navSelected => navIcon.withValues(alpha: isDark ? 0.25 : 0.22); // see-through pill behind it
  static Color get textPrimary => _pick(0xFFF5F5F7, 0xFF15151E);
  static Color get textSecondary => _pick(0xFFA0A0B0, 0xFF575768);
  static Color get divider => _pick(0xFF33333F, 0xFFD9D9E1);
  static Color get success => _pick(0xFF2EC4B6, 0xFF0B7A6F); // correct prediction, places gained
  static Color get warning => _pick(0xFFFFB703, 0xFFA35200); // places lost, outside chance
  static Color get gain => _pick(0xFF3DDC84, 0xFF1A7F37); // green up-arrow for places gained in race results (loss uses primaryText)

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
  /// they stay visible (e.g. Cadillac, AlphaTauri). On the light theme the team colour is used as it is.
  static Color teamOnDark(String? name) {
    final c = team(name);
    if (!isDark || c.computeLuminance() >= 0.06) return c;
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness + 0.32).clamp(0.0, 0.75)).toColor();
  }

  /// White or near-black text, whichever has the higher contrast on [fill] (badges).
  static Color readableOn(Color fill) {
    const dark = Color(0xFF121218);
    final l = fill.computeLuminance();
    return (1.05 / (l + 0.05)) >= ((l + 0.05) / (dark.computeLuminance() + 0.05)) ? onPrimary : dark;
  }

  /// Black or white text, whichever reads better on [background].
  static Color onColor(Color background) =>
      background.computeLuminance() > 0.45 ? Colors.black87 : Colors.white;
}
