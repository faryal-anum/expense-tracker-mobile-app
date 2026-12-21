import 'package:flutter/material.dart';

/// Central design system for Expense Tracker.
///
/// One palette, one type scale, one spacing rhythm. Screens never hard
/// code colours; they read from [AppColors] and the active [ThemeData],
/// so light and dark themes stay coherent everywhere.
abstract final class AppColors {
  static const ink = Color(0xFF0E1A17);
  static const inkSoft = Color(0xFF18302A);
  static const paper = Color(0xFFFAF7F2);
  static const gold = Color(0xFFD9A441);
  static const violet = Color(0xFF2FBF8F);
  static const emerald = Color(0xFF2FBF8F);
  static const mint = Color(0xFF5FD3B3);
  static const coral = Color(0xFFFF7A7A);
  static const sky = Color(0xFF6EC3F4);

  static const subjectPalette = <Color>[
    gold,
    violet,
    mint,
    sky,
    coral,
    Color(0xFFF2B8C6),
  ];

  static const heroGradient = LinearGradient(
    colors: [Color(0xFF0B2E25), Color(0xFF14532D), Color(0xFF8A5A2B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

abstract final class AppSpacing {
  static const page = 20.0;
  static const cardRadius = 20.0;
  static const gap = 14.0;
  static const sectionGap = 26.0;
}

abstract final class AppTheme {
  static ThemeData dark() => _base(Brightness.dark);
  static ThemeData light() => _base(Brightness.light);

  static ThemeData _base(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.emerald,
      brightness: brightness,
      primary: AppColors.gold,
      secondary: AppColors.violet,
      surface: isDark ? AppColors.inkSoft : Colors.white,
    );
    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? AppColors.ink : AppColors.paper,
      useMaterial3: true,
      textTheme: const TextTheme(
        headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.4),
        titleLarge: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.2),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        bodyMedium: TextStyle(fontSize: 14.5, height: 1.45),
        bodySmall: TextStyle(fontSize: 12.5, height: 1.4),
        labelLarge: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.2),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: BorderSide(
            color: isDark ? Colors.white10 : const Color(0xFFE7DDCF),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
        side: BorderSide.none,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        indicatorColor: AppColors.gold.withValues(alpha: 0.22),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
