import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/helpers/progress_visuals_helper.dart';

enum _ApplyScope { fromToday, allHistory }

class CalorieConfigurePage extends ConsumerStatefulWidget {
  const CalorieConfigurePage({super.key});

  @override
  ConsumerState<CalorieConfigurePage> createState() =>
      _CalorieConfigurePageState();
}

class _CalorieConfigurePageState extends ConsumerState<CalorieConfigurePage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _minGoalController;
  late final TextEditingController _maxGoalController;
  late final TextEditingController _exceededController;
  late final TextEditingController _maxScaleController;

  _ApplyScope _applyScope = _ApplyScope.fromToday;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final config = ref.read(calorieConfigProvider);
    _minGoalController = TextEditingController(
      text: trimTrailingZero(config.minimumGoalCalories),
    );
    _maxGoalController = TextEditingController(
      text: trimTrailingZero(config.maximumGoalCalories),
    );
    _exceededController = TextEditingController(
      text: trimTrailingZero(config.exceededCalories),
    );
    _maxScaleController = TextEditingController(
      text: trimTrailingZero(config.maxCalories),
    );
  }

  @override
  void dispose() {
    _minGoalController.dispose();
    _maxGoalController.dispose();
    _exceededController.dispose();
    _maxScaleController.dispose();
    super.dispose();
  }

  void _fillDefaults() {
    const defaults = CalorieConfig();
    _minGoalController.text = trimTrailingZero(defaults.minimumGoalCalories);
    _maxGoalController.text = trimTrailingZero(defaults.maximumGoalCalories);
    _exceededController.text = trimTrailingZero(defaults.exceededCalories);
    _maxScaleController.text = trimTrailingZero(defaults.maxCalories);
    _formKey.currentState?.validate();
  }

  double? _parsePositive(String raw) {
    final value = double.tryParse(raw.trim());
    if (value == null || value.isNaN || value.isInfinite || value <= 0) {
      return null;
    }
    return value;
  }

  Future<void> _onUpdatePressed() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final minGoal = _parsePositive(_minGoalController.text)!;
    final maxGoal = _parsePositive(_maxGoalController.text)!;
    final exceeded = _parsePositive(_exceededController.text)!;
    final maxScale = _parsePositive(_maxScaleController.text)!;

    setState(() => _isSaving = true);
    try {
      await ref.read(calorieConfigProvider.notifier).updateTargets(
            tick1: minGoal,
            tick2: maxGoal,
            tick3: exceeded,
            maxCalories: maxScale,
            applyToAllHistory: _applyScope == _ApplyScope.allHistory,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _applyScope == _ApplyScope.allHistory
                ? 'Calorie configuration updated for all history'
                : 'Calorie configuration updated from today onward',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final config = ref.watch(calorieConfigProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Calorie Configure'),
        centerTitle: true,
        actions: [
          TextButton.icon(
            onPressed: _isSaving ? null : _fillDefaults,
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: const Text('Defaults'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Daily Calorie Thresholds',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Configure the thresholds used across the calorie bar, heatmaps, and daily status indicators.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          _CalorieThresholdField(
                            controller: _minGoalController,
                            label: 'Minimum Goal Calories',
                            helperText:
                                'Below this threshold is treated as under goal',
                            accentColor: config.color0,
                            enabled: !_isSaving,
                            validator: (value) {
                              final minGoal = _parsePositive(value ?? '');
                              if (minGoal == null) {
                                return 'Enter a valid number greater than 0';
                              }
                              final maxGoal =
                                  _parsePositive(_maxGoalController.text);
                              if (maxGoal != null && minGoal >= maxGoal) {
                                return 'Must be less than Maximum Goal Calories';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _CalorieThresholdField(
                            controller: _maxGoalController,
                            label: 'Maximum Goal Calories',
                            helperText:
                                'Upper bound for your ideal on-track range',
                            accentColor: config.color1,
                            enabled: !_isSaving,
                            validator: (value) {
                              final maxGoal = _parsePositive(value ?? '');
                              if (maxGoal == null) {
                                return 'Enter a valid number greater than 0';
                              }
                              final minGoal =
                                  _parsePositive(_minGoalController.text);
                              if (minGoal != null && maxGoal <= minGoal) {
                                return 'Must be greater than Minimum Goal Calories';
                              }
                              final exceeded =
                                  _parsePositive(_exceededController.text);
                              if (exceeded != null && maxGoal >= exceeded) {
                                return 'Must be less than Exceeded Calories';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _CalorieThresholdField(
                            controller: _exceededController,
                            label: 'Exceeded Calories',
                            helperText:
                                'Intake above this triggers over-target / risk alerts',
                            accentColor: config.color2,
                            enabled: !_isSaving,
                            validator: (value) {
                              final exceeded = _parsePositive(value ?? '');
                              if (exceeded == null) {
                                return 'Enter a valid number greater than 0';
                              }
                              final maxGoal =
                                  _parsePositive(_maxGoalController.text);
                              if (maxGoal != null && exceeded <= maxGoal) {
                                return 'Must be greater than Maximum Goal Calories';
                              }
                              final maxScale =
                                  _parsePositive(_maxScaleController.text);
                              if (maxScale != null && exceeded >= maxScale) {
                                return 'Must be less than Max Scale Calories';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _CalorieThresholdField(
                            controller: _maxScaleController,
                            label: 'Max Scale Calories',
                            helperText:
                                'Upper cap for the calorie bar and heatmap intensity scale',
                            accentColor: config.color3,
                            enabled: !_isSaving,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _onUpdatePressed(),
                            validator: (value) {
                              final maxScale = _parsePositive(value ?? '');
                              if (maxScale == null) {
                                return 'Enter a valid number greater than 0';
                              }
                              final exceeded =
                                  _parsePositive(_exceededController.text);
                              if (exceeded != null && maxScale <= exceeded) {
                                return 'Must be greater than Exceeded Calories';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Apply Changes To',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SegmentedButton<_ApplyScope>(
                            segments: const [
                              ButtonSegment<_ApplyScope>(
                                value: _ApplyScope.fromToday,
                                label: Text('From today'),
                                icon: Icon(Icons.today_rounded, size: 18),
                              ),
                              ButtonSegment<_ApplyScope>(
                                value: _ApplyScope.allHistory,
                                label: Text('All history'),
                                icon: Icon(Icons.history_rounded, size: 18),
                              ),
                            ],
                            selected: {_applyScope},
                            onSelectionChanged: _isSaving
                                ? null
                                : (selected) {
                                    setState(() {
                                      _applyScope = selected.first;
                                    });
                                  },
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _applyScope == _ApplyScope.fromToday
                                ? 'Past logs keep the goal that was active on their date.'
                                : 'Replaces previous goal history so all past logs use these thresholds.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed:
                              _isSaving ? null : () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _isSaving ? null : _onUpdatePressed,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Update'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalorieThresholdField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String helperText;
  final Color accentColor;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final String? Function(String?) validator;

  const _CalorieThresholdField({
    required this.controller,
    required this.label,
    required this.helperText,
    required this.accentColor,
    required this.enabled,
    this.textInputAction = TextInputAction.next,
    this.onFieldSubmitted,
    required this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        suffixText: 'kcal',
        prefixIcon: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: accentColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor:
            theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
      ),
      validator: validator,
    );
  }
}
