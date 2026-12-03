import 'package:flutter/material.dart';
import '../../core/helpers/date_time_helper.dart';
import '../../core/theme/heatmap_theme_colors.dart';
import '../../features/home/models/food_stats.dart';

export 'large_month_heatmap_widget.dart';

class MonthHeatmapWidget extends StatelessWidget {
  final DateTime currentDateTime;
  final Map<String, FoodStats> heatmapData;

  const MonthHeatmapWidget({
    super.key,
    required this.currentDateTime,
    required this.heatmapData,
  });

  @override
  Widget build(BuildContext context) {
    return HeatmapGrid(
      currentDateTime: currentDateTime,
      heatmapData: heatmapData,
    );
  }
}

class HeatmapGrid extends StatelessWidget {
  final DateTime currentDateTime;
  final Map<String, FoodStats> heatmapData;

  final double hSpacing = 4;
  final double vSpacing = 4;

  const HeatmapGrid({
    super.key,
    required this.currentDateTime,
    required this.heatmapData,
  });

  int _daysInMonth(DateTime date) => DateTime(date.year, date.month + 1, 0).day;

  Color _getColor(double calories, HeatmapThemeColors heatmapColors) {
    if (calories > 0 && calories <= 1500) {
      final double alpha = ((calories / 1500)).clamp(0.0, 1.0);
      return heatmapColors.neutral.withValues(alpha: alpha);
    } else if (calories > 1500 && calories <= 1700) {
      final double alpha = (0.6 + ((calories - 1500) / 200) * 0.4).clamp(0.6, 1.0);
      return heatmapColors.transition.withValues(alpha: alpha);
    } else if (calories > 1700 && calories <= 2500) {
      final double alpha = (0.4 + ((calories - 1700) / 800) * 0.6).clamp(0.4, 1.0);
      return heatmapColors.optimal.withValues(alpha: alpha);
    } else if (calories > 2500) {
      final double alpha = (0.6 + ((calories - 2500) / 1000) * 0.4).clamp(0.6, 1.0);
      return heatmapColors.over.withValues(alpha: alpha);
    } else {
      return heatmapColors.empty;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heatmapColors = context.heatmapColors;
    final now = currentDateTime;
    final daysInMonth = _daysInMonth(now);

    const int columnsPerRow = 17;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: LayoutBuilder(builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final totalHSpacing = (columnsPerRow - 1) * hSpacing;
        final boxSize = (availableWidth - totalHSpacing) / columnsPerRow;

        final cells = List.generate(daysInMonth, (index) {
          final dayNumber = index + 1;
          final date = DateTime(now.year, now.month, dayNumber);
          final key = DateTimeHelper.toHeatmapKey(date);

          final stats = heatmapData[key];
          final calories = stats?.calories ?? 0.0;

          final isToday = (now.day == dayNumber &&
              DateTime.now().month == now.month &&
              DateTime.now().year == now.year);

          return HeatmapCell(
            day: dayNumber,
            color: _getColor(calories, heatmapColors),
            isToday: isToday,
            size: boxSize,
            vSpacing: vSpacing,
          );
        });

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${DateTimeHelper.getMonthName(now)} ${now.year}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Icon(
                  Icons.grid_on_rounded,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: hSpacing,
              runSpacing: 0,
              children: cells,
            ),
          ],
        );
      }),
    );
  }
}

class HeatmapCell extends StatelessWidget {
  final int day;
  final Color color;
  final bool isToday;
  final double size;
  final double vSpacing;

  const HeatmapCell({
    super.key,
    required this.day,
    required this.color,
    required this.isToday,
    required this.size,
    required this.vSpacing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: size,
      height: size,
      margin: EdgeInsets.only(bottom: vSpacing),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
        border: isToday
            ? Border.all(width: 1.5, color: theme.colorScheme.primary)
            : null,
      ),
      child: Center(
        child: Text(
          "$day",
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 8,
            fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
            color: color == context.heatmapColors.empty
                ? theme.colorScheme.onSurfaceVariant
                : Colors.black87,
          ),
        ),
      ),
    );
  }
}
