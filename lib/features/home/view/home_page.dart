import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/helpers/date_time_helper.dart';
import '../../../core/helpers/platform_helper.dart';
import '../../user_history/viewmodel/user_history_view_model.dart';
import '../viewmodel/home_view_model.dart';
import 'add_edit_dialog.dart';
import 'layouts/desktop_home_layout.dart';
import 'layouts/mobile_home_layout.dart';

class HomePanel extends ConsumerWidget {
  final DateTime pageDateTime;
  final bool isOldPage;

  const HomePanel({
    super.key,
    required this.pageDateTime,
    this.isOldPage = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final key = (
      dateKey: DateTimeHelper.toIsoDateString(pageDateTime),
      isOldPage: isOldPage,
    );
    final vm = ref.watch(calorieCounterViewModelProvider(key));
    final historyVm = ref.watch(calorieHistoryViewModelProvider(pageDateTime.year));
    final isWide = PlatformHelper.isWideLayout(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([vm, historyVm]),
          builder: (context, _) {
            final heatmapData = historyVm.heatmap;
            return isWide
                ? DesktopHomeLayout(
                    vm: vm,
                    heatmapData: heatmapData,
                  )
                : MobileHomeLayout(
                    vm: vm,
                    heatmapData: heatmapData,
                  );
          },
        ),
      ),
      floatingActionButton: isWide
          ? null
          : FloatingActionButton(
              onPressed: () {
                DietFoodDialog.add(
                  context,
                  (id, name, cal, measurementValue, measurementType, price, currency, description) =>
                      vm.addFood(
                    id,
                    name,
                    cal,
                    measurementValue,
                    measurementType,
                    price,
                    currency,
                    description: description,
                  ),
                );
              },
              tooltip: 'Add food item',
              child: const Icon(Icons.add_rounded),
            ),
    );
  }
}
