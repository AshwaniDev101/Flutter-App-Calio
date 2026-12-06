import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/helpers/progress_visuals_helper.dart';
import '../../../../shared/widgets/compact_heatmap_widget.dart';
import '../../../../shared/widgets/large_month_heatmap_widget.dart';
import '../../../../shared/widgets/month_heatmap_widget.dart';
import '../../../settings/view/settings_page.dart';
import '../../../user_history/view/calorie_history_page.dart';
import '../../../user_history/viewmodel/user_history_view_model.dart';
import '../../models/food_stats.dart';
import '../../view/add_edit_dialog.dart';
import '../../viewmodel/home_view_model.dart';
import '../../widgets/active_sort_bar_sliver.dart';
import '../../widgets/calorie_appbar_title.dart';
import '../../widgets/calorie_bar/calorie_bar_rounded.dart';
import '../../widgets/calorie_bar/calorie_config.dart';
import '../../widgets/food_list_sliver.dart';
import '../../widgets/search_bar_sliver.dart';
import 'layout_config.dart';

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

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: HomeLayoutConfig.maxDesktopContentWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompactDesktop = HomeLayoutConfig.isCompactDesktopWidth(constraints.maxWidth);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildTopBar(context, theme),
                      const SizedBox(height: 20),
                      Expanded(
                        child: isCompactDesktop
                            ? _buildCompactStackedBody(context, theme)
                            : _buildWideSplitBody(context, theme),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWideSplitBody(BuildContext context, ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: HomeLayoutConfig.desktopLeftPaneWidth,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              children: [
                _buildCalorieSummaryCard(context, theme),
                const SizedBox(height: 16),
                _buildHeatmapSection(theme, isCompact: false),
              ],
            ),
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: _buildFoodLogPane(context, theme),
        ),
      ],
    );
  }

  Widget _buildCompactStackedBody(BuildContext context, ThemeData theme) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          _buildCalorieSummaryCard(context, theme),
          const SizedBox(height: 16),
          _buildHeatmapSection(theme, isCompact: true),
          const SizedBox(height: 20),
          SizedBox(
            height: HomeLayoutConfig.compactFoodLogPaneHeight,
            child: _buildFoodLogPane(context, theme),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, ThemeData theme) {
    return Row(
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
                        create: (_) => CalorieHistoryViewModel(
                          pageDateTime: vm.pageDateTime,
                        ),
                        child: const CalorieHistoryPage(),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: const Text('History'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                icon: const Icon(Icons.settings_rounded, size: 20),
                tooltip: 'Settings',
                style: IconButton.styleFrom(
                  minimumSize: const Size(42, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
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
    );
  }

  Widget _buildCalorieSummaryCard(BuildContext context, ThemeData theme) {
    return StreamBuilder<FoodStats?>(
      stream: vm.watchCurrentDayDashboardFoodStats,
      builder: (context, snapshot) {
        final foodStats = snapshot.data ?? const FoodStats.empty();
        final currentCal = foodStats.calories;
        final config = CalorieConfig();
        final statusColor = config.colorForValue(currentCal);
        final targetCal = config.tick3; // 2500 kcal target
        final remainingCal = (targetCal - currentCal).clamp(0.0, 9999.0);
        final progressPercent =
        targetCal > 0 ? ((currentCal / targetCal) * 100).clamp(0, 999) : 0;

        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(HomeLayoutConfig.cardBorderRadius),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Daily Intake',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${progressPercent.toStringAsFixed(0)}%',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              CalorieSemicircleProgressBarWidget(
                current: currentCal,
                size: HomeLayoutConfig.desktopCalorieDialSize,
                isWideLayout: true,
              ),
              const SizedBox(height: 12),
              Text(
                remainingCal > 0
                    ? '${trimTrailingZero(currentCal)} / ${trimTrailingZero(targetCal)} kcal · ${trimTrailingZero(remainingCal)} kcal left'
                    : '${trimTrailingZero(currentCal)} / ${trimTrailingZero(targetCal)} kcal · Target reached',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeatmapSection(ThemeData theme, {bool isCompact = false}) {


    // return MonthHeatmapWidget(
    //   currentDateTime: vm.pageDateTime,
    //   heatmapData: heatmapData,
    // );
    if (isCompact) {

      return CompactMonthHeatmap(
        currentDateTime: vm.pageDateTime,
        heatmapData: heatmapData,
        onDateSelected: vm.updatePageDateTime,
      );
      // return MonthHeatmapWidget(
      //   currentDateTime: vm.pageDateTime,
      //   heatmapData: heatmapData,
      // );
    }

    return CompactMonthHeatmap(
      currentDateTime: vm.pageDateTime,
      heatmapData: heatmapData,
      onDateSelected: vm.updatePageDateTime,
    );
    return LargeMonthHeatmapWidget(
      currentDateTime: vm.pageDateTime,
      heatmapData: heatmapData,
      onDateSelected: vm.updatePageDateTime,
    );


  }

  Widget _buildFoodLogPane(BuildContext context, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(HomeLayoutConfig.cardBorderRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Food List',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    MySearchBarSliver(viewModel: vm),
                    ActiveSortBarSliver(viewModel: vm),
                    const SliverPadding(padding: EdgeInsets.only(top: 4)),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: FoodListSliver(
                        viewModel: vm,
                        historyViewModel: context.read<CalorieHistoryViewModel>(),
                      ),
                    ),
                    const SliverPadding(padding: EdgeInsets.only(bottom: 96)),
                  ],
                ),
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: FloatingActionButton(
                    heroTag: 'desktop_add_food_fab',
                    onPressed: () {
                      DietFoodDialog.add(
                        context,
                        (id, name, cal, weight) => vm.addFood(id, name, cal, weight),
                      );
                    },
                    tooltip: 'Add food item',
                    child: const Icon(Icons.add_rounded),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
