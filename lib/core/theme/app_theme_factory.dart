import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppThemeFactory {
  static ThemeData createLight(int accentColorValue) {
    return _create(
      accentColorValue,
      Brightness.light,
    );
  }

  static ThemeData createDark(int accentColorValue) {
    return _create(
      accentColorValue,
      Brightness.dark,
    );
  }

  static ThemeData _create(
    int accentColorValue,
    Brightness brightness,
  ) {
    final accentColor = Color(accentColorValue);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: accentColor,
      brightness: brightness,
    );

    final isDark = brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark
            ? AppColors.darkBackground
            : AppColors.lightBackground,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: isDark
            ? AppColors.darkSurface
            : AppColors.lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
      ),
    );
  }
}
