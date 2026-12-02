
import 'package:flutter/material.dart';


class EditDeleteOptionMenuWidget extends StatelessWidget {
  final Function() onEdit;
  final Function() onDelete;

  const EditDeleteOptionMenuWidget({
    super.key,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final key = GlobalKey();
    final theme = Theme.of(context);

    return GestureDetector(
      key: key,
      behavior: HitTestBehavior.translucent,
      onTap: () async {
        final RenderBox button = key.currentContext!.findRenderObject() as RenderBox;
        final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

        final position = RelativeRect.fromRect(
          Rect.fromPoints(
            button.localToGlobal(Offset.zero, ancestor: overlay),
            button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
          ),
          Offset.zero & overlay.size,
        );

        final selected = await showMenu<String>(
          context: context,
          color: theme.colorScheme.surfaceContainer,
          position: position,
          items: [
            PopupMenuItem<String>(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit_note_rounded, size: 16, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text('Edit', style: TextStyle(color: theme.colorScheme.onSurface)),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, size: 16, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text('Delete', style: TextStyle(color: theme.colorScheme.onSurface)),
                ],
              ),
            ),
          ],
        );

        if (selected == 'edit') onEdit();
        if (selected == 'delete') onDelete();
      },
      child: const SizedBox(
        width: 20,
        height: 20,
        child: Icon(Icons.more_vert_rounded, color: Colors.grey, size: 20),
      ),
    );
  }
}
