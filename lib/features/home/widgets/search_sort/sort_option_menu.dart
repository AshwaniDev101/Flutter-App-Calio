import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../shared/menus/adaptive_menu_button.dart';
import '../../viewmodel/home_view_model.dart';

class SortOptionMenu extends StatelessWidget {
  final CalorieCounterViewModel viewModel;
  final IconData icon;
  final String tooltip;

  const SortOptionMenu({
    super.key,
    required this.viewModel,
    this.icon = CupertinoIcons.sort_down,
    this.tooltip = 'Sort options',
  });

  Widget _buildDirectionToggle(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isAscending = viewModel.isAscending;
    final isName = viewModel.sortField == SortField.name;

    final label = isName
        ? (isAscending ? 'A → Z' : 'Z → A')
        : (isAscending ? 'Low → High' : 'High → Low');

    final iconData = isAscending
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;

    return InkWell(
      onTap: () => viewModel.toggleSortDirection(),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colorScheme.primary.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(iconData, size: 14, color: colorScheme.primary),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final currentField = viewModel.sortField;

        return AdaptiveMenuButton<SortField>(
          icon: icon,
          tooltip: tooltip,
          sheetTitle: 'Sort',
          listenable: viewModel,
          headerActionBuilder: (context) => _buildDirectionToggle(context),
          sectionsBuilder: () => [
            MenuSectionSpec<SortField>(
              items: SortField.values.map((field) {
                return MenuItemSpec<SortField>(
                  value: field,
                  label: field.label,
                  icon: field.icon,
                  isSelected: field == currentField,
                  onTap: () => viewModel.updateSortField = field,
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }
}
