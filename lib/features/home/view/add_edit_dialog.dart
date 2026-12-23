import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../core/helpers/timestamp_helper.dart';
import '../../../core/utils/logger.dart';
import '../../../database/shared_preference/food_input_preferences.dart';

typedef DietFoodSaveCallback = void Function(
  String id,
  String name,
  double calories,
  double measurementValue,
  String measurementType,
  double price,
  String currency,
  String description,
);

class DietFoodDialog {
  static void add(
    BuildContext context,
    DietFoodSaveCallback onNewSave,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => _DietFoodDialogWidget.save(
        context: dialogContext,
        onNew: (id, name, cal, measurementValue, measurementType, price, currency, description) {
          onNewSave(id, name, cal, measurementValue, measurementType, price, currency, description);
          if (dialogContext.mounted) {
            Navigator.of(dialogContext).pop();
          }
        },
      ),
    );
  }

  static void edit(
    BuildContext context,
    String initialId,
    String initialName,
    double initialCalories,
    double initialMeasurementValue,
    String initialMeasurementType,
    double initialPrice,
    String initialCurrency,
    DietFoodSaveCallback onEditSave, {
    String initialDescription = '',
  }) {
    showDialog(
      context: context,
      builder: (dialogContext) => _DietFoodDialogWidget.edit(
        context: dialogContext,
        initialId: initialId,
        initialName: initialName,
        initialDescription: initialDescription,
        initialCalories: initialCalories,
        initialMeasurementValue: initialMeasurementValue,
        initialMeasurementType: initialMeasurementType,
        initialPrice: initialPrice,
        initialCurrency: initialCurrency,
        onEdit: (id, name, cal, measurementValue, measurementType, price, currency, description) {
          onEditSave(id, name, cal, measurementValue, measurementType, price, currency, description);
          if (dialogContext.mounted) {
            Navigator.of(dialogContext).pop();
          }
        },
      ),
    );
  }
}

class _DietFoodDialogWidget extends StatefulWidget {
  final String? initialId;
  final String? initialName;
  final String? initialDescription;
  final double? initialCalories;
  final double? initialMeasurementValue;
  final String? initialMeasurementType;
  final double? initialPrice;
  final String? initialCurrency;
  final DietFoodSaveCallback? onNew;
  final DietFoodSaveCallback? onEdit;

  const _DietFoodDialogWidget.save({
    required BuildContext context,
    required this.onNew,
  })  : initialId = null,
        initialName = null,
        initialDescription = null,
        initialCalories = null,
        initialMeasurementValue = null,
        initialMeasurementType = null,
        initialPrice = null,
        initialCurrency = null,
        onEdit = null;

  const _DietFoodDialogWidget.edit({
    required BuildContext context,
    required this.initialId,
    required this.initialName,
    this.initialDescription = '',
    required this.initialCalories,
    required this.initialMeasurementValue,
    required this.initialMeasurementType,
    required this.initialPrice,
    required this.initialCurrency,
    required this.onEdit,
  }) : onNew = null;

  @override
  State<_DietFoodDialogWidget> createState() => _DietFoodDialogWidgetState();
}

