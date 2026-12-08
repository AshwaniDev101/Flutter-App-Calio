import 'package:flutter/material.dart';

import '../../core/helpers/date_time_helper.dart';
import '../../core/theme/calorie_bar_colors.dart';
import '../../features/home/models/food_stats.dart';

/// Performance-optimized 12-month full-year calendar heatmap with auto-scroll
/// to the current month.
class YearCalendarHeatmap extends StatefulWidget {
  final int initialYear;
  final Map<String, FoodStats> heatmapData;
  final ValueChanged<DateTime>? onDateSelected;
  final ValueChanged<int>? onYearChanged;
  final bool autoScrollToCurrentMonth;

  const YearCalendarHeatmap({
    super.key,
    required this.initialYear,
    required this.heatmapData,
    this.onDateSelected,
    this.onYearChanged,
    this.autoScrollToCurrentMonth = true,
  });

  @override
  State<YearCalendarHeatmap> createState() => _YearCalendarHeatmapState();
}

class _YearCalendarHeatmapState extends State<YearCalendarHeatmap> {
  static const double _neutralMax = 1500;
  static const double _transitionMax = 1700;
  static const double _optimalMax = 2500;

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  late int _selectedYear;
  final Map<int, GlobalKey> _monthKeys = {
    for (int month = 1; month <= 12; month++) month: GlobalKey(),
  };

  // Cached annual stats and per-day calories for the active year
  Map<String, double> _caloriesByDateKey = const {};
  int _activeDays = 0;
  double _totalCaloriesYear = 0;
  int _avgCaloriesDay = 0;

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialYear;
    _recomputeYearData();

