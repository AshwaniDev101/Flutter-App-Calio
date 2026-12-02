import 'package:flutter/material.dart';
import '../../../core/helpers/timestamp_helper.dart';

class DietFoodDialog {
  static void add(BuildContext context, Function(String id, String name, double calories, double weight) onNewSave) {
    showDialog(
      context: context,
      builder: (_) => _DietFoodDialogWidget.save(
        context: context,
        onNew: (id, name, cal, weight) {
          onNewSave(id, name, cal, weight);
          Navigator.of(context).pop();
        },
      ),
    );
  }

  static void edit(BuildContext context, String initialId, String initialName, double initialCalories, double initialWeight, Function(String id, String name, double calories, double weight) onEditSave) {
    showDialog(
      context: context,
      builder: (_) => _DietFoodDialogWidget.edit(
        context: context,
        initialId: initialId,
        initialName: initialName,
        initialCalories: initialCalories,
        initialWeight: initialWeight,
        onEdit: (id, name, cal, weight) {
          onEditSave(id, name, cal, weight);
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

class _DietFoodDialogWidget extends StatelessWidget {
  final String? initialId;
  final String? initialName;
  final double? initialCalories;
  final double? initialWeight;
  final void Function(String id, String name, double cal, double weight)? onNew;
  final void Function(String id, String name, double cal, double weight)? onEdit;

  const _DietFoodDialogWidget.save({
    required BuildContext context,
    required this.onNew,
  })  : initialId = null,
        initialName = null,
        initialCalories = null,
        initialWeight = null,
        onEdit = null;

  const _DietFoodDialogWidget.edit({
    required BuildContext context,
    required this.initialId,
    required this.initialName,
    required this.initialCalories,
    required this.initialWeight,
    required this.onEdit,
  }) : onNew = null;

  @override
  Widget build(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final theme = Theme.of(context);

    String name = initialName ?? '';
    String calories = initialCalories?.toString() ?? '';
    String weight = initialWeight?.toString() ?? '';

    InputDecoration buildInputDecoration(String label) {
      return InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13),
        floatingLabelStyle: TextStyle(
          color: theme.colorScheme.primary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        filled: true,
        fillColor: theme.colorScheme.surfaceContainer,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      );
    }

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      backgroundColor: theme.colorScheme.surface,
      contentPadding: const EdgeInsets.all(14),
      title: Center(
        child: Row(
          children: [
            Icon(Icons.fastfood_rounded, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Text(
              initialId == null ? 'Add New Diet Food' : 'Edit Diet Food',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: name,
                decoration: buildInputDecoration('Food Name'),
                style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurface),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                onSaved: (v) => name = v!.trim(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: calories,
                decoration: buildInputDecoration('Calories (kcal)'),
                keyboardType: TextInputType.number,
                style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurface),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                onSaved: (v) => calories = v!.trim(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: weight,
                decoration: buildInputDecoration('Serving Weight (g)'),
                keyboardType: TextInputType.number,
                style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurface),
                onSaved: (v) => weight = v?.trim() ?? '',
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'CANCEL',
            style: TextStyle(fontSize: 13, color: theme.colorScheme.primary),
          ),
        ),
        ElevatedButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              formKey.currentState!.save();

              final id = initialId ?? TimestampHelper.generateReadableTimestamp();
              final cal = double.tryParse(calories) ?? 0.0;
              final w = double.tryParse(weight) ?? 0.0;

              if (initialId == null) {
                onNew!(id, name, cal, w);
              } else {
                onEdit!(id, name, cal, w);
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 2,
          ),
          child: Text(
            initialId == null ? 'ADD' : 'SAVE',
            style: TextStyle(
              fontSize: 13,
              color: theme.colorScheme.onPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
