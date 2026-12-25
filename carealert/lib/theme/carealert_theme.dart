import 'package:flutter/material.dart';

/// Clinical colours used by the redesigned CareAlert screens.
class CareAlertColors {
  static const teal = Color(0xFF0E6B67);
  static const tealDark = Color(0xFF0A4F4C);
  static const offWhite = Color(0xFFF6F3EE);
  static const card = Color(0xFFFFFCF8);
  static const ink = Color(0xFF1C2B2A);
  static const muted = Color(0xFF5C6B69);
  static const emergency = Color(0xFFE05A4F);
  static const due = Color(0xFFC9841A);
  static const stable = Color(0xFF2E7D6F);
}

class CareAlertTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: CareAlertColors.teal,
      brightness: Brightness.light,
      primary: CareAlertColors.teal,
      surface: CareAlertColors.offWhite,
      error: CareAlertColors.emergency,
    );
    return _base(scheme, CareAlertColors.offWhite, CareAlertColors.card);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: CareAlertColors.teal,
      brightness: Brightness.dark,
      primary: const Color(0xFF7DCDC8),
      error: const Color(0xFFFF8A80),
    );
    return _base(scheme, const Color(0xFF10201F), const Color(0xFF1A2C2B));
  }

  static ThemeData _base(ColorScheme scheme, Color scaffold, Color card) {
    final radius = BorderRadius.circular(16);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Nunito',
      scaffoldBackgroundColor: scaffold,
      cardTheme: CardThemeData(
        color: card,
        elevation: 1.5,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: radius),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: card,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'Nunito',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
