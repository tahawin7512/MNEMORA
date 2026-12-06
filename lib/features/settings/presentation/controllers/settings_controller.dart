import 'package:flutter/foundation.dart';

import '../../domain/models/theme_settings.dart';
import '../../domain/services/settings_service.dart';

class SettingsController extends ChangeNotifier {
  final SettingsService _settingsService;

  ThemeSettings _settings = const ThemeSettings();

  bool _isInitialized = false;
  bool _isLoading = false;

  SettingsController(this._settingsService);

  ThemeSettings get settings => _settings;

  bool get isInitialized => _isInitialized;

  bool get isLoading => _isLoading;

  Future<void> initialize() async {
    if (_isInitialized || _isLoading) return;

    _isLoading = true;
    notifyListeners();

    try {
      _settings = await _settingsService.loadThemeSettings();
      _isInitialized = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    await _save(
      _settings.copyWith(mode: mode),
    );
  }

  Future<void> setAccentColor(int colorValue) async {
    await _save(
      _settings.copyWith(
        accentColorValue: colorValue,
      ),
    );
  }

  Future<void> _save(ThemeSettings newSettings) async {
    await _settingsService.saveThemeSettings(
      newSettings,
    );

    _settings = newSettings;
    notifyListeners();
  }
}
