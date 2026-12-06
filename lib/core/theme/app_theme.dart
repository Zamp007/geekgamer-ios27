import 'package:flutter/material.dart';

class AppTheme {
  static const Color bgDark = Color(0xFF0B0F17);
  static const Color surfaceDark = Color(0xFF131A26);
  static const Color cardDark = Color(0xFF1A2333);
  static const Color borderSubtle = Color(0xFF28354D);
  static const Color accentCyan = Color(0xFF00E5FF);
  static const Color accentBlue = Color(0xFF2979FF);
  static const Color accentGreen = Color(0xFF22C55E);
  static const Color accentAmber = Color(0xFFF59E0B);
  static const Color accentRed = Color(0xFFEF4444);

  static ThemeData buildDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'OPPOSans',
      scaffoldBackgroundColor: bgDark,
      colorScheme: const ColorScheme.dark(
        primary: accentCyan,
        secondary: accentBlue,
        surface: surfaceDark,
        error: accentRed,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: borderSubtle, width: 1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceDark,
        selectedColor: accentBlue.withValues(alpha: 0.35),
        side: const BorderSide(color: borderSubtle),
        labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: accentCyan,
        thumbColor: accentCyan,
        inactiveTrackColor: borderSubtle,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accentCyan
              : Colors.grey.shade400,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accentBlue.withValues(alpha: 0.5)
              : borderSubtle,
        ),
      ),
    );
  }
}
