import '../../../../core/storage/storage_keys.dart';
import '../../../../core/storage/storage_service.dart';

import '../domain/models/theme_settings.dart';
import '../domain/services/settings_service.dart';

class LocalSettingsService implements SettingsService {
  final StorageService _storage;

  LocalSettingsService(this._storage);

  @override
  Future<ThemeSettings> loadThemeSettings() async {
    final savedMode = await _storage.getString(
      StorageKeys.themeMode,
    );

    final savedColor = await _storage.getInt(
      StorageKeys.accentColor,
    );

    final mode = AppThemeMode.values.firstWhere(
      (value) => value.name == savedMode,
      orElse: () => AppThemeMode.system,
    );

    return ThemeSettings(
      mode: mode,
      accentColorValue: savedColor ?? 0xFF20A6A6,
    );
  }

  @override
  Future<void> saveThemeSettings(
    ThemeSettings settings,
  ) async {
    await _storage.setString(
      StorageKeys.themeMode,
      settings.mode.name,
    );

    await _storage.setInt(
      StorageKeys.accentColor,
      settings.accentColorValue,
    );
  }
}
