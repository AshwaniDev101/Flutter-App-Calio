import 'package:flutter/material.dart';

class EditDeleteOptionMenuWidget extends StatelessWidget {
  final Function() onEdit;
  final Function()? onDelete;

  const EditDeleteOptionMenuWidget({
    super.key,
    required this.onEdit,
    this.onDelete,
  });

  static Future<void> show({
    required BuildContext context,
    Offset? globalPosition,
    GlobalKey? targetKey,
    BuildContext? anchorContext,
    required VoidCallback onEdit,
    VoidCallback? onDelete,
  }) async {
    final RenderBox? overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;

    final RelativeRect position;

    if (globalPosition != null) {
      position = RelativeRect.fromRect(
        Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 0, 0),
        Offset.zero & overlay.size,
      );
    } else if (anchorContext != null && anchorContext.mounted) {
      final RenderBox? button = anchorContext.findRenderObject() as RenderBox?;
      if (button == null || !button.hasSize) return;
      position = RelativeRect.fromRect(
        Rect.fromPoints(
          button.localToGlobal(Offset.zero, ancestor: overlay),
          button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
        ),
        Offset.zero & overlay.size,
      );
    } else if (targetKey?.currentContext != null) {
      final RenderBox button = targetKey!.currentContext!.findRenderObject() as RenderBox;
      position = RelativeRect.fromRect(
        Rect.fromPoints(
          button.localToGlobal(Offset.zero, ancestor: overlay),
          button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
        ),
        Offset.zero & overlay.size,
      );
    } else {
      return;
    }

    final theme = Theme.of(context);

    final selected = await showMenu<String>(
      context: context,
      color: theme.colorScheme.surfaceContainer,
      position: position,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      items: [
        PopupMenuItem<String>(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_note_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Text('Edit', style: TextStyle(color: theme.colorScheme.onSurface)),
            ],
          ),
        ),
        if (onDelete != null)
          PopupMenuItem<String>(
            value: 'delete',
            child: Row(
              children: [
                Icon(Icons.delete_outline, size: 18, color: theme.colorScheme.error),
                const SizedBox(width: 8),
                Text('Delete', style: TextStyle(color: theme.colorScheme.error)),
              ],
            ),
          ),
      ],
    );

    if (selected == 'edit') onEdit();
    if (selected == 'delete') onDelete?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (buttonContext) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => show(
            context: buttonContext,
            anchorContext: buttonContext,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
          child: const SizedBox(
            width: 24,
            height: 24,
            child: Icon(Icons.more_vert_rounded, color: Colors.grey, size: 20),
          ),
        );
      },
    );
  }
}
