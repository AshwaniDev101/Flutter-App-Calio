import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/google_sign_in_card.dart';
import '../../import_exporter/view/import_exporter_page.dart';
import '../../themes/view/theme_page.dart';
import '../../trash/view/trash_page.dart';
import 'calorie_configure_page.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.watch(themeProvider);
    final calorieConfig = ref.watch(calorieConfigProvider);
    final relativeTickSpacing = ref.watch(relativeTickSpacingProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Account & Sync',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                const GoogleSignInCard(),
                const SizedBox(height: 28),
                Text(
                  'Appearance',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                      child: Icon(Icons.palette_outlined, color: theme.colorScheme.primary),
                    ),
                    title: Text(
                      'App Theme',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('Current theme: ${currentTheme.label}'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ThemesPage()),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Goals & Thresholds',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                          child: Icon(Icons.tune_rounded, color: theme.colorScheme.primary),
                        ),
                        title: Text(
                          'Calorie Configure',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Goal: ${trimTrailingZero(calorieConfig.minimumGoalCalories)}–${trimTrailingZero(calorieConfig.maximumGoalCalories)} kcal · Exceeded: ${trimTrailingZero(calorieConfig.exceededCalories)} kcal',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CalorieConfigurePage()),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        key: const ValueKey('relative_tick_spacing_switch'),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        secondary: CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                          child: Icon(Icons.linear_scale_rounded, color: theme.colorScheme.primary),
                        ),
                        title: Text(
                          'Relative Tick Spacing',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          relativeTickSpacing
                              ? 'Ticks are spaced proportionally to calorie values'
                              : 'Ticks are spaced at equal intervals across the bar',
                        ),
                        value: relativeTickSpacing,
                        onChanged: (value) {
                          ref
                              .read(relativeTickSpacingProvider.notifier)
                              .setRelativeTickSpacing(value);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Data & Trash',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                          child: Icon(Icons.swap_vert_rounded, color: theme.colorScheme.primary),
                        ),
                        title: Text(
                          'Backup & Restore',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text('Export data backups or restore from JSON/CSV files'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ImportExporterPage()),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.errorContainer.withValues(alpha: 0.3),
                          child: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.error),
                        ),
                        title: Text(
                          'Trash',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text('View, restore, or permanently delete items'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const TrashPage()),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
