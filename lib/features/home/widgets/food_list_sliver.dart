import 'package:flutter/material.dart';
import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/menus/edit_delete_option_menu.dart';
import '../../../shared/widgets/food_quantity_selector.dart';
import '../../user_history/viewmodel/user_history_view_model.dart';
import '../view/add_edit_dialog.dart';
import '../viewmodel/home_view_model.dart';
import '../viewmodel/food_manager.dart';

class FoodListSliver extends StatelessWidget {
  final CalorieCounterViewModel viewModel;
  final CalorieHistoryViewModel historyViewModel;

  const FoodListSliver({required this.viewModel, super.key, required this.historyViewModel});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FoodItemDisplay>>(
      stream: viewModel.watchMergedFoodList,
      builder: (context, snapshot) {
        final foods = snapshot.data ?? [];

        if (foods.isEmpty) {
          return const SliverToBoxAdapter(
            child: Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No foods added yet.'))),
          );
        }

        final query = viewModel.searchQuery.toLowerCase();
        final filteredFoods = foods.where((f) => f.name.toLowerCase().contains(query)).toList();

        filteredFoods.sort((a, b) {
          return switch (viewModel.sortType) {
            SortType.aToB => a.name.compareTo(b.name),
            SortType.bToA => b.name.compareTo(a.name),
            SortType.calHighToLow => b.calories.compareTo(a.calories),
            SortType.calLowToLHigh => a.calories.compareTo(b.calories),
            SortType.consumed => b.count.compareTo(a.count),
          };
        });

        if (filteredFoods.isEmpty) {
          return const SliverToBoxAdapter(
            child: Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No foods found.'))),
          );
        }

        return SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final food = filteredFoods[index];
            final barColor = AppColors.colorPalette[index % AppColors.colorPalette.length];

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
              child: _FoodCard(
                key: ValueKey(food.id),
                food: food,
                barColor: barColor,
                onQuantityChange: viewModel.onQuantityChange,
                editDeleteOptionMenu: EditDeleteOptionMenuWidget(
                  onEdit: () => DietFoodDialog.edit(
                    context,
                    food.id,
                    food.name,
                    food.calories,
                    food.weight,
                    (id, name, cal, weight) => viewModel.editFood(id, name, cal, weight),
                  ),
                  onDelete: () => viewModel.deleteFood(food.id),
                ),
              ),
            );
          }, childCount: filteredFoods.length),
        );
      },
    );
  }
}

class _FoodCard extends StatelessWidget {
  final FoodItemDisplay food;
  final Color barColor;
  final Function(double oldValue, double newValue, FoodItemDisplay item) onQuantityChange;
  final EditDeleteOptionMenuWidget editDeleteOptionMenu;

  const _FoodCard({
    super.key,
    required this.food,
    required this.barColor,
    required this.onQuantityChange,
    required this.editDeleteOptionMenu,
  });

  @override
  Widget build(BuildContext context) {
    final isDeleted = food.name == 'Deleted';
    final theme = Theme.of(context);

    final weightStr = food.weight > 0 ? '  |  ${trimTrailingZero(food.weight)}g' : '';
    final totalCalStr = food.count > 1 ? '  |  total ${trimTrailingZero(food.calories * food.count)} kcal' : '';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 0),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(offset: const Offset(0, 1), blurRadius: 3, color: barColor.withValues(alpha: 0.2))],
      ),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 60,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12)),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          food.name,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            decoration: isDeleted ? TextDecoration.lineThrough : null,
                            color: isDeleted ? theme.colorScheme.error : theme.colorScheme.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${trimTrailingZero(food.calories)} kcal$weightStr$totalCalStr',
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          FoodQuantitySelector(
            initialValue: food.count,
            onChanged:
                (oldValue, newValue) => onQuantityChange(oldValue, newValue, food),
          ),
          const SizedBox(width: 4),
          editDeleteOptionMenu,
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
