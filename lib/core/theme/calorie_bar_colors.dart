import 'package:flutter/material.dart';

@immutable
class CalorieBarColors extends ThemeExtension<CalorieBarColors> {
  final Color under;
  final Color success;
  final Color warning;
  final Color danger;
  final Color background;

  const CalorieBarColors({
    required this.under,
    required this.success,
    required this.warning,
    required this.danger,
    required this.background,
  });

  /// Heatmap semantic aliases
  Color get neutral => under;
  Color get transition => success;
  Color get optimal => warning;
  Color get over => danger;
  Color get empty => background;

  /// Retrieves the active theme's [CalorieBarColors] extension or fallback
  static CalorieBarColors of(BuildContext context) {
    return Theme.of(context).extension<CalorieBarColors>() ?? CalorieBarColors.light();
  }

  factory CalorieBarColors.light() => const CalorieBarColors(
        under: Color(0xFF504D4D),
        success: Color(0xFF6BCF9D),
        warning: Color(0xFFFFD166),
        danger: Color(0xFFFF6B6B),
        background: Color(0xFFECEFF1),
      );

  factory CalorieBarColors.dark() => const CalorieBarColors(
        under: Color(0xFF757B9A),
        success: Color(0xFF6BCF9D),
        warning: Color(0xFFFFD166),
        danger: Color(0xFFFF897D),
        background: Color(0xFF22263A),
      );

  factory CalorieBarColors.dracula() => const CalorieBarColors(
        under: Color(0xFF6272A4),
        success: Color(0xFF50FA7B),
        warning: Color(0xFFF1FA8C),
        danger: Color(0xFFFF5555),
        background: Color(0xFF282A36),
      );

  factory CalorieBarColors.ocean() => const CalorieBarColors(
        under: Color(0xFF486581),
        success: Color(0xFF52B788),
        warning: Color(0xFFFFD166),
        danger: Color(0xFFD90429),
        background: Color(0xFFEEF4F8),
      );

  @override
  CalorieBarColors copyWith({
    Color? under,
    Color? success,
    Color? warning,
    Color? danger,
    Color? background,
  }) {
    return CalorieBarColors(
      under: under ?? this.under,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      background: background ?? this.background,
    );
  }

  @override
  CalorieBarColors lerp(ThemeExtension<CalorieBarColors>? other, double t) {
    if (other is! CalorieBarColors) return this;
    return CalorieBarColors(
      under: Color.lerp(under, other.under, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      background: Color.lerp(background, other.background, t)!,
    );
  }
}

extension CalorieBarColorsContextX on BuildContext {
  CalorieBarColors get calorieBarColors => CalorieBarColors.of(this);
  CalorieBarColors get heatmapColors => CalorieBarColors.of(this);
}
