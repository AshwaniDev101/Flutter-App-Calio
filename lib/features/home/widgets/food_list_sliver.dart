import 'package:flutter/material.dart';
import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../core/theme/dynamic_palette_colors.dart';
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
    final theme = Theme.of(context);

    return StreamBuilder<List<FoodItemDisplay>>(
      stream: viewModel.watchMergedFoodList,
      builder: (context, snapshot) {
        final foods = snapshot.data ?? [];
        final query = viewModel.searchQuery.toLowerCase().trim();

        final filteredFoods = foods.where((f) {
          if (query.isEmpty) return true;
          return f.name.toLowerCase().contains(query);
        }).toList();

        if (filteredFoods.isEmpty) {
          return SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 24),
              padding: const EdgeInsets.all(24),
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
                  Icon(
                    Icons.restaurant_rounded,
                    size: 40,
                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    query.isEmpty ? 'No food items in library' : 'No matching food items found',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    query.isEmpty
                        ? 'Tap "+ New" above to start adding food items.'
                        : 'Try searching for something else or tap "+ New" to add it.',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        filteredFoods.sort((a, b) {
          final cmp = switch (viewModel.sortField) {
            SortField.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            SortField.calories => a.calories.compareTo(b.calories),
            SortField.consumed => a.count.compareTo(b.count),
            SortField.calDensity => (a.weight > 0 ? a.calories / a.weight : 0)
                .compareTo(b.weight > 0 ? b.calories / b.weight : 0),
          };
          return viewModel.isAscending ? cmp : -cmp;
        });

        return SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final food = filteredFoods[index];
            final barColor = context.dynamicPaletteColors.colorAtIndex(index);

            return _FoodCard(
              key: ValueKey(food.id),
              food: food,
              barColor: barColor,
              onQuantityChange: viewModel.onQuantityChange,
              onEdit: () => DietFoodDialog.edit(
                context,
                food.id,
                food.name,
                food.calories,
                food.weight,
                (id, name, cal, weight) => viewModel.editFood(id, name, cal, weight),
              ),
              onDelete: () => viewModel.deleteFood(food.id),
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
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _FoodCard({
    super.key,
    required this.food,
    required this.barColor,
    required this.onQuantityChange,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDeleted = food.name == 'Deleted';
    final theme = Theme.of(context);
    final showMultiplier = food.count > 1;

    final calSubTitle = showMultiplier
        ? '${trimTrailingZero(food.calories)} kcal x${trimTrailingZero(food.count)} = ${trimTrailingZero(food.calories * food.count)} kcal'
        : '${trimTrailingZero(food.calories)} kcal';

    return GestureDetector(
      onSecondaryTapDown: (details) => EditDeleteOptionMenuWidget.show(
        context: context,
        globalPosition: details.globalPosition,
        onEdit: onEdit,
        onDelete: onDelete,
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
          boxShadow: [
            BoxShadow(
              offset: const Offset(0, 1),
              blurRadius: 4,
              color: Colors.black.withValues(alpha: 0.03),
            )
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 5,
                color: barColor,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: food.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                decoration: isDeleted ? TextDecoration.lineThrough : null,
                                color: isDeleted ? theme.colorScheme.error : theme.colorScheme.onSurface,
                              ),
                            ),
                            if (food.weight > 0)
                              TextSpan(
                                text: ' (${trimTrailingZero(food.weight)}g)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  decoration: isDeleted ? TextDecoration.lineThrough : null,
                                  color: isDeleted
                                      ? theme.colorScheme.error.withValues(alpha: 0.6)
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        calSubTitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
              ),
              FoodQuantitySelector(
                initialValue: food.count,
                onChanged: (oldValue, newValue) => onQuantityChange(oldValue, newValue, food),
              ),
              const SizedBox(width: 2),
              EditDeleteOptionMenuWidget(
                onEdit: onEdit,
                onDelete: onDelete,
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
