import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 28),

              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.turquoise.withValues(
                        alpha: 0.14,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      color: AppColors.turquoise,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'MNEMORA',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Settings',
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        '/settings',
                      );
                    },
                    icon: const Icon(
                      Icons.tune_rounded,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 48),

              Text(
                'Your reading space.',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'A place for everything you love to read.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(
                    alpha: 0.65,
                  ),
                ),
              ),

              const Spacer(),

              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.menu_book_rounded,
                      size: 76,
                      color: AppColors.turquoise.withValues(
                        alpha: 0.75,
                      ),
                    ),

                    const SizedBox(height: 20),

                    Text(
                      'Your library is waiting.',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Your reading collection will appear here.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              Center(
                child: Text(
                  'READ • EXPLORE • REMEMBER',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isDark
                        ? Colors.white54
                        : Colors.black45,
                    letterSpacing: 2,
                  ),
                ),
              ),

              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
