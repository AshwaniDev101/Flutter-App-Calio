import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/helpers/timestamp_helper.dart';

class DietFoodDialog {
  static void add(
      BuildContext context,
      Function(String id, String name, double calories, double weight) onNewSave,
      ) {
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

  static void edit(
      BuildContext context,
      String initialId,
      String initialName,
      double initialCalories,
      double initialWeight,
      Function(String id, String name, double calories, double weight) onEditSave,
      ) {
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

class _DietFoodDialogWidget extends StatefulWidget {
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
  State<_DietFoodDialogWidget> createState() => _DietFoodDialogWidgetState();
}

class _DietFoodDialogWidgetState extends State<_DietFoodDialogWidget> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _weightController;
  late final TextEditingController _caloriesController;

  bool get _isEditing => widget.initialId != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _weightController = TextEditingController(
      text: widget.initialWeight != null ? widget.initialWeight.toString() : '',
    );
    _caloriesController = TextEditingController(
      text: widget.initialCalories != null
          ? widget.initialCalories.toString()
          : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _caloriesController.dispose();
    super.dispose();
  }

  String? _validateCalories(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Required';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return 'Enter a valid number (letters not allowed)';
    }
    if (parsed < 0) {
      return 'Cannot be negative';
    }
    return null;
  }

  String? _validateOptionalWeight(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return 'Enter a valid number (letters not allowed)';
    }
    if (parsed < 0) {
      return 'Cannot be negative';
    }
    return null;
  }

  InputDecoration _buildInputDecoration(
      BuildContext context, {
        required String label,
        String? hintText,
        String? suffixText,
        IconData? prefixIcon,
      }) {
    final colorScheme = Theme.of(context).colorScheme;

    return InputDecoration(
      labelText: label,
      hintText: hintText,
      hintStyle: TextStyle(
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
        fontSize: 13.5,
      ),
      suffixText: suffixText,
      suffixStyle: TextStyle(
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: prefixIcon != null
          ? Icon(
        prefixIcon,
        size: 18,
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
      )
          : null,
      labelStyle: TextStyle(
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.85),
        fontSize: 13,
      ),
      floatingLabelStyle: TextStyle(
        color: colorScheme.primary,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      filled: true,
      fillColor: colorScheme.surfaceContainerLow,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: colorScheme.primary.withValues(alpha: 0.75),
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: colorScheme.error.withValues(alpha: 0.8),
          width: 1.1,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: colorScheme.error,
          width: 1.4,
        ),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final id = widget.initialId ?? TimestampHelper.generateReadableTimestamp();
    final name = _nameController.text.trim();
    final weightText = _weightController.text.trim();
    final caloriesText = _caloriesController.text.trim();

    final cal = double.tryParse(caloriesText) ?? 0.0;
    final w = weightText.isEmpty ? 0.0 : (double.tryParse(weightText) ?? 0.0);

    if (!_isEditing) {
      widget.onNew!(id, name, cal, w);
    } else {
      widget.onEdit!(id, name, cal, w);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final numberFormatters = <TextInputFormatter>[
      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
    ];

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      backgroundColor: colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 10),
      contentPadding: const EdgeInsets.fromLTRB(22, 6, 22, 14),
      actionsPadding: const EdgeInsets.fromLTRB(22, 6, 22, 20),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              _isEditing ? Icons.edit_note_rounded : Icons.spa_rounded,
              color: colorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  !_isEditing ? 'Add Food' : 'Edit Food',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  !_isEditing ? 'Log a meal or snack' : 'Adjust entry details',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 310,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 4),
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: _buildInputDecoration(
                    context,
                    label: 'Food Name *',
                    hintText: 'e.g. Oatmeal Bowl',
                    prefixIcon: Icons.restaurant_menu_rounded,
                  ),
                  style: TextStyle(fontSize: 14, color: colorScheme.onSurface),
                  validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _weightController,
                  textInputAction: TextInputAction.next,
                  decoration: _buildInputDecoration(
                    context,
                    label: 'Weight (Optional)',
                    hintText: '0',
                    suffixText: 'g',
                    prefixIcon: Icons.scale_rounded,
                  ),
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: numberFormatters,
                  style: TextStyle(fontSize: 14, color: colorScheme.onSurface),
                  validator: _validateOptionalWeight,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _caloriesController,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: _buildInputDecoration(
                    context,
                    label: 'Calories *',
                    hintText: '0',
                    suffixText: 'kcal',
                    prefixIcon: Icons.local_fire_department_rounded,
                  ),
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: numberFormatters,
                  style: TextStyle(fontSize: 14, color: colorScheme.onSurface),
                  validator: _validateCalories,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.onSurfaceVariant,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.primary.withValues(alpha: 0.9),
                  foregroundColor: colorScheme.onPrimary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: Text(
                  !_isEditing ? 'Add Food' : 'Save',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}