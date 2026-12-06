import 'package:flutter/material.dart';

import '../core/storage/storage_factory.dart';
import '../core/storage/storage_service.dart';
import '../core/theme/app_theme_factory.dart';

import '../features/file_management/file_management_factory.dart';
import '../features/file_management/presentation/controllers/file_management_controller.dart';

import '../features/history/history_factory.dart';
import '../features/history/presentation/controllers/reading_history_controller.dart';

import '../features/home/presentation/home_page.dart';

import '../features/reader/data/local_reader_settings_service.dart';
import '../features/reader/domain/services/reader_engine_registry.dart';
import '../features/reader/presentation/controllers/reader_settings_controller.dart';
import '../features/reader/presentation/pages/reader_settings_page.dart';
import '../features/reader/reader_factory.dart';

import '../features/settings/data/local_settings_service.dart';
import '../features/settings/domain/models/theme_settings.dart';
import '../features/settings/presentation/controllers/settings_controller.dart';
import '../features/settings/presentation/pages/settings_page.dart';

class _AppDependencies {
  final SettingsController settingsController;
  final FileManagementController fileManagementController;
  final ReadingHistoryController historyController;
  final ReaderEngineRegistry readerEngineRegistry;
  final ReaderSettingsController readerSettingsController;

  const _AppDependencies({
    required this.settingsController,
    required this.fileManagementController,
    required this.historyController,
    required this.readerEngineRegistry,
    required this.readerSettingsController,
  });

  void dispose() {
    settingsController.dispose();
    fileManagementController.dispose();
    historyController.dispose();
    readerSettingsController.dispose();
  }
}

class MnemoraApp extends StatefulWidget {
  const MnemoraApp({super.key});

  @override
  State<MnemoraApp> createState() => _MnemoraAppState();
}

class _MnemoraAppState extends State<MnemoraApp> {
  late final Future<_AppDependencies> _dependenciesFuture;

  @override
  void initState() {
    super.initState();
    _dependenciesFuture = _initializeDependencies();
  }

  Future<_AppDependencies> _initializeDependencies() async {
    final StorageService storage = await StorageFactory.create();

    final settingsService = LocalSettingsService(storage);
    final settingsController = SettingsController(settingsService);

    await settingsController.initialize();

    final readerSettingsService =
        LocalReaderSettingsService(storage);

    final readerSettingsController =
        ReaderSettingsController(readerSettingsService);

    await readerSettingsController.initialize();

    final fileManagementController =
        FileManagementFactory.create(storage);

    final historyController = HistoryFactory.create(storage);

    final readerEngineRegistry =
        ReaderFactory.createDefaultRegistry();

    return _AppDependencies(
      settingsController: settingsController,
      fileManagementController: fileManagementController,
      historyController: historyController,
      readerEngineRegistry: readerEngineRegistry,
      readerSettingsController: readerSettingsController,
    );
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
  void dispose() {
    _dependenciesFuture.then(
      (dependencies) => dependencies.dispose(),
      onError: (Object error, StackTrace stackTrace) {},
    );

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AppDependencies>(
      future: _dependenciesFuture,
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

        final dependencies = snapshot.data!;
        final settingsController = dependencies.settingsController;

        return AnimatedBuilder(
          animation: settingsController,
          builder: (context, child) {
            final settings = settingsController.settings;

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
              home: HomePage(
                fileManagementController:
                    dependencies.fileManagementController,
                historyController: dependencies.historyController,
                engineRegistry: dependencies.readerEngineRegistry,
                readerSettingsController:
                    dependencies.readerSettingsController,
              ),
              routes: {
                '/settings': (context) => SettingsPage(
                      controller: settingsController,
                    ),
                '/reader-settings': (context) => ReaderSettingsPage(
                      controller:
                          dependencies.readerSettingsController,
                    ),
              },
            );
          },
        );
      },
    );
  }
}