    if (widget.autoScrollToCurrentMonth) {
      _scheduleAutoScrollIfCurrentYear();
    }
  }

  @override
  void didUpdateWidget(covariant YearCalendarHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);

    final bool yearChanged = oldWidget.initialYear != widget.initialYear;
    final bool dataChanged = oldWidget.heatmapData != widget.heatmapData;

    if (yearChanged) {
      _selectedYear = widget.initialYear;
    }

    if (yearChanged || dataChanged) {
      _recomputeYearData();
      if (yearChanged && widget.autoScrollToCurrentMonth) {
        _scheduleAutoScrollIfCurrentYear();
      }
    }
  }

  void _recomputeYearData() {
    final String yearPrefix = '$_selectedYear-';
    final Map<String, double> yearCalories = {};
    int activeDays = 0;
    double totalCal = 0;

    widget.heatmapData.forEach((key, stats) {
      if (key.startsWith(yearPrefix)) {
        final double cal = stats.calories;
        if (cal > 0) {
          yearCalories[key] = cal;
          activeDays++;
          totalCal += cal;
        }
      }
    });

    _caloriesByDateKey = yearCalories;
    _activeDays = activeDays;
    _totalCaloriesYear = totalCal;
    _avgCaloriesDay = activeDays > 0 ? (totalCal / activeDays).round() : 0;
  }

  void _scheduleAutoScrollIfCurrentYear() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final now = DateTime.now();
      if (_selectedYear == now.year) {
        scrollToMonth(now.month);
      }
    });
  }

  void scrollToMonth(int month) {
    assert(month >= 1 && month <= 12);
    final context = _monthKeys[month]?.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        alignment: 0.05,
      );
    }
  }

  void _changeYear(int delta) {
    setState(() {
      _selectedYear += delta;
      _recomputeYearData();
    });
    widget.onYearChanged?.call(_selectedYear);

    if (widget.autoScrollToCurrentMonth) {
      _scheduleAutoScrollIfCurrentYear();
    }
  }

  Color _getColor(double calories, CalorieBarColors colors) {
    if (calories <= 0) return colors.empty;

    if (calories <= _neutralMax) {
      final double alpha = (calories / _neutralMax).clamp(0.2, 1.0);
      return colors.neutral.withValues(alpha: alpha);
    }
    if (calories <= _transitionMax) {
      final double progress = (calories - _neutralMax) / (_transitionMax - _neutralMax);
      return colors.transition.withValues(alpha: (0.6 + progress * 0.4).clamp(0.6, 1.0));
    }
    if (calories <= _optimalMax) {
      final double progress = (calories - _transitionMax) / (_optimalMax - _transitionMax);
      return colors.optimal.withValues(alpha: (0.4 + progress * 0.6).clamp(0.4, 1.0));
    }

    final double progress = ((calories - _optimalMax) / 1000).clamp(0.0, 1.0);
    return colors.over.withValues(alpha: (0.6 + progress * 0.4).clamp(0.6, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heatmapColors = context.heatmapColors;
    final now = DateTime.now();
    final bool isCurrentYear = _selectedYear == now.year;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(theme, now, isCurrentYear),
          const SizedBox(height: 2),
          Text(
            'Total: ${_totalCaloriesYear.round()} kcal · Daily Avg: $_avgCaloriesDay kcal/day',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          _buildMonthsGrid(now, heatmapColors),
          const SizedBox(height: 16),
          Divider(
            height: 1,
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 12),
          _buildLegend(theme, heatmapColors),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, DateTime now, bool isCurrentYear) {
    return Row(
      children: [
        Icon(
          Icons.calendar_month_rounded,
          color: theme.colorScheme.primary,
          size: 22,
        ),
        const SizedBox(width: 8),
        Text(
          '$_selectedYear',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '$_activeDays active days',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        const Spacer(),
        if (isCurrentYear)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: TextButton.icon(
              onPressed: () => scrollToMonth(now.month),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.my_location_rounded, size: 14),
              label: const Text('Current Month', style: TextStyle(fontSize: 11)),
            ),
          ),
        IconButton(
          onPressed: () => _changeYear(-1),
          icon: const Icon(Icons.chevron_left_rounded),
          tooltip: 'Previous Year',
          visualDensity: VisualDensity.compact,
        ),
        IconButton(
          onPressed: () => _changeYear(1),
          icon: const Icon(Icons.chevron_right_rounded),
          tooltip: 'Next Year',
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }

  Widget _buildMonthsGrid(DateTime now, CalorieBarColors heatmapColors) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final int crossAxisCount;
        final double childAspectRatio;

        if (constraints.maxWidth > 700) {
          crossAxisCount = 3;
          childAspectRatio = 0.9;
        } else if (constraints.maxWidth > 420) {
          crossAxisCount = 2;
          childAspectRatio = 0.9;
        } else {
          crossAxisCount = 1;
          childAspectRatio = 1.05;
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 14,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: 12,
          itemBuilder: (context, monthIndex) {
            final int monthNumber = monthIndex + 1;
            return RepaintBoundary(
              key: _monthKeys[monthNumber],
              child: _MonthGridCard(
                year: _selectedYear,
                month: monthNumber,
                monthName: _monthNames[monthIndex],
                now: now,
                heatmapColors: heatmapColors,
                caloriesByDateKey: _caloriesByDateKey,
                getColor: _getColor,
                onDateSelected: widget.onDateSelected,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLegend(ThemeData theme, CalorieBarColors colors) {
    final legendItems = [
      (label: '0', color: colors.empty, isBordered: true),
      (label: '≤1.5k', color: colors.neutral, isBordered: false),
      (label: '1.5–1.7k', color: colors.transition, isBordered: false),
      (label: '1.7–2.5k', color: colors.optimal, isBordered: false),
      (label: '>2.5k', color: colors.over, isBordered: false),
    ];

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: legendItems.map((item) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: item.color,
                borderRadius: BorderRadius.circular(3),
                border: item.isBordered
                    ? Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                  width: 0.8,
                )
                    : null,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              item.label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}

class _MonthGridCard extends StatelessWidget {
  static const List<String> _weekDaysShort = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  final int year;
  final int month;
  final String monthName;
  final DateTime now;
  final CalorieBarColors heatmapColors;
  final Map<String, double> caloriesByDateKey;
  final Color Function(double calories, CalorieBarColors colors) getColor;
  final ValueChanged<DateTime>? onDateSelected;

  const _MonthGridCard({
    required this.year,
    required this.month,
    required this.monthName,
    required this.now,
    required this.heatmapColors,
    required this.caloriesByDateKey,
    required this.getColor,
    required this.onDateSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final int daysInMonth = DateTime(year, month + 1, 0).day;
    final int leadingEmptyCells = DateTime(year, month, 1).weekday - 1;
    const int rowCount = 6;

    final List<Widget> gridRows = List.generate(rowCount, (rowIndex) {
      final List<Widget> rowCells = List.generate(7, (colIndex) {
        final int slotIndex = rowIndex * 7 + colIndex;
        final int dayNumber = slotIndex - leadingEmptyCells + 1;

        if (dayNumber < 1 || dayNumber > daysInMonth) {
          return const Expanded(child: SizedBox.shrink());
        }

        final DateTime date = DateTime(year, month, dayNumber);
        final String dateKey = DateTimeHelper.toHeatmapKey(date);
        final double calories = caloriesByDateKey[dateKey] ?? 0.0;
        final Color cellColor = getColor(calories, heatmapColors);
        final bool isToday = DateTimeHelper.isSameDate(date, now);

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.all(1.5),
            child: _YearHeatmapCell(
              date: date,
              dayNumber: dayNumber,
              calories: calories,
              color: cellColor,
              emptyColor: heatmapColors.empty,
              isToday: isToday,
              onTap: onDateSelected != null ? () => onDateSelected!(date) : null,
            ),
          ),
        );
      });

      return Expanded(
        child: Row(children: rowCells),
      );
    });

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            monthName,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: _weekDaysShort.map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Column(children: gridRows),
          ),
        ],
      ),
    );
  }
}

class _YearHeatmapCell extends StatelessWidget {
  final DateTime date;
  final int dayNumber;
  final double calories;
  final Color color;
  final Color emptyColor;
  final bool isToday;
  final VoidCallback? onTap;

  const _YearHeatmapCell({
    required this.date,
    required this.dayNumber,
    required this.calories,
    required this.color,
    required this.emptyColor,
    required this.isToday,
    required this.onTap,
  });

  Color _getContrastTextColor(BuildContext context) {
    if (color == emptyColor || color.a < 0.15) {
      return Theme.of(context).colorScheme.onSurfaceVariant;
    }
    return color.computeLuminance() > 0.45 ? Colors.black87 : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color textColor = _getContrastTextColor(context);

    final String summary = calories > 0
        ? '${date.day}/${date.month}/${date.year} · ${calories.round()} kcal'
        : '${date.day}/${date.month}/${date.year} · No entries';

    return Tooltip(
      message: summary,
      waitDuration: const Duration(milliseconds: 150),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: BorderSide(
            color: isToday
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant.withValues(alpha: 0.2),
            width: isToday ? 1.2 : 0.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Text(
              '$dayNumber',
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}