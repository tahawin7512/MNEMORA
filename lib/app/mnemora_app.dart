import 'package:flutter/material.dart';

import '../core/storage/storage_factory.dart';
import '../core/theme/app_theme_factory.dart';
import '../features/home/presentation/home_page.dart';
import '../features/settings/data/local_settings_service.dart';
import '../features/settings/domain/models/theme_settings.dart';
import '../features/settings/presentation/controllers/settings_controller.dart';
import '../features/settings/presentation/pages/settings_page.dart';

class MnemoraApp extends StatefulWidget {
  const MnemoraApp({super.key});

  @override
  State<MnemoraApp> createState() => _MnemoraAppState();
}

class _MnemoraAppState extends State<MnemoraApp> {
  late final Future<SettingsController> _settingsFuture;

  @override
  void initState() {
    super.initState();
    _settingsFuture = _initializeSettings();
  }

  Future<SettingsController> _initializeSettings() async {
    final storage = await StorageFactory.create();

    final settingsService = LocalSettingsService(storage);

    final controller = SettingsController(settingsService);

    await controller.initialize();

    return controller;
  }

  ThemeMode _resolveThemeMode(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SettingsController>(
      future: _settingsFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Unable to initialize MNEMORA.\n\n'
                    '${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }

        final controller = snapshot.data!;

        return AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            final settings = controller.settings;

            return MaterialApp(
              title: 'MNEMORA',
              debugShowCheckedModeBanner: false,
              theme: AppThemeFactory.createLight(
                settings.accentColorValue,
              ),
              darkTheme: AppThemeFactory.createDark(
                settings.accentColorValue,
              ),
              themeMode: _resolveThemeMode(settings.mode),
              home: const HomePage(),
              routes: {
                '/settings': (context) => SettingsPage(
                      controller: controller,
                    ),
              },
            );
          },
        );
      },
    );
  }
}
