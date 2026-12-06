import 'package:flutter/foundation.dart';

import '../../domain/models/theme_settings.dart';
import '../../domain/services/settings_service.dart';

class SettingsController extends ChangeNotifier {
  final SettingsService _settingsService;

  ThemeSettings _settings = const ThemeSettings();

  ThemeSettings _persistedSettings = const ThemeSettings();

  Future<void> _saveQueue = Future<void>.value();

  bool _isInitialized = false;
  bool _isLoading = false;

  String? _errorMessage;

  SettingsController(this._settingsService);

  ThemeSettings get settings => _settings;

  bool get isInitialized => _isInitialized;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    if (_isInitialized || _isLoading) return;

    _isLoading = true;
    notifyListeners();

    try {
      final loadedSettings =
          await _settingsService.loadThemeSettings();

      _settings = loadedSettings;
      _persistedSettings = loadedSettings;

      _isInitialized = true;
      _errorMessage = null;
    } catch (error) {
      _errorMessage = error.toString();
      rethrow;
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
    _settings = newSettings;
    _errorMessage = null;

    notifyListeners();

    final saveOperation = _saveQueue.then((_) async {
      await _settingsService.saveThemeSettings(
        newSettings,
      );

      _persistedSettings = newSettings;

      if (identical(_settings, newSettings)) {
        _errorMessage = null;
      }
    });

    _saveQueue = saveOperation.catchError(
      (Object error) {
        if (identical(_settings, newSettings)) {
          _settings = _persistedSettings;
          _errorMessage = error.toString();

          notifyListeners();
        }
      },
    );

    await _saveQueue;
  }
}