class _DietFoodDialogWidgetState extends State<_DietFoodDialogWidget> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _measurementController;
  late final TextEditingController _priceController;
  late final TextEditingController _currencyController;
  late final TextEditingController _caloriesController;

  late String _selectedUnit;
  String _defaultCurrency = FoodInputPreferences.defaultCurrencySymbol;
  bool _currencyEditedManually = false;
  bool _isSubmitting = false;

  bool get _isEditing => widget.initialId != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _descriptionController = TextEditingController(
      text: widget.initialDescription ?? '',
    );
    _measurementController = TextEditingController(
      text: widget.initialMeasurementValue != null && widget.initialMeasurementValue! > 0
          ? trimTrailingZero(widget.initialMeasurementValue!)
          : '',
    );
    _priceController = TextEditingController(
      text: widget.initialPrice != null && widget.initialPrice! > 0
          ? trimTrailingZero(widget.initialPrice!)
          : '',
    );
    _caloriesController = TextEditingController(
      text: widget.initialCalories != null
          ? trimTrailingZero(widget.initialCalories!)
          : '',
    );

    final rawUnit = widget.initialMeasurementType?.trim() ?? '';
    _selectedUnit = rawUnit.isNotEmpty
        ? rawUnit
        : FoodInputPreferences.defaultMeasurementUnit;

    final hasInitialItemCurrency = _isEditing &&
        (widget.initialPrice ?? 0) > 0 &&
        (widget.initialCurrency?.trim().isNotEmpty ?? false);

    _currencyController = TextEditingController(
      text: hasInitialItemCurrency
          ? widget.initialCurrency!.trim()
          : _defaultCurrency,
    );

    _loadDefaultCurrency(overrideTextField: !hasInitialItemCurrency);
  }

  Future<void> _loadDefaultCurrency({required bool overrideTextField}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = FoodInputPreferences(prefs).currencySymbol;
      if (!mounted) return;
      setState(() {
        _defaultCurrency = saved;
        if (overrideTextField && !_currencyEditedManually) {
          _currencyController.text = saved;
        }
      });
    } catch (e) {
      AppLogger.t('DietFoodDialog: Failed to load default currency preference: $e');
    }
  }

  Future<void> _saveDefaultCurrency(String symbol) async {
    final trimmed = symbol.trim();
    if (trimmed.isEmpty) return;
    _defaultCurrency = trimmed;
    try {
      final prefs = await SharedPreferences.getInstance();
      await FoodInputPreferences(prefs).setCurrencySymbol(trimmed);
    } catch (e) {
      AppLogger.t('DietFoodDialog: Failed to persist default currency preference: $e');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _measurementController.dispose();
    _priceController.dispose();
    _currencyController.dispose();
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

  String? _validateOptionalNumber(String? value) {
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
    EdgeInsetsGeometry? contentPadding,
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
      contentPadding: contentPadding ??
          const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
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

  Widget _buildUnitDropdownButton(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final units = List<String>.from(FoodInputPreferences.measurementUnits);
    if (!units.contains(_selectedUnit)) {
      units.insert(0, _selectedUnit);
    }

    return PopupMenuButton<String>(
      tooltip: 'Select unit',
      initialValue: _selectedUnit,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      color: colorScheme.surfaceContainer,
      onSelected: (unit) {
        setState(() {
          _selectedUnit = unit;
        });
      },
      itemBuilder: (context) => units.map((unit) {
        final isSelected = unit == _selectedUnit;
        return PopupMenuItem<String>(
          value: unit,
          height: 40,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                unit,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.onSurface,
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: colorScheme.primary,
                ),
            ],
          ),
        );
      }).toList(),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _selectedUnit,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrencyDropdownButton(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final currentCurrency = _currencyController.text.trim();

    return PopupMenuButton<String>(
      tooltip: 'Select currency',
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      color: colorScheme.surfaceContainer,
      onSelected: (symbol) {
        setState(() {
          _currencyEditedManually = true;
          _currencyController.text = symbol;
          _currencyController.selection = TextSelection.fromPosition(
            TextPosition(offset: symbol.length),
          );
        });
        _saveDefaultCurrency(symbol);
      },
      itemBuilder: (context) => FoodInputPreferences.topCurrencies.map((option) {
        final isSelected = option.symbol == currentCurrency;
        return PopupMenuItem<String>(
          value: option.symbol,
          height: 42,
          child: Row(
            children: [
              SizedBox(
                width: 38,
                child: Text(
                  option.symbol,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurface,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '${option.code} • ${option.name}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: colorScheme.primary,
                ),
            ],
          ),
        );
      }).toList(),
      child: Container(
        height: 48,
        width: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        child: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 20,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final id = widget.initialId ?? TimestampHelper.generateReadableTimestamp();
      final name = _nameController.text.trim();
      final description = _descriptionController.text.trim();
      final measurementText = _measurementController.text.trim();
      final priceText = _priceController.text.trim();
      final caloriesText = _caloriesController.text.trim();

      final enteredCurrency = _currencyController.text.trim();
      final currency =
          enteredCurrency.isNotEmpty ? enteredCurrency : _defaultCurrency;
      await _saveDefaultCurrency(currency);
      if (!mounted) return;

      final cal = double.tryParse(caloriesText) ?? 0.0;
      final measurementValue = measurementText.isEmpty
          ? 0.0
          : (double.tryParse(measurementText) ?? 0.0);
      final price =
          priceText.isEmpty ? 0.0 : (double.tryParse(priceText) ?? 0.0);

      if (!_isEditing) {
        widget.onNew!(
          id,
          name,
          cal,
          measurementValue,
          _selectedUnit,
          price,
          currency,
          description,
        );
      } else {
        widget.onEdit!(
          id,
          name,
          cal,
          measurementValue,
          _selectedUnit,
          price,
          currency,
          description,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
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
              _isEditing ? Icons.edit_note_rounded : Icons.fastfood_outlined,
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
        width: 340,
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
                  controller: _descriptionController,
                  textInputAction: TextInputAction.next,
                  minLines: 1,
                  maxLines: 2,
                  decoration: _buildInputDecoration(
                    context,
                    label: 'Description (Optional)',
                    hintText: 'e.g. Homemade, low sugar',
                    prefixIcon: Icons.notes_rounded,
                  ),
                  style: TextStyle(fontSize: 14, color: colorScheme.onSurface),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _measurementController,
                        textInputAction: TextInputAction.next,
                        decoration: _buildInputDecoration(
                          context,
                          label: 'Weight / Measure (Optional)',
                          hintText: '0',
                          prefixIcon: Icons.scale_rounded,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: numberFormatters,
                        style: TextStyle(
                          fontSize: 14,
                          color: colorScheme.onSurface,
                        ),
                        validator: _validateOptionalNumber,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildUnitDropdownButton(context),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        textInputAction: TextInputAction.next,
                        decoration: _buildInputDecoration(
                          context,
                          label: 'Price (Optional)',
                          hintText: '0',
                          prefixIcon: Icons.payments_outlined,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: numberFormatters,
                        style: TextStyle(
                          fontSize: 14,
                          color: colorScheme.onSurface,
                        ),
                        validator: _validateOptionalNumber,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 54,
                      child: TextFormField(
                        controller: _currencyController,
                        textInputAction: TextInputAction.next,
                        textAlign: TextAlign.center,
                        maxLength: 5,
                        buildCounter: (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) =>
                            null,
                        decoration: _buildInputDecoration(
                          context,
                          label: 'Sym',
                          hintText: '₹',
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 15,
                            horizontal: 6,
                          ),
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                        onChanged: (value) {
                          _currencyEditedManually = true;
                          final trimmed = value.trim();
                          if (trimmed.isNotEmpty) {
                            _saveDefaultCurrency(trimmed);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    _buildCurrencyDropdownButton(context),
                  ],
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
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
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
                onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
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
                onPressed: _isSubmitting ? null : _submit,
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
