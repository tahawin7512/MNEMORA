import 'package:flutter/material.dart';

import '../../domain/models/reader_settings.dart';
import '../controllers/reader_settings_controller.dart';

class ReaderSettingsPage extends StatelessWidget {
  final ReaderSettingsController controller;

  const ReaderSettingsPage({
    super.key,
    required this.controller,
  });

  String _toolbarLabel(ReaderToolbarPosition value) {
    switch (value) {
      case ReaderToolbarPosition.top:
        return 'Top';
      case ReaderToolbarPosition.bottom:
        return 'Bottom';
      case ReaderToolbarPosition.hidden:
        return 'Hidden';
    }
  }

  String _layoutLabel(ReaderPageLayout value) {
    switch (value) {
      case ReaderPageLayout.single:
        return 'Single page';
      case ReaderPageLayout.double:
        return 'Double page';
      case ReaderPageLayout.verticalContinuous:
        return 'Vertical continuous';
    }
  }

  String _directionLabel(
    ReaderNavigationDirection value,
  ) {
    switch (value) {
      case ReaderNavigationDirection.leftToRight:
        return 'Left to right';
      case ReaderNavigationDirection.rightToLeft:
        return 'Right to left';
    }
  }

  String _backgroundLabel(ReaderBackground value) {
    switch (value) {
      case ReaderBackground.black:
        return 'Black';
      case ReaderBackground.darkGray:
        return 'Dark gray';
      case ReaderBackground.white:
        return 'White';
      case ReaderBackground.sepia:
        return 'Sepia';
    }
  }

  Future<void> _update(
    BuildContext context,
    ReaderSettings settings,
  ) async {
    try {
      await controller.update(settings);
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to save settings: $error',
          ),
        ),
      );
    }
  }

  Future<void> _reset(BuildContext context) async {
    try {
      await controller.reset();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reader settings restored.'),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to reset settings: $error',
          ),
        ),
      );
    }
  }

  Widget _sectionTitle(
    BuildContext context,
    String title,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 24,
        bottom: 10,
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  Widget _dropdown<T>({
    required String title,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      trailing: DropdownButton<T>(
        value: value,
        items: items,
        onChanged: onChanged,
      ),
    );
  }

  Widget _switch({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        if (!controller.isInitialized) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Reading experience'),
            ),
            body: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final settings = controller.settings;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Reading experience'),
            actions: [
              IconButton(
                tooltip: 'Restore defaults',
                onPressed: () => _reset(context),
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 12,
            ),
            children: [
              if (controller.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    controller.errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),

              _sectionTitle(context, 'Layout'),

              _dropdown<ReaderPageLayout>(
                title: 'Page layout',
                value: settings.pageLayout,
                items: ReaderPageLayout.values.map((value) {
                  return DropdownMenuItem(
                    value: value,
                    child: Text(_layoutLabel(value)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;

                  _update(
                    context,
                    settings.copyWith(pageLayout: value),
                  );
                },
              ),

              _dropdown<ReaderNavigationDirection>(
                title: 'Reading direction',
                value: settings.navigationDirection,
                items: ReaderNavigationDirection.values.map((value) {
                  return DropdownMenuItem(
                    value: value,
                    child: Text(_directionLabel(value)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;

                  _update(
                    context,
                    settings.copyWith(
                      navigationDirection: value,
                    ),
                  );
                },
              ),

              _sectionTitle(context, 'Appearance'),

              _dropdown<ReaderBackground>(
                title: 'Page background',
                value: settings.background,
                items: ReaderBackground.values.map((value) {
                  return DropdownMenuItem(
                    value: value,
                    child: Text(_backgroundLabel(value)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;

                  _update(
                    context,
                    settings.copyWith(background: value),
                  );
                },
              ),

              _dropdown<ReaderToolbarPosition>(
                title: 'Toolbar position',
                value: settings.toolbarPosition,
                items: ReaderToolbarPosition.values.map((value) {
                  return DropdownMenuItem(
                    value: value,
                    child: Text(_toolbarLabel(value)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;

                  _update(
                    context,
                    settings.copyWith(toolbarPosition: value),
                  );
                },
              ),

              _sectionTitle(context, 'Controls'),

              _switch(
                title: 'Page counter',
                subtitle: 'Show the current page and total pages.',
                value: settings.showPageCounter,
                onChanged: (value) {
                  _update(
                    context,
                    settings.copyWith(showPageCounter: value),
                  );
                },
              ),

              _switch(
                title: 'Progress bar',
                subtitle: 'Show reading progress.',
                value: settings.showProgressBar,
                onChanged: (value) {
                  _update(
                    context,
                    settings.copyWith(showProgressBar: value),
                  );
                },
              ),

              _switch(
                title: 'Auto-hide toolbar',
                subtitle: 'Hide reader controls automatically.',
                value: settings.autoHideToolbar,
                onChanged: (value) {
                  _update(
                    context,
                    settings.copyWith(autoHideToolbar: value),
                  );
                },
              ),

              _switch(
                title: 'Keep screen on',
                subtitle: 'Prevent the screen from sleeping while reading.',
                value: settings.keepScreenOn,
                onChanged: (value) {
                  _update(
                    context,
                    settings.copyWith(keepScreenOn: value),
                  );
                },
              ),

              const SizedBox(height: 28),
            ],
          ),
        );
      },
    );
  }
}
