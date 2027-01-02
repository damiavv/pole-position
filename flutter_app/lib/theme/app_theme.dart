// ThemeData built from design/DESIGN.md v2 (sections 2 and 3).
// "Race-weekend broadcast" theme, dark (default) or light (AppColors.brightness): carbon-black or light-grey
// background, dark or white cards, dark red,
// Barlow Condensed for headings and numbers, Inter for body text.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Heading / number font (condensed, like timing graphics).
TextStyle headingFont({double? fontSize, FontWeight fontWeight = FontWeight.w700, Color? color, double? letterSpacing}) =>
    GoogleFonts.barlowCondensed(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

/// Tabular figures, so numbers in columns line up.
const tabular = [FontFeature.tabularFigures()];

ThemeData buildAppTheme() {
  final base = ThemeData(useMaterial3: true, brightness: AppColors.brightness);
  final text = GoogleFonts.interTextTheme(base.textTheme).apply(
    bodyColor: AppColors.textPrimary,
    displayColor: AppColors.textPrimary,
  );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: (AppColors.isDark ? ColorScheme.dark : ColorScheme.light)(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.primaryText,
      onSecondary: AppColors.background,
      surface: AppColors.background,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surfaceRaised,
      outline: AppColors.divider,
      error: AppColors.warning,
    ),
    textTheme: text.copyWith(
      // Screen title
      headlineMedium: headingFont(fontSize: 30, color: AppColors.textPrimary, letterSpacing: 0.5),
      // Section heading
      titleLarge: headingFont(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.textPrimary, letterSpacing: 0.5),
      // Card title
      titleMedium: headingFont(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textPrimary, letterSpacing: 0.4),
      titleSmall: headingFont(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary, letterSpacing: 0.4),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 15, color: AppColors.textPrimary),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 14, color: AppColors.textPrimary),
      bodySmall: text.bodySmall?.copyWith(fontSize: 12, color: AppColors.textSecondary),
      labelLarge: text.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
      labelSmall: text.labelSmall?.copyWith(fontSize: 12, color: AppColors.textSecondary),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: DividerThemeData(color: AppColors.divider, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: AppColors.textPrimary),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      height: 72,
      // Dark theme: solid pill with a white icon, because the dark red icon would be hard to see.
      indicatorColor: AppColors.isDark ? AppColors.primary : AppColors.primary.withValues(alpha: 0.22),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          size: 26,
          color: !s.contains(WidgetState.selected)
              ? AppColors.textSecondary
              : (AppColors.isDark ? AppColors.onPrimary : AppColors.primaryText))),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => GoogleFonts.inter(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? AppColors.textPrimary : AppColors.textSecondary)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.surfaceRaised : AppColors.surface),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.textPrimary : AppColors.textSecondary),
        textStyle: WidgetStatePropertyAll(GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        side: const WidgetStatePropertyAll(BorderSide.none),
        minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryStrong,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: AppColors.surfaceRaised,
        disabledForegroundColor: AppColors.textSecondary,
        textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700),
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        side: BorderSide(color: AppColors.divider, width: 1.5),
        textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryText,
        textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        minimumSize: const Size(48, 48),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.primary,
      inactiveTrackColor: AppColors.surfaceRaised,
      thumbColor: AppColors.primary,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.surfaceRaised,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: GoogleFonts.inter(color: AppColors.textSecondary),
      prefixIconColor: AppColors.textSecondary,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: AppColors.primary),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surfaceRaised,
      contentTextStyle: GoogleFonts.inter(color: AppColors.textPrimary),
      behavior: SnackBarBehavior.floating,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.surfaceRaised,
      showDragHandle: true,
      dragHandleColor: AppColors.textSecondary,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surfaceRaised,
      titleTextStyle: headingFont(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      contentTextStyle: GoogleFonts.inter(fontSize: 14, color: AppColors.textPrimary),
    ),
    popupMenuTheme: PopupMenuThemeData(color: AppColors.surfaceRaised),
    tabBarTheme: TabBarThemeData(
      indicatorColor: AppColors.primary,
      labelColor: AppColors.textPrimary,
      unselectedLabelColor: AppColors.textSecondary,
      labelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700),
      unselectedLabelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
      dividerColor: AppColors.divider,
    ),
  );
}
