import 'package:flutter/material.dart';

import '../../domain/models/theme_presets.dart';
import '../../domain/models/theme_settings.dart';
import '../controllers/settings_controller.dart';

class SettingsPage extends StatefulWidget {
  final SettingsController controller;

  const SettingsPage({
    super.key,
    required this.controller,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  void initState() {
    super.initState();
    widget.controller.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, child) {
        final controller = widget.controller;
        final settings = controller.settings;

        if (!controller.isInitialized) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Settings'),
            ),
            body: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Settings'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (controller.errorMessage != null) ...[
                _buildErrorMessage(
                  context,
                  controller.errorMessage!,
                ),
                const SizedBox(height: 20),
              ],

              _buildSectionTitle(
                context,
                'Appearance',
              ),

              const SizedBox(height: 12),

              _buildThemeModeSelector(
                settings.mode,
                controller,
              ),

              const SizedBox(height: 28),

              _buildSectionTitle(
                context,
                'Accent color',
              ),

              const SizedBox(height: 8),

              Text(
                'Choose the color that defines your '
                'reading experience.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),

              const SizedBox(height: 18),

              _buildColorSelector(
                settings.accentColorValue,
                controller,
              ),

              const SizedBox(height: 32),

              _buildSectionTitle(
                context,
                'Reading experience',
              ),

              const SizedBox(height: 8),

              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.chrome_reader_mode_rounded,
                  ),
                  title: const Text('Reader settings'),
                  subtitle: const Text(
                    'Customize layout, background and controls.',
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                  ),
                  onTap: () {
                    Navigator.of(context).pushNamed(
                      '/reader-settings',
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildErrorMessage(
    BuildContext context,
    String message,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: colors.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Unable to save settings.\n$message',
              style: TextStyle(
                color: colors.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(
    BuildContext context,
    String title,
  ) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge,
    );
  }

  Widget _buildThemeModeSelector(
    AppThemeMode selectedMode,
    SettingsController controller,
  ) {
    return SegmentedButton<AppThemeMode>(
      segments: const [
        ButtonSegment(
          value: AppThemeMode.system,
          label: Text('System'),
          icon: Icon(Icons.settings_suggest_outlined),
        ),
        ButtonSegment(
          value: AppThemeMode.light,
          label: Text('Light'),
          icon: Icon(Icons.light_mode_outlined),
        ),
        ButtonSegment(
          value: AppThemeMode.dark,
          label: Text('Dark'),
          icon: Icon(Icons.dark_mode_outlined),
        ),
      ],
      selected: {selectedMode},
      onSelectionChanged: (selection) {
        controller.setThemeMode(selection.first);
      },
      showSelectedIcon: false,
      expandedInsets: EdgeInsets.zero,
    );
  }

  Widget _buildColorSelector(
    int selectedColor,
    SettingsController controller,
  ) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: ThemePresets.all.map((preset) {
        final isSelected =
            preset.color.toARGB32() == selectedColor;

        return Tooltip(
          message: preset.name,
          child: InkWell(
            onTap: () {
              controller.setAccentColor(
                preset.color.toARGB32(),
              );
            },
            borderRadius: BorderRadius.circular(30),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: preset.color,
                shape: BoxShape.circle,
                border: isSelected
                    ? Border.all(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface,
                        width: 3,
                      )
                    : null,
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
        );
      }).toList(),
    );
  }
}
