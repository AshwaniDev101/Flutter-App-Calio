import 'package:flutter/material.dart';
import '../../core/helpers/date_time_helper.dart';
import '../../core/theme/calorie_bar_colors.dart';
import '../../features/home/models/food_stats.dart';

/// A compact month heatmap widget with wrapping day cells and no weekday headers.
class CompactMonthHeatmap extends StatefulWidget {
  final DateTime currentDateTime;
  final Map<String, FoodStats> heatmapData;
  final ValueChanged<DateTime>? onDateSelected;
  final ValueChanged<DateTime>? onMonthChanged;
  final bool showControls;
  final bool showLegend;
  final double cellSize;
  final double spacing;

  const CompactMonthHeatmap({
    super.key,
    required this.currentDateTime,
    required this.heatmapData,
    this.onDateSelected,
    this.onMonthChanged,
    this.showControls = true,
    this.showLegend = true,
    this.cellSize = 26,
    this.spacing = 4,
  });

  @override
  State<CompactMonthHeatmap> createState() => _CompactMonthHeatmapState();
}

class _CompactMonthHeatmapState extends State<CompactMonthHeatmap> {
  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    _displayedMonth = DateTime(widget.currentDateTime.year, widget.currentDateTime.month, 1);
  }

  @override
  void didUpdateWidget(covariant CompactMonthHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentDateTime.year != widget.currentDateTime.year ||
        oldWidget.currentDateTime.month != widget.currentDateTime.month) {
      setState(() {
        _displayedMonth = DateTime(widget.currentDateTime.year, widget.currentDateTime.month, 1);
      });
    }
  }

  void _changeMonth(int delta) {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month + delta, 1);
    });
    widget.onMonthChanged?.call(_displayedMonth);
  }

  Color _getColor(double calories, CalorieBarColors colors) {
    if (calories > 0 && calories <= 1500) {
      final double alpha = (calories / 1500).clamp(0.2, 1.0);
      return colors.neutral.withValues(alpha: alpha);
    } else if (calories > 1500 && calories <= 1700) {
      final double alpha = (0.6 + ((calories - 1500) / 200) * 0.4).clamp(0.6, 1.0);
      return colors.transition.withValues(alpha: alpha);
    } else if (calories > 1700 && calories <= 2500) {
      final double alpha = (0.4 + ((calories - 1700) / 800) * 0.6).clamp(0.4, 1.0);
      return colors.optimal.withValues(alpha: alpha);
    } else if (calories > 2500) {
      final double alpha = (0.6 + ((calories - 2500) / 1000) * 0.4).clamp(0.6, 1.0);
      return colors.over.withValues(alpha: alpha);
    } else {
      return colors.empty;
    }
  }

  String _getCategoryName(double calories) {
    if (calories <= 0) return 'No entries';
    if (calories <= 1500) return 'Under (≤1500 kcal)';
    if (calories <= 1700) return 'Transition (1501-1700 kcal)';
    if (calories <= 2500) return 'Optimal (1701-2500 kcal)';
    return 'Over Target (>2500 kcal)';
  }

  List<DateTime> _buildMonthDays() {
    final daysInMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    return List.generate(
      daysInMonth,
          (index) => DateTime(_displayedMonth.year, _displayedMonth.month, index + 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final monthDays = _buildMonthDays();
    final now = DateTime.now();

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showControls) ...[
            _buildHeader(theme),
            const SizedBox(height: 10),
          ],
          Wrap(
            spacing: widget.spacing,
            runSpacing: widget.spacing,
            children: monthDays.map((date) {
              final dateKey = DateTimeHelper.toHeatmapKey(date);
              final calories = widget.heatmapData[dateKey]?.calories ?? 0.0;
              final cellColor = _getColor(calories, context.heatmapColors);
              final isToday = DateTimeHelper.isSameDate(date, now);
              final isSelected = DateTimeHelper.isSameDate(date, widget.currentDateTime);

              return _CompactHeatmapCell(
                date: date,
                size: widget.cellSize,
                calories: calories,
                color: cellColor,
                isToday: isToday,
                isSelected: isSelected,
                categoryName: _getCategoryName(calories),
                onTap: () => widget.onDateSelected?.call(date),
              );
            }).toList(),
          ),
          if (widget.showLegend) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3)),
            const SizedBox(height: 8),
            _buildLegend(theme, context.heatmapColors),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    final monthYearText = '${DateTimeHelper.getMonthName(_displayedMonth)} ${_displayedMonth.year}';

    return Row(
      children: [
        Text(
          monthYearText,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        InkWell(
          onTap: () => _changeMonth(-1),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.chevron_left_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: 4),
        InkWell(
          onTap: () => _changeMonth(1),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.chevron_right_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Widget _buildLegend(ThemeData theme, CalorieBarColors colors) {
    final legendItems = [
      (label: '0', color: colors.empty, isBordered: true),
      (label: '≤1.5k', color: colors.neutral, isBordered: false),
      (label: '1.5-1.7k', color: colors.transition, isBordered: false),
      (label: '1.7-2.5k', color: colors.optimal, isBordered: false),
      (label: '>2.5k', color: colors.over, isBordered: false),
    ];

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: legendItems.map((item) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: item.color,
                borderRadius: BorderRadius.circular(2.5),
                border: item.isBordered
                    ? Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6), width: 0.8)
                    : null,
              ),
            ),
            const SizedBox(width: 3),
            Text(
              item.label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 9.5,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}

class _CompactHeatmapCell extends StatelessWidget {
  final DateTime date;
  final double size;
  final double calories;
  final Color color;
  final bool isToday;
  final bool isSelected;
  final String categoryName;
  final VoidCallback onTap;

  const _CompactHeatmapCell({
    required this.date,
    required this.size,
    required this.calories,
    required this.color,
    required this.isToday,
    required this.isSelected,
    required this.categoryName,
    required this.onTap,
  });

  Color _getContrastTextColor(Color bgColor, BuildContext context) {
    if (bgColor == context.heatmapColors.empty || color.a < 0.15) {
      return Theme.of(context).colorScheme.onSurface;
    }
    return bgColor.computeLuminance() > 0.45 ? Colors.black87 : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = _getContrastTextColor(color, context);
    final formattedDate = DateTimeHelper.toDDMMYYYY(date);
    final tooltipMessage = calories > 0
        ? '$formattedDate · ${calories.round()} kcal ($categoryName)'
        : '$formattedDate · No entries';

    return Tooltip(
      message: tooltipMessage,
      waitDuration: const Duration(milliseconds: 250),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : isToday
                  ? theme.colorScheme.primary.withValues(alpha: 0.7)
                  : theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
              width: isSelected ? 1.6 : (isToday ? 1.2 : 0.7),
            ),
          ),
          child: Text(
            '${date.day}',
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10,
              fontWeight: isSelected || isToday ? FontWeight.w800 : FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}