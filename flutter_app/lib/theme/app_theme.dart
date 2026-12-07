// ThemeData built from design/DESIGN.md (section 3.3).
// The app has a dark maroon background with light pink cards, so the
// ColorScheme is set by hand instead of using Material's default schemes.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

ThemeData buildAppTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.dark);
  final text = GoogleFonts.poppinsTextTheme(base.textTheme);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.maroon,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.coral,
      onPrimary: AppColors.maroon,
      secondary: AppColors.blush,
      onSecondary: AppColors.maroon,
      surface: AppColors.maroon,
      onSurface: AppColors.blush,
      surfaceContainer: AppColors.blush,
      error: AppColors.headerRed,
    ),
    textTheme: text.copyWith(
      // Page title (uppercase, wide letter spacing)
      headlineMedium: text.headlineMedium?.copyWith(
          fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: 4, color: AppColors.blush),
      // Section heading on maroon
      titleLarge: text.titleLarge?.copyWith(
          fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 3, color: AppColors.white),
      // Accordion / card title on pink
      titleMedium: text.titleMedium?.copyWith(
          fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: AppColors.maroon),
      // Card title (smaller)
      titleSmall: text.titleSmall?.copyWith(
          fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.3, color: AppColors.maroon),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 15, color: AppColors.white),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 14, color: AppColors.white),
      bodySmall: text.bodySmall?.copyWith(fontSize: 12, color: AppColors.mutedOnCard),
      labelLarge: text.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
      labelSmall: text.labelSmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w300),
    ),
    cardTheme: CardThemeData(
      color: AppColors.blush,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.divider, thickness: 1, space: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.maroonDeep,
      height: 72,
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          size: 28, color: s.contains(WidgetState.selected) ? AppColors.coral : AppColors.pink)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected) ? AppColors.coral : AppColors.pink)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.blushSelected : AppColors.blush),
        foregroundColor: const WidgetStatePropertyAll(AppColors.maroon),
        textStyle: WidgetStatePropertyAll(GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600)),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        side: const WidgetStatePropertyAll(BorderSide.none),
        visualDensity: VisualDensity.compact,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.coral,
        foregroundColor: AppColors.maroon,
        textStyle: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.maroon,
        textStyle: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.coral,
      inactiveTrackColor: AppColors.blushSelected,
      thumbColor: AppColors.coral,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.coral),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.blush,
      hintStyle: GoogleFonts.poppins(color: AppColors.mutedOnCard),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.blush,
      contentTextStyle: GoogleFonts.poppins(color: AppColors.maroon),
    ),
  );
}
