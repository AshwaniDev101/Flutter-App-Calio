import 'dart:math';
import 'package:flutter/material.dart';
import '../../features/user_history/models/week_stats.dart';

@immutable
class DynamicPaletteColors extends ThemeExtension<DynamicPaletteColors> {
  final List<Color> palette;

  const DynamicPaletteColors({required this.palette});

  /// Retrieves the active theme's [DynamicPaletteColors] extension or fallback
  static DynamicPaletteColors of(BuildContext context) {
    return Theme.of(context).extension<DynamicPaletteColors>() ?? DynamicPaletteColors.light();
  }

  /// Returns a color from the palette based on index (with wrapping)
  Color colorAtIndex(int index) {
    if (palette.isEmpty) return Colors.blue;
    return palette[index.abs() % palette.length];
  }

  /// Returns a consistent color for a given week number
  Color colorOnWeek(DateTime dateTime) {
    final weekNumber = WeekStats.getWeekInTheYear(dateTime);
    return colorAtIndex(weekNumber);
  }

  /// Returns a random color from the palette
  Color get randomColor {
    if (palette.isEmpty) return Colors.blue;
    final rand = Random();
    return palette[rand.nextInt(palette.length)];
  }

  factory DynamicPaletteColors.light() => const DynamicPaletteColors(
        palette: [
          Color(0xFFF8BBD0),
          Color(0xFFBBDEFB),
          Color(0xFFC8E6C9),
          Color(0xFFE1BEE7),
          Color(0xFFB2DFDB),
          Color(0xFFFFECB3),
          Color(0xFFFFE0B2),
          Color(0xFFC5CAE9),
          Color(0xFFB2EBF2),
          Color(0xFFFFCDD2),
          Color(0xFFDCEDC8),
          Color(0xFFFFF9C4),
          Color(0xFFD1C4E9),
          Color(0xFFB3E5FC),
          Color(0xFFFFCCBC),
          Color(0xFFE6EE9C),
          Color(0xFFCFD8DC),
          Color(0xFFF3E5F5),
          Color(0xFFEF9A9A),
          Color(0xFFBCAAA4),
          Color(0xFFFFF3E0),
          Color(0xFFA1887F),
          Color(0xFF8D6E63),
          Color(0xFF6D4C41),
          Color(0xFFFFE082),
          Color(0xFFFFCC80),
          Color(0xFFD7CCC8),
          Color(0xFFFF5252),
          Color(0xFFFFA726),
          Color(0xFFFFEB3B),
          Color(0xFF26C6DA),
          Color(0xFF66BB6A),
          Color(0xFF7E57C2),
          Color(0xFF29B6F6),
          Color(0xFFEC407A),
          Color(0xFFAB47BC),
        ],
      );

  factory DynamicPaletteColors.dark() => const DynamicPaletteColors(
        palette: [
          Color(0xFFE57373),
          Color(0xFFF06292),
          Color(0xFFBA68C8),
          Color(0xFF9575CD),
          Color(0xFF7986CB),
          Color(0xFF64B5F6),
          Color(0xFF4FC3F7),
          Color(0xFF4DD0E1),
          Color(0xFF4DB6AC),
          Color(0xFF81C784),
          Color(0xFFFFB74D),
          Color(0xFFFF8A65),
        ],
      );

  factory DynamicPaletteColors.dracula() => const DynamicPaletteColors(
        palette: [
          Color(0xFFFF5555),
          Color(0xFFFF79C6),
          Color(0xFFBD93F9),
          Color(0xFF8BE9FD),
          Color(0xFF50FA7B),
          Color(0xFFF1FA8C),
          Color(0xFFFFB86C),
          Color(0xFFA4F0FF),
          Color(0xFFD6ACFF),
          Color(0xFFFF92D0),
          Color(0xFF69FF94),
          Color(0xFFFFFFA5),
        ],
      );

  factory DynamicPaletteColors.ocean() => const DynamicPaletteColors(
        palette: [
          Color(0xFF1E6091),
          Color(0xFF184E77),
          Color(0xFF1E88E5),
          Color(0xFF48CAE4),
          Color(0xFF0096C7),
          Color(0xFF0077B6),
          Color(0xFF023E8A),
          Color(0xFF00B4D8),
          Color(0xFF52B788),
          Color(0xFFF77F00),
          Color(0xFFE63946),
          Color(0xFF457B9D),
        ],
      );

  @override
  DynamicPaletteColors copyWith({List<Color>? palette}) {
    return DynamicPaletteColors(palette: palette ?? this.palette);
  }

  @override
  DynamicPaletteColors lerp(ThemeExtension<DynamicPaletteColors>? other, double t) {
    if (other is! DynamicPaletteColors) return this;
    if (palette.length != other.palette.length) return other;

    final lerped = <Color>[];
    for (int i = 0; i < palette.length; i++) {
      lerped.add(Color.lerp(palette[i], other.palette[i], t)!);
    }
    return DynamicPaletteColors(palette: lerped);
  }
}

extension DynamicPaletteColorsContextX on BuildContext {
  DynamicPaletteColors get dynamicPaletteColors => DynamicPaletteColors.of(this);
}
