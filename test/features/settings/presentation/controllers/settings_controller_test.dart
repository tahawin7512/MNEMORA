
import 'package:flutter_test/flutter_test.dart';

import 'package:mnemora/features/settings/domain/models/theme_settings.dart';
import 'package:mnemora/features/settings/domain/services/settings_service.dart';
import 'package:mnemora/features/settings/presentation/controllers/settings_controller.dart';

class FakeSettingsService implements SettingsService {
  ThemeSettings storedSettings = const ThemeSettings();

  int failuresRemaining = 0;

  @override
  Future<ThemeSettings> loadThemeSettings() async {
    return storedSettings;
  }

  @override
  Future<void> saveThemeSettings(
    ThemeSettings settings,
  ) async {
    if (failuresRemaining > 0) {
      failuresRemaining--;

      throw StateError('Simulated storage failure');
    }

    storedSettings = settings;
  }
}

void main() {
  group('SettingsController', () {
    late FakeSettingsService service;
    late SettingsController controller;

    setUp(() {
      service = FakeSettingsService();
      controller = SettingsController(service);
    });

    tearDown(() {
      controller.dispose();
    });

    test('starts with default settings', () {
      expect(controller.settings.mode, AppThemeMode.system);

      expect(
        controller.settings.accentColorValue,
        0xFF20A6A6,
      );

      expect(controller.isInitialized, false);
    });

    test('loads saved settings during initialization', () async {
      service.storedSettings = const ThemeSettings(
        mode: AppThemeMode.dark,
        accentColorValue: 0xFF6546A5,
      );

      await controller.initialize();

      expect(controller.isInitialized, true);
      expect(controller.settings.mode, AppThemeMode.dark);

      expect(
        controller.settings.accentColorValue,
        0xFF6546A5,
      );
    });

    test('saves selected theme mode', () async {
      await controller.initialize();

      await controller.setThemeMode(AppThemeMode.dark);

      expect(controller.settings.mode, AppThemeMode.dark);
      expect(service.storedSettings.mode, AppThemeMode.dark);
    });

    test('saves selected accent color', () async {
      await controller.initialize();

      await controller.setAccentColor(0xFFA52D43);

      expect(
        controller.settings.accentColorValue,
        0xFFA52D43,
      );

      expect(
        service.storedSettings.accentColorValue,
        0xFFA52D43,
      );
    });

    test('preserves rapid consecutive changes', () async {
      await controller.initialize();

      await Future.wait([
        controller.setThemeMode(AppThemeMode.dark),
        controller.setAccentColor(0xFF6546A5),
      ]);

      expect(controller.settings.mode, AppThemeMode.dark);

      expect(
        controller.settings.accentColorValue,
        0xFF6546A5,
      );

      expect(service.storedSettings.mode, AppThemeMode.dark);

      expect(
        service.storedSettings.accentColorValue,
        0xFF6546A5,
      );
    });

    test('does not initialize more than once', () async {
      service.storedSettings = const ThemeSettings(
        mode: AppThemeMode.dark,
      );

      await controller.initialize();

      service.storedSettings = const ThemeSettings(
        mode: AppThemeMode.light,
      );

      await controller.initialize();

      expect(controller.settings.mode, AppThemeMode.dark);
    });

    test('restores persisted settings after save failure', () async {
      await controller.initialize();

      service.failuresRemaining = 1;

      await controller.setThemeMode(AppThemeMode.dark);

      expect(controller.settings.mode, AppThemeMode.system);
      expect(controller.errorMessage, isNotNull);
      expect(service.storedSettings.mode, AppThemeMode.system);
    });

    test('restores last persisted settings after consecutive failures',
        () async {
      await controller.initialize();

      service.failuresRemaining = 2;

      await Future.wait([
        controller.setThemeMode(AppThemeMode.dark),
        controller.setAccentColor(0xFF6546A5),
      ]);

      expect(controller.settings.mode, AppThemeMode.system);

      expect(
        controller.settings.accentColorValue,
        0xFF20A6A6,
      );

      expect(controller.errorMessage, isNotNull);
      expect(service.storedSettings.mode, AppThemeMode.system);

      expect(
        service.storedSettings.accentColorValue,
        0xFF20A6A6,
      );
    });
  });
}
