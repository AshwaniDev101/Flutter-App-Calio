import 'package:flutter/material.dart';

class AppBottomSheet {
  AppBottomSheet._();

  /// Standardized Material 3 bottom sheet for mobile views across Calio.
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget Function(BuildContext context, StateSetter setModalState) builder,
    double? heightFactor,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext bottomSheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final mediaQuery = MediaQuery.of(bottomSheetContext);
            final keyboardHeight = mediaQuery.viewInsets.bottom;
            final screenHeight = mediaQuery.size.height;

            Widget content = builder(context, setModalState);

            if (heightFactor != null) {
              final targetHeight = screenHeight * heightFactor;

              // Safely prevent overflow if the keyboard pushes the modal off the top of the screen
              final maxAvailableHeight = screenHeight - keyboardHeight - mediaQuery.padding.top - kToolbarHeight;
              final finalHeight = targetHeight > maxAvailableHeight ? maxAvailableHeight : targetHeight;

              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(bottom: keyboardHeight),
                  child: SizedBox(
                    height: finalHeight,
                    child: content,
                  ),
                ),
              );
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(bottom: keyboardHeight),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: content,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Standardized single title header for bottom sheets and popup menus across Calio.
class AppBottomSheetHeader extends StatelessWidget {
  final String title;
  final Widget? action;

  const AppBottomSheetHeader({
    super.key,
    required this.title,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final headerAction = action;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20.0, 16.0, 16.0, 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          if (headerAction != null) ...[headerAction],
        ],
      ),
    );
  }
}

/// Reusable styled list tile for popup menus and bottom sheets.
class AppMenuTile extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Widget? leading;
  final bool isSelected;
  final VoidCallback onTap;

  const AppMenuTile({
    super.key,
    required this.label,
    this.icon,
    this.leading,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final leadingWidget = leading ??
        (icon != null
            ? Icon(
                icon,
                color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                size: 20,
              )
            : null);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 2.0),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        tileColor: isSelected
            ? colorScheme.primaryContainer.withValues(alpha: 0.4)
            : Colors.transparent,
        leading: leadingWidget,
        title: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? colorScheme.primary : colorScheme.onSurface,
              ),
        ),
        trailing: isSelected
            ? Icon(Icons.check_rounded, size: 20, color: colorScheme.primary)
            : null,
        onTap: onTap,
      ),
    );
  }
}
