import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/calorie_config.dart';
import '../../core/helpers/date_time_helper.dart';
import '../../core/models/food_stats.dart';
import '../../core/theme/calorie_bar_colors.dart';

import 'month_calendar_heatmap.dart';

class MiniHeatmapWidget extends StatelessWidget {
  final DateTime currentDateTime;
  final Map<String, FoodStats> heatmapData;
  final ValueChanged<DateTime>? onDateSelected;
  final VoidCallback? onTap;

  const MiniHeatmapWidget({
    super.key,
    required this.currentDateTime,
    required this.heatmapData,
    this.onDateSelected,
    this.onTap,
  });

  void _showCalendarPopup(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: MonthCalendarHeatmap(
            currentDateTime: currentDateTime,
            heatmapData: heatmapData,
            onClose: () => Navigator.of(dialogContext).pop(),
            onDateSelected: (date) {
              Navigator.of(dialogContext).pop();
              onDateSelected?.call(date);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? () => _showCalendarPopup(context),
        borderRadius: BorderRadius.circular(12),
        hoverColor: theme.colorScheme.onSurface.withValues(alpha: 0.04),
        splashColor: theme.colorScheme.primary.withValues(alpha: 0.08),
        highlightColor: theme.colorScheme.primary.withValues(alpha: 0.05),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: HeatmapGrid(
            currentDateTime: currentDateTime,
            heatmapData: heatmapData,
          ),
        ),
      ),
    );
  }
}

class HeatmapGrid extends ConsumerWidget {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final heatmapColors = context.heatmapColors;
    final timeline = ref.watch(calorieGoalTimelineProvider);
    final now = currentDateTime;
    final daysInMonth = _daysInMonth(now);

    const int columnsPerRow = 17;

    return LayoutBuilder(builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final totalHSpacing = (columnsPerRow - 1) * hSpacing;
        final rawBoxSize = (availableWidth - totalHSpacing) / columnsPerRow;
        final boxSize = rawBoxSize.isFinite && rawBoxSize > 0 ? rawBoxSize : 0.0;

        final cells = List.generate(daysInMonth, (index) {
          final dayNumber = index + 1;
          final date = DateTime(now.year, now.month, dayNumber);
          final key = DateTimeHelper.toHeatmapKey(date);

          final stats = heatmapData[key];
          final calories = stats?.calories ?? 0.0;
          final dayConfig = timeline.configForDate(date);

          final isToday = (now.day == dayNumber &&
              DateTime.now().month == now.month &&
              DateTime.now().year == now.year);

          return HeatmapCell(
            day: dayNumber,
            color: dayConfig.heatmapColorFor(calories, heatmapColors),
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
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Icon(
                  Icons.grid_on_rounded,
                  size: 12,
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: hSpacing,
              runSpacing: 0,
              children: cells,
            ),
          ],
        );
      });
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
    final emptyColor = context.heatmapColors.empty;
    final isEmpty = color == emptyColor;

    return Container(
      width: size,
      height: size,
      margin: EdgeInsets.only(bottom: vSpacing),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
        border: isToday
            ? Border.all(width: 1.5, color: theme.colorScheme.primary)
            : (isEmpty
                ? Border.all(
                    width: 0.5,
                    color: theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
                  )
                : null),
      ),
      child: Center(
        child: Text(
          "$day",
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 7.5,
            fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
            color: isEmpty
                ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7)
                : (color.computeLuminance() > 0.45 ? Colors.black87 : Colors.white),
          ),
        ),
      ),
    );
  }
}
