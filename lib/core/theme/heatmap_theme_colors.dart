import 'package:flutter/material.dart';

@immutable
class HeatmapThemeColors extends ThemeExtension<HeatmapThemeColors> {
  final Color neutral;
  final Color transition;
  final Color optimal;
  final Color over;
  final Color empty;

  const HeatmapThemeColors({
    required this.neutral,
    required this.transition,
    required this.optimal,
    required this.over,
    required this.empty,
  });

  /// Retrieves the active theme's [HeatmapThemeColors] extension or fallback
  static HeatmapThemeColors of(BuildContext context) {
    return Theme.of(context).extension<HeatmapThemeColors>() ?? HeatmapThemeColors.light();
  }

  factory HeatmapThemeColors.light() => const HeatmapThemeColors(
        neutral: Color(0xFF504D4D),
        transition: Color(0xFF6BCF9D),
        optimal: Color(0xFFFFD166),
        over: Color(0xFFFF6B6B),
        empty: Color(0xFFECEFF1),
      );

  factory HeatmapThemeColors.dark() => const HeatmapThemeColors(
        neutral: Color(0xFF757B9A),
        transition: Color(0xFF5CE1E6),
        optimal: Color(0xFFFFD166),
        over: Color(0xFFFF897D),
        empty: Color(0xFF22263A),
      );

  factory HeatmapThemeColors.dracula() => const HeatmapThemeColors(
        neutral: Color(0xFF6272A4),
        transition: Color(0xFF50FA7B),
        optimal: Color(0xFFF1FA8C),
        over: Color(0xFFFF5555),
        empty: Color(0xFF282A36),
      );

  factory HeatmapThemeColors.ocean() => const HeatmapThemeColors(
        neutral: Color(0xFF486581),
        transition: Color(0xFF52B788),
        optimal: Color(0xFFFFD166),
        over: Color(0xFFD90429),
        empty: Color(0xFFEEF4F8),
      );

  @override
  HeatmapThemeColors copyWith({
    Color? neutral,
    Color? transition,
    Color? optimal,
    Color? over,
    Color? empty,
  }) {
    return HeatmapThemeColors(
      neutral: neutral ?? this.neutral,
      transition: transition ?? this.transition,
      optimal: optimal ?? this.optimal,
      over: over ?? this.over,
      empty: empty ?? this.empty,
    );
  }

  @override
  HeatmapThemeColors lerp(ThemeExtension<HeatmapThemeColors>? other, double t) {
    if (other is! HeatmapThemeColors) return this;
    return HeatmapThemeColors(
      neutral: Color.lerp(neutral, other.neutral, t)!,
      transition: Color.lerp(transition, other.transition, t)!,
      optimal: Color.lerp(optimal, other.optimal, t)!,
      over: Color.lerp(over, other.over, t)!,
      empty: Color.lerp(empty, other.empty, t)!,
    );
  }
}

extension HeatmapThemeColorsContextX on BuildContext {
  HeatmapThemeColors get heatmapColors => HeatmapThemeColors.of(this);
}
