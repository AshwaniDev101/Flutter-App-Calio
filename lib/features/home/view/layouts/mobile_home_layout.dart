import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/helpers/date_navigation_helper.dart';
import '../../../../core/models/food_stats.dart';
import '../../../../shared/heatmaps/mini_heatmap_widget.dart';
import '../../../user_history/viewmodel/user_history_view_model.dart';
import '../../viewmodel/home_view_model.dart';
import '../../widgets/food_list/food_list_sliver.dart';
import '../../widgets/header/calorie_counter_sliver_app_bar.dart';
import '../../widgets/header/top_progress_sliver.dart';
import '../../widgets/search_sort/active_sort_bar_sliver.dart';
import '../../widgets/search_sort/search_bar_sliver.dart';

class MobileHomeLayout extends StatelessWidget {
  final CalorieCounterViewModel vm;
  final Map<String, FoodStats> heatmapData;

  const MobileHomeLayout({
    super.key,
    required this.vm,
    required this.heatmapData,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        CalorieCounterSliverAppBar(viewModel: vm),
        TopProgressSliver(viewModel: vm),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 8.0,
              horizontal: 12.0,
            ),
            // child: CompactMonthHeatmap(
            //   currentDateTime: vm.pageDateTime,
            //   heatmapData: heatmapData,
            //   onDateSelected: vm.updatePageDateTime,
            // ),
            child: MiniHeatmapWidget(
              currentDateTime: vm.pageDateTime,
              heatmapData: heatmapData,
              onDateSelected: (date) => navigateToDateLog(context, date),
            ),
          ),
        ),
        MySearchBarSliver(viewModel: vm),
        ActiveSortBarSliver(viewModel: vm),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          sliver: FoodListSliver(
            viewModel: vm,
            historyViewModel: context.read<CalorieHistoryViewModel>(),
          ),
        ),
        SliverPadding(padding: EdgeInsets.only(bottom: 112 + bottomInset)),
      ],
    );
  }
}
