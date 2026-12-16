import 'package:flutter/material.dart';

import '../../core/config/menu_anchor_constants.dart';
import '../../core/helpers/platform_helper.dart';
import '../sheets/app_bottom_sheet.dart';

/// Specification for an individual menu item in [AdaptiveMenuButton].
class MenuItemSpec<T> {
  final T value;
  final String label;
  final IconData? icon;
  final Widget? leading;
  final bool isSelected;
  final VoidCallback onTap;

  const MenuItemSpec({
    required this.value,
    required this.label,
    this.icon,
    this.leading,
    this.isSelected = false,
    required this.onTap,
  });
}

/// Specification for a grouped menu section in [AdaptiveMenuButton].
class MenuSectionSpec<T> {
  final String? title;
  final List<MenuItemSpec<T>> items;

  const MenuSectionSpec({
    this.title,
    required this.items,
  });
}

/// An adaptive menu button that displays a desktop [MenuAnchor] popup card
/// on wide layouts and a mobile [AppBottomSheet] on compact screens.
class AdaptiveMenuButton<T> extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final String sheetTitle;
  final Widget? headerAction;
  final WidgetBuilder? headerActionBuilder;
  final List<MenuSectionSpec<T>>? sections;
  final List<MenuSectionSpec<T>> Function()? sectionsBuilder;
  final Listenable? listenable;
  final double desktopWidth;
  final bool closeOnSelect;

  const AdaptiveMenuButton({
    super.key,
    required this.icon,
    this.sections,
    this.sectionsBuilder,
    this.sheetTitle = '',
    this.headerAction,
    this.headerActionBuilder,
    this.listenable,
    this.tooltip = '',
    this.desktopWidth = AppMenuWidths.standard,
    this.closeOnSelect = true,
  });

  @override
  State<AdaptiveMenuButton<T>> createState() => _AdaptiveMenuButtonState<T>();
}

class _AdaptiveMenuButtonState<T> extends State<AdaptiveMenuButton<T>> {
  final MenuController _menuController = MenuController();

  Widget? _buildHeaderAction(BuildContext context) {
    if (widget.headerActionBuilder != null) {
      return widget.headerActionBuilder!(context);
    }
    return widget.headerAction;
  }

  List<MenuSectionSpec<T>> _getSections() {
    if (widget.sectionsBuilder != null) {
      return widget.sectionsBuilder!();
    }
    return widget.sections ?? const [];
  }

  void _showMobileBottomSheet(BuildContext context) {
    AppBottomSheet.show(
      context: context,
      builder: (bottomSheetContext, setModalState) {
        Widget buildContent(BuildContext context) {
          final sections = _getSections();
          final headerAction = _buildHeaderAction(context);

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.sheetTitle.isNotEmpty)
                AppBottomSheetHeader(
                  title: widget.sheetTitle,
                  action: headerAction,
                ),
              for (int i = 0; i < sections.length; i++) ...[
                if (i > 0) const Divider(height: 16, indent: 16, endIndent: 16),
                if (sections[i].title != null)
                  _buildSectionHeader(context, sections[i].title!),
                for (final item in sections[i].items)
                  _buildActionTile(
                    context,
                    item,
                    onSelect: () {
                      if (widget.closeOnSelect) {
                        Navigator.of(bottomSheetContext).pop();
                      } else {
                        setModalState(() {});
                      }
                    },
                  ),
              ],
            ],
          );
        }

        if (widget.listenable != null) {
          return ListenableBuilder(
            listenable: widget.listenable!,
            builder: (context, _) => buildContent(context),
          );
        }

        return buildContent(context);
      },
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
          color: colorScheme.primary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = !PlatformHelper.isWideLayout(context);
    final colorScheme = Theme.of(context).colorScheme;

    if (isMobile) {
      return IconButton(
        icon: Icon(widget.icon),
        tooltip: widget.tooltip,
        onPressed: () => _showMobileBottomSheet(context),
      );
    }

    final sections = _getSections();
    final headerAction = _buildHeaderAction(context);

    return MenuAnchor(
      controller: _menuController,
      style: const MenuStyle(
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
        backgroundColor: WidgetStatePropertyAll(Colors.transparent),
        elevation: WidgetStatePropertyAll(0),
      ),
      builder: (BuildContext context, MenuController controller, Widget? child) {
        return IconButton(
          onPressed: () {
            if (controller.isOpen) {
              controller.close();
            } else {
              controller.open();
            }
          },
          icon: Icon(widget.icon),
          tooltip: widget.tooltip,
        );
      },
      menuChildren: [
        Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Material(
            color: colorScheme.surfaceContainer,
            elevation: 4,
            shadowColor: Colors.black.withValues(alpha: 0.25),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0),
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              width: widget.desktopWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.sheetTitle.isNotEmpty)
                      AppBottomSheetHeader(
                        title: widget.sheetTitle,
                        action: headerAction,
                      ),
                    for (int i = 0; i < sections.length; i++) ...[
                      if (i > 0) const Divider(height: 16, indent: 16, endIndent: 16),
                      if (sections[i].title != null)
                        _buildSectionHeader(context, sections[i].title!),
                      for (final item in sections[i].items)
                        _buildActionTile(
                          context,
                          item,
                          onSelect: () {
                            if (widget.closeOnSelect) {
                              _menuController.close();
                            }
                          },
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionTile(
    BuildContext context,
    MenuItemSpec<T> item, {
    VoidCallback? onSelect,
  }) {
    return AppMenuTile(
      label: item.label,
      icon: item.icon,
      leading: item.leading,
      isSelected: item.isSelected,
      onTap: () {
        item.onTap();
        onSelect?.call();
      },
    );
  }
}
