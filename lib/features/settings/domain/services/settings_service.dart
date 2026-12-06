import '../models/theme_settings.dart';

abstract interface class SettingsService {
  Future<ThemeSettings> loadThemeSettings();

  Future<void> saveThemeSettings(
    ThemeSettings settings,
  );
}
