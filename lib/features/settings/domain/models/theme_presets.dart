import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class ThemePreset {
  final String id;
  final String name;
  final Color color;

  const ThemePreset({
    required this.id,
    required this.name,
    required this.color,
  });
}

abstract final class ThemePresets {
  static const List<ThemePreset> all = [
    ThemePreset(
      id: 'turquoise',
      name: 'Turquoise',
      color: AppColors.turquoise,
    ),
    ThemePreset(
      id: 'purple',
      name: 'Royal Purple',
      color: AppColors.royalPurple,
    ),
    ThemePreset(
      id: 'amber',
      name: 'Amber',
      color: AppColors.amber,
    ),
    ThemePreset(
      id: 'sand',
      name: 'Sand',
      color: AppColors.sand,
    ),
    ThemePreset(
      id: 'ruby',
      name: 'Ruby',
      color: AppColors.ruby,
    ),
  ];

  static ThemePreset findById(String id) {
    return all.firstWhere(
      (preset) => preset.id == id,
      orElse: () => all.first,
    );
  }

  static ThemePreset findByColor(int colorValue) {
    return all.firstWhere(
      (preset) => preset.color.toARGB32() == colorValue,
      orElse: () => all.first,
    );
  }
}
