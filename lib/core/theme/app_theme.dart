import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/logger.dart';
import 'app_typography.dart';
import 'calorie_bar_colors.dart';
import 'dynamic_palette_colors.dart';
import 'heatmap_theme_colors.dart';

part 'custom_themes/light.dart';
part 'custom_themes/dark.dart';
part 'custom_themes/dracula.dart';
part 'custom_themes/ocean.dart';

// THEME ENUM
enum AppThemeType {
  light(
    label: 'Light Mode',
    subtitle: 'Standard bright and clean look',
    iconColor: Colors.orange,
  ),
  dark(
    label: 'Dark Mode',
    subtitle: 'Easy on the eyes, deep blue tint',
    iconColor: Colors.indigo,
  ),
  dracula(
    label: 'Dracula',
    subtitle: 'Vibrant dark purple aesthetic',
    iconColor: Color(0xFFBD93F9),
  ),
  ocean(
    label: 'Ocean Breeze',
    subtitle: 'Refreshing light blue & teal',
    iconColor: Color(0xFF1E6091),
  );

  final String label;
  final String subtitle;
  final Color iconColor;

  const AppThemeType({
    required this.label,
    required this.subtitle,
    required this.iconColor,
  });
}

final themeProvider = NotifierProvider<ThemeNotifier, AppThemeType>(ThemeNotifier.new);

// STATE MANAGER (RIVERPOD)
class ThemeNotifier extends Notifier<AppThemeType> {
  static const String _keyThemeType = 'theme_type';

  @override
  AppThemeType build() {
    _loadInitialTheme();
    return AppThemeType.dark;
  }

  Future<void> _loadInitialTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final savedThemeStr = prefs.getString(_keyThemeType);
    if (savedThemeStr != null) {
      final matched = AppThemeType.values.firstWhere(
        (t) => t.name == savedThemeStr,
        orElse: () => AppThemeType.dark,
      );
      if (state != matched) {
        state = matched;
        AppLogger.d("ThemeNotifier: Restored persisted theme '${matched.label}' (${matched.name}) from preferences");
      }
    }
  }

  Future<void> setTheme(AppThemeType type) async {
    state = type;
    AppLogger.d("ThemeNotifier: Theme changed to '${type.label}' (${type.name})");
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeType, type.name);
  }
}

// UI THEME RESOLVER
class Themes {
  /// Resolves the unified ThemeData package based on the active state selection
  static ThemeData getThemeData(AppThemeType type) {
    ThemeData theme;
    switch (type) {
      case AppThemeType.light:
        theme = _lightThemeData;
        break;
      case AppThemeType.dark:
        theme = _darkThemeData;
        break;
      case AppThemeType.dracula:
        theme = _draculaThemeData;
        break;
      case AppThemeType.ocean:
        theme = _oceanThemeData;
        break;
    }

    final colorScheme = theme.colorScheme;
    return theme.copyWith(
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainer,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class AppTheme {
  static ThemeData get lightTheme => Themes.getThemeData(AppThemeType.light);
  static ThemeData get darkTheme => Themes.getThemeData(AppThemeType.dark);
}
