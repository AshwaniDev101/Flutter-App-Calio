import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/helpers/progress_visuals_helper.dart';
import '../../../../shared/widgets/month_heatmap_widget.dart';
import '../../../settings/view/settings_page.dart';
import '../../../user_history/view/calorie_history_page.dart';
import '../../../user_history/viewmodel/user_history_view_model.dart';
import '../../models/food_stats.dart';
import '../../viewmodel/home_view_model.dart';
import '../../widgets/calorie_appbar_title.dart';
import '../../widgets/calorie_bar/calorie_bar_rounded.dart';
import '../../widgets/calorie_bar/calorie_config.dart';
import '../../widgets/food_list_sliver.dart';
import '../../widgets/search_bar_sliver.dart';

class DesktopHomeLayout extends StatelessWidget {
  final CalorieCounterViewModel vm;
  final Map<String, FoodStats> heatmapData;

  const DesktopHomeLayout({
    super.key,
    required this.vm,
    required this.heatmapData,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              _buildHeader(context, theme),
              const SizedBox(height: 16),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 440,
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          children: [
                            _buildProgressCard(context, theme),
                            const SizedBox(height: 16),
                            MonthHeatmapWidget(
                              currentDateTime: vm.pageDateTime,
                              heatmapData: heatmapData,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 0, width: 20),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: CustomScrollView(
                          physics: const BouncingScrollPhysics(),
                          slivers: [
                            MySearchBarSliver(viewModel: vm),
                            const SliverPadding(padding: EdgeInsets.only(top: 8)),
                            FoodListSliver(
                              viewModel: vm,
                              historyViewModel: context.read<CalorieHistoryViewModel>(),
                            ),
                            const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          CalorieAppBarTitle(
            date: vm.pageDateTime,
            onDateSelected: vm.updatePageDateTime,
          ),
          if (!vm.isOldPage)
            Row(
              children: [
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChangeNotifierProvider(
                          create: (_) => CalorieHistoryViewModel(pageDateTime: vm.pageDateTime),
                          child: const CalorieHistoryPage(),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: const Text('Calorie History'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  icon: const Icon(Icons.settings_outlined, size: 20),
                  tooltip: 'Settings',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsPage()),
                    );
                  },
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildProgressCard(BuildContext context, ThemeData theme) {
    return StreamBuilder<FoodStats?>(
      stream: vm.watchCurrentDayDashboardFoodStats,
      builder: (context, snapshot) {
        final foodStats = snapshot.data ?? const FoodStats.empty();
        final currentCal = foodStats.calories;
        final config = CalorieConfig();
        final statusColor = config.colorForValue(currentCal);

        final targetCal = config.tick3; // 2500 kcal target
        final remainingCal = (targetCal - currentCal).clamp(0.0, 9999.0);

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Today's Overview",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${((currentCal / targetCal) * 100).clamp(0, 999).toStringAsFixed(0)}% Target',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              CalorieSemicircleProgressBarWidget(
                current: currentCal,
                size: 240,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _MetricPill(
                    label: 'Consumed',
                    value: '${trimTrailingZero(currentCal)} kcal',
                    color: statusColor,
                    theme: theme,
                  ),
                  _MetricPill(
                    label: 'Target',
                    value: '${trimTrailingZero(targetCal)} kcal',
                    color: theme.colorScheme.onSurfaceVariant,
                    theme: theme,
                  ),
                  _MetricPill(
                    label: 'Remaining',
                    value: '${trimTrailingZero(remainingCal)} kcal',
                    color: remainingCal > 0 ? Colors.green : Colors.orange,
                    theme: theme,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetricPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final ThemeData theme;

  const _MetricPill({
    required this.label,
    required this.value,
    required this.color,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
