enum AppThemeMode {
  system,
  light,
  dark,
}

class ThemeSettings {
  final AppThemeMode mode;
  final int accentColorValue;

  const ThemeSettings({
    this.mode = AppThemeMode.system,
    this.accentColorValue = 0xFF20A6A6,
  });

  ThemeSettings copyWith({
    AppThemeMode? mode,
    int? accentColorValue,
  }) {
    return ThemeSettings(
      mode: mode ?? this.mode,
      accentColorValue:
          accentColorValue ?? this.accentColorValue,
    );
  }
}
