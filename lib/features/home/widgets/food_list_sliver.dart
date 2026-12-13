import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../database/shared_preference/food_input_preferences.dart';
import '../../../shared/menus/edit_delete_option_menu.dart';
import '../../../shared/widgets/food_quantity_selector.dart';
import '../../user_history/viewmodel/user_history_view_model.dart';
import '../view/add_edit_dialog.dart';
import '../viewmodel/home_view_model.dart';
import '../viewmodel/food_manager.dart';

class FoodListSliver extends StatefulWidget {
  final CalorieCounterViewModel viewModel;
  final CalorieHistoryViewModel historyViewModel;

  const FoodListSliver({
    required this.viewModel,
    super.key,
    required this.historyViewModel,
  });

  @override
  State<FoodListSliver> createState() => _FoodListSliverState();
}

class _FoodListSliverState extends State<FoodListSliver> with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  DateTime? _lastDateTime;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, -0.03), // Subtle bob down from slightly above
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutCubic,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutCubic,
      ),
    );

    _lastDateTime = widget.viewModel.pageDateTime;
    _animController.value = 1.0;
  }

  @override
  void didUpdateWidget(covariant FoodListSliver oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel.pageDateTime != _lastDateTime) {
      _lastDateTime = widget.viewModel.pageDateTime;
      _animController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<List<FoodItemDisplay>>(
      stream: widget.viewModel.watchMergedFoodList,
      builder: (context, snapshot) {
        final foods = snapshot.data ?? const [];

        return ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final filteredFoods = widget.viewModel.getFilteredAndSortedFoods(foods);
            final isQueryEmpty = widget.viewModel.searchQuery.trim().isEmpty;

            final Widget contentSliver;

            if (filteredFoods.isEmpty) {
              contentSliver = SliverToBoxAdapter(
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
                        isQueryEmpty ? 'No food items in library' : 'No matching food items found',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isQueryEmpty
                            ? 'Tap "+" below to start adding food items.'
                            : 'Try searching for something else or tap "+" below to add it.',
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
            } else {
              contentSliver = SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final food = filteredFoods[index];
                  final canDelete = widget.viewModel.canDeleteItem(food);

                  return _FoodCard(
                    key: ValueKey(food.id),
                    food: food,
                    onQuantityChange: widget.viewModel.onQuantityChange,
                    onEdit: () => DietFoodDialog.edit(
                      context,
                      food.id,
                      food.name,
                      food.calories,
                      food.measurementValue,
                      food.measurementType,
                      food.price,
                      food.currency,
                      (id, name, cal, measurementValue, measurementType, price, currency, description) =>
                          widget.viewModel.editFood(
                        food,
                        name,
                        cal,
                        measurementValue,
                        measurementType,
                        price,
                        currency,
                        description: description,
                      ),
                      initialDescription: food.description,
                    ),
                    onDelete: canDelete ? () => widget.viewModel.deleteFood(food) : null,
                  );
                }, childCount: filteredFoods.length),
              );
            }

            return SliverFadeTransition(
              opacity: _fadeAnimation,
              sliver: _SliverSlideTransition(
                position: _slideAnimation,
                child: contentSliver,
              ),
            );
          },
        );
      },
    );
  }
}

class _SliverSlideTransition extends SingleChildRenderObjectWidget {
  final Animation<Offset> position;

  const _SliverSlideTransition({
    required this.position,
    required Widget child,
  }) : super(child: child);

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderSliverSlideTransition(position: position);
  }

  @override
  void updateRenderObject(BuildContext context, _RenderSliverSlideTransition renderObject) {
    renderObject.position = position;
  }
}

class _RenderSliverSlideTransition extends RenderProxySliver {
  Animation<Offset> _position;

  _RenderSliverSlideTransition({required Animation<Offset> position}) : _position = position;

  set position(Animation<Offset> value) {
    if (_position == value) return;
    if (attached) {
      _position.removeListener(markNeedsPaint);
    }
    _position = value;
    if (attached) {
      _position.addListener(markNeedsPaint);
    }
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _position.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    final animOffset = _position.value;
    if (animOffset == Offset.zero) {
      context.paintChild(child!, offset);
      return;
    }
    final dx = animOffset.dx * constraints.crossAxisExtent;
    final dy = animOffset.dy * constraints.viewportMainAxisExtent;
    context.paintChild(child!, offset + Offset(dx, dy));
  }
}

class _FoodCard extends StatelessWidget {
  static final _newlineRegex = RegExp(r'[\r\n]+');

