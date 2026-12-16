import 'package:flutter/material.dart';

import '../../../../core/helpers/progress_visuals_helper.dart';
import '../../../../database/shared_preference/food_input_preferences.dart';
import '../../../../shared/menus/edit_delete_option_menu.dart';
import '../../models/food_item_display.dart';
import 'food_quantity_selector.dart';

class FoodCard extends StatelessWidget {
  static final _newlineRegex = RegExp(r'[\r\n]+');

  final FoodItemDisplay food;
  final Function(double oldValue, double newValue, FoodItemDisplay item) onQuantityChange;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  const FoodCard({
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
