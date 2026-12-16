import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/helpers/platform_helper.dart';
import '../../../core/models/food_stats.dart';
import '../../user_history/viewmodel/user_history_view_model.dart';
import '../viewmodel/home_view_model.dart';
import 'add_edit_dialog.dart';
import 'layouts/desktop_home_layout.dart';
import 'layouts/mobile_home_layout.dart';

class HomePanel extends StatelessWidget {
  final DateTime pageDateTime;
  final bool isOldPage;

  const HomePanel({
    super.key,
    required this.pageDateTime,
    this.isOldPage = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CalorieCounterViewModel(
        pageDateTime: pageDateTime,
        isOldPage: isOldPage,
      ),
      child: const _CalorieCounterPageBody(),
    );
  }
}

class _CalorieCounterPageBody extends StatelessWidget {
  const _CalorieCounterPageBody();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.read<CalorieCounterViewModel>();
    context.select<CalorieCounterViewModel, (DateTime, bool)>(
      (model) => (model.pageDateTime, model.isOldPage),
    );

    final heatmapData = context.select<CalorieHistoryViewModel, Map<String, FoodStats>>(
      (historyVm) => historyVm.heatmap,
    );

    final isWide = PlatformHelper.isWideLayout(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: isWide
            ? DesktopHomeLayout(
                vm: vm,
                heatmapData: heatmapData,
              )
            : MobileHomeLayout(
                vm: vm,
                heatmapData: heatmapData,
              ),
      ),
      floatingActionButton: isWide
          ? null
          : FloatingActionButton(
              onPressed: () {
                DietFoodDialog.add(
                  context,
                  (id, name, cal, measurementValue, measurementType, price, currency, description) =>
                      vm.addFood(id, name, cal, measurementValue, measurementType, price, currency, description: description),
                );
              },
              tooltip: 'Add food item',
              child: const Icon(Icons.add_rounded),
            ),
    );
  }
}