  final FoodItemDisplay food;
  final Function(double oldValue, double newValue, FoodItemDisplay item) onQuantityChange;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  const _FoodCard({
    super.key,
    required this.food,
    required this.onQuantityChange,
    required this.onEdit,
    required this.onDelete,
  });

  List<InlineSpan> _buildEquationSpans({
    required double unitValue,
    required double count,
    required bool showMultiplier,
    required TextStyle baseStyle,
    required TextStyle totalStyle,
    String prefix = '',
    String suffix = '',
  }) {
    final unitStr = '$prefix${trimTrailingZero(unitValue)}$suffix';
    if (!showMultiplier) {
      return [TextSpan(text: unitStr, style: baseStyle)];
    }

    final countStr = trimTrailingZero(count);
    final totalStr = '$prefix${trimTrailingZero(unitValue * count)}$suffix';

    return [
      TextSpan(text: '$unitStr × $countStr = ', style: baseStyle),
      TextSpan(text: totalStr, style: totalStyle),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDeleted = food.name == 'Deleted';
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final showMultiplier = food.count > 1;

    final description = food.description.replaceAll(_newlineRegex, ' ').trim();
    final hasDescription = description.isNotEmpty;

    final hasMeasurement = food.measurementValue > 0;
    final measurementLabel = hasMeasurement
        ? FoodInputPreferences.formatMeasurement(
      trimTrailingZero(food.measurementValue),
      food.measurementType,
    )
        : null;

    final hasCalories = food.calories > 0;
    final hasPrice = food.price > 0;
    final currencySymbol = food.currency.trim().isNotEmpty
        ? food.currency.trim()
        : FoodInputPreferences.defaultCurrencySymbol;

    final mutedStyle = TextStyle(
      fontSize: 12,
      color: isDeleted ? colors.error.withValues(alpha: 0.65) : colors.onSurfaceVariant,
      decoration: isDeleted ? TextDecoration.lineThrough : null,
    );

    final calorieTotalStyle = TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w700,
      color: isDeleted ? colors.error : colors.primary,
      decoration: isDeleted ? TextDecoration.lineThrough : null,
    );

    final priceTotalStyle = TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w700,
      color: isDeleted ? colors.error : colors.tertiary,
      decoration: isDeleted ? TextDecoration.lineThrough : null,
    );

    return GestureDetector(
      onSecondaryTapDown: (details) => EditDeleteOptionMenuWidget.show(
        context: context,
        globalPosition: details.globalPosition,
        onEdit: onEdit,
        onDelete: onDelete,
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title on the left (truncates), weight pinned on the right
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            food.name,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              decoration: isDeleted ? TextDecoration.lineThrough : null,
                              color: isDeleted ? colors.error : colors.onSurface,
                            ),
                          ),
                        ),
                        if (measurementLabel != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDeleted
                                  ? colors.errorContainer.withValues(alpha: 0.4)
                                  : colors.secondaryContainer.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              measurementLabel,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                decoration: isDeleted ? TextDecoration.lineThrough : null,
                                color: isDeleted
                                    ? colors.error
                                    : colors.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),

                    if (hasDescription) ...[
                      const SizedBox(height: 3),
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          decoration: isDeleted ? TextDecoration.lineThrough : null,
                          color: isDeleted
                              ? colors.error.withValues(alpha: 0.6)
                              : colors.onSurfaceVariant.withValues(alpha: 0.78),
                        ),
                      ),
                    ],

                    if (hasCalories) ...[
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          children: _buildEquationSpans(
                            unitValue: food.calories,
                            count: food.count,
                            showMultiplier: showMultiplier,
                            baseStyle: mutedStyle,
                            totalStyle: showMultiplier ? calorieTotalStyle : mutedStyle,
                            suffix: ' kcal',
                          ),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],

                    if (hasPrice) ...[
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(
                          children: _buildEquationSpans(
                            unitValue: food.price,
                            count: food.count,
                            showMultiplier: showMultiplier,
                            baseStyle: mutedStyle,
                            totalStyle: showMultiplier ? priceTotalStyle : mutedStyle,
                            prefix: currencySymbol,
                          ),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FoodQuantitySelector(
                initialValue: food.count,
                onChanged: (oldValue, newValue) => onQuantityChange(oldValue, newValue, food),
              ),
              const SizedBox(width: 2),
              EditDeleteOptionMenuWidget(
                onEdit: onEdit,
                onDelete: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
