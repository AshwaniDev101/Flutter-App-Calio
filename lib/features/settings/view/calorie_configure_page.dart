import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../core/theme/calorie_bar_colors.dart';
import '../../home/view/layouts/layout_config.dart';
import '../../home/widgets/calorie_bar/calorie_bar_rounded.dart';

enum _ApplyScope { fromToday, allHistory }

class CalorieConfigurePage extends ConsumerStatefulWidget {
  const CalorieConfigurePage({super.key});

  @override
  ConsumerState<CalorieConfigurePage> createState() =>
      _CalorieConfigurePageState();
}

class _CalorieConfigurePageState extends ConsumerState<CalorieConfigurePage> {
  static const double _minGap = 50.0;

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _minGoalController;
  late final TextEditingController _maxGoalController;
  late final TextEditingController _exceededController;
  late final TextEditingController _maxScaleController;

  late double _minGoal;
  late double _maxGoal;
  late double _exceeded;
  late double _maxScale;

  _ApplyScope _applyScope = _ApplyScope.fromToday;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final config = ref.read(calorieConfigProvider);
    _minGoal = config.minimumGoalCalories;
    _maxGoal = config.maximumGoalCalories;
    _exceeded = config.exceededCalories;
    _maxScale = config.maxCalories;

    _minGoalController = TextEditingController(text: trimTrailingZero(_minGoal));
    _maxGoalController = TextEditingController(text: trimTrailingZero(_maxGoal));
    _exceededController =
        TextEditingController(text: trimTrailingZero(_exceeded));
    _maxScaleController =
        TextEditingController(text: trimTrailingZero(_maxScale));
  }

  @override
  void dispose() {
    _minGoalController.dispose();
    _maxGoalController.dispose();
    _exceededController.dispose();
    _maxScaleController.dispose();
    super.dispose();
  }

  double? _parsePositive(String raw) {
    final value = double.tryParse(raw.trim());
    if (value == null || value.isNaN || value.isInfinite || value <= 0) {
      return null;
    }
    return value;
  }

  void _syncControllers() {
    _minGoalController.text = trimTrailingZero(_minGoal);
    _maxGoalController.text = trimTrailingZero(_maxGoal);
    _exceededController.text = trimTrailingZero(_exceeded);
    _maxScaleController.text = trimTrailingZero(_maxScale);
  }

  void _fillDefaults() {
    const defaults = CalorieConfig();
    setState(() {
      _minGoal = defaults.minimumGoalCalories;
      _maxGoal = defaults.maximumGoalCalories;
      _exceeded = defaults.exceededCalories;
      _maxScale = defaults.maxCalories;
      _syncControllers();
    });
    _formKey.currentState?.validate();
  }

  void _onGoalRangeChanged(double nextStart, double nextEnd) {
    setState(() {
      _minGoal = nextStart;
      _maxGoal = nextEnd;
      _minGoalController.text = trimTrailingZero(_minGoal);
      _maxGoalController.text = trimTrailingZero(_maxGoal);
    });
    _formKey.currentState?.validate();
  }

  void _onExceededChanged(double nextExceeded) {
    setState(() {
      _exceeded = nextExceeded;
      _exceededController.text = trimTrailingZero(_exceeded);
    });
    _formKey.currentState?.validate();
  }

  void _onMaxScaleChanged(double nextMaxScale) {
    setState(() {
      _maxScale = nextMaxScale;
      _maxScaleController.text = trimTrailingZero(_maxScale);
    });
    _formKey.currentState?.validate();
  }

  void _onTextEdited() {
    final minVal = _parsePositive(_minGoalController.text);
    final maxVal = _parsePositive(_maxGoalController.text);
    final excVal = _parsePositive(_exceededController.text);
    final scaleVal = _parsePositive(_maxScaleController.text);

    if (minVal != null &&
        maxVal != null &&
        excVal != null &&
        scaleVal != null &&
        minVal < maxVal &&
        maxVal < excVal &&
        excVal < scaleVal) {
      setState(() {
        _minGoal = minVal;
        _maxGoal = maxVal;
        _exceeded = excVal;
        _maxScale = scaleVal;
      });
    }
    _formKey.currentState?.validate();
  }

  CalorieConfig get _draftConfig => CalorieConfig(
        tick1: _minGoal,
        tick2: _maxGoal,
        tick3: _exceeded,
        maxCalories: _maxScale,
      );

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

  Widget _buildPreviewCard(ThemeData theme, bool isWide) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(isWide ? 20.0 : 16.0),
        child: Column(
          children: [
            Text(
              'Preview',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            CalorieSemicircleProgressBarWidget(
              current: 0,
              config: _draftConfig.copyWith(animationDuration: Duration.zero),
              size: isWide ? 240 : 210,
              isWideLayout: isWide,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThresholdsCard(ThemeData theme, CalorieBarColors barColors) {
    final goalMinBound = _minGoal < 400 ? 0.0 : 400.0;
    final goalMaxBound = math.max(goalMinBound + 200.0, _exceeded - _minGap);
    final goalStart = _minGoal.clamp(goalMinBound, goalMaxBound);
    final goalEnd = _maxGoal.clamp(goalStart, goalMaxBound);
    final goalSpan = goalMaxBound - goalMinBound;
    final goalDivisions =
        goalSpan >= 50 ? (goalSpan / 25).round().clamp(1, 300) : null;

    final exceededMinBound = _maxGoal + _minGap;
    final exceededMaxBound =
        math.max(exceededMinBound + 100.0, _maxScale - _minGap);
    final exceededVal = _exceeded.clamp(exceededMinBound, exceededMaxBound);
    final exceededSpan = exceededMaxBound - exceededMinBound;
    final exceededDivisions =
        exceededSpan >= 50 ? (exceededSpan / 25).round().clamp(1, 300) : null;

    final scaleMinBound = _exceeded + _minGap;
    final scaleMaxBound =
        math.max(scaleMinBound + 500.0, math.max(5000.0, _maxScale));
    final scaleVal = _maxScale.clamp(scaleMinBound, scaleMaxBound);
    final scaleSpan = scaleMaxBound - scaleMinBound;
    final scaleDivisions =
        scaleSpan >= 50 ? (scaleSpan / 50).round().clamp(1, 300) : null;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _CalorieThresholdField(
                    key: const ValueKey('min_goal_field'),
                    controller: _minGoalController,
                    label: 'Min Goal',
                    accentColor: barColors.under,
                    enabled: !_isSaving,
                    onChanged: (_) => _onTextEdited(),
                    validator: (value) {
                      final minVal = _parsePositive(value ?? '');
                      if (minVal == null) return 'Enter > 0';
                      final maxVal = _parsePositive(_maxGoalController.text);
                      if (maxVal != null && minVal >= maxVal) {
                        return 'Must be < Max Goal';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CalorieThresholdField(
                    key: const ValueKey('max_goal_field'),
                    controller: _maxGoalController,
                    label: 'Max Goal',
                    accentColor: barColors.success,
                    enabled: !_isSaving,
                    onChanged: (_) => _onTextEdited(),
                    validator: (value) {
                      final maxVal = _parsePositive(value ?? '');
                      if (maxVal == null) return 'Enter > 0';
                      final minVal = _parsePositive(_minGoalController.text);
                      if (minVal != null && maxVal <= minVal) {
                        return 'Must be > Min Goal';
                      }
                      final excVal = _parsePositive(_exceededController.text);
                      if (excVal != null && maxVal >= excVal) {
                        return 'Must be < Exceeded';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: barColors.success,
                inactiveTrackColor: theme.colorScheme.surfaceContainerHighest,
                thumbColor: barColors.success,
                overlayColor: barColors.success.withValues(alpha: 0.16),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              ),
              child: RangeSlider(
                key: const ValueKey('goal_range_slider'),
                values: RangeValues(goalStart, goalEnd),
                min: goalMinBound,
                max: goalMaxBound,
                divisions: goalDivisions,
                labels: RangeLabels(
                  '${trimTrailingZero(goalStart)} kcal',
                  '${trimTrailingZero(goalEnd)} kcal',
                ),
                onChanged: _isSaving
                    ? null
                    : (values) {
                        double snap(double v) => (v / 25).round() * 25.0;
                        var nextStart =
                            snap(values.start).clamp(goalMinBound, goalMaxBound);
                        var nextEnd =
                            snap(values.end).clamp(goalMinBound, goalMaxBound);

                        if (nextEnd - nextStart < _minGap) {
                          final startMovedMore =
                              (nextStart - _minGoal).abs() >
                                  (nextEnd - _maxGoal).abs();
                          if (startMovedMore) {
                            nextStart = (nextEnd - _minGap)
                                .clamp(goalMinBound, goalMaxBound);
                            if (nextEnd - nextStart < _minGap) {
                              nextEnd = (nextStart + _minGap)
                                  .clamp(goalMinBound, goalMaxBound);
                            }
                          } else {
                            nextEnd = (nextStart + _minGap)
                                .clamp(goalMinBound, goalMaxBound);
                            if (nextEnd - nextStart < _minGap) {
                              nextStart = (nextEnd - _minGap)
                                  .clamp(goalMinBound, goalMaxBound);
                            }
                          }
                        }
                        _onGoalRangeChanged(nextStart, nextEnd);
                      },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _CalorieThresholdField(
                    key: const ValueKey('exceeded_field'),
                    controller: _exceededController,
                    label: 'Exceeded',
                    accentColor: barColors.warning,
                    enabled: !_isSaving,
                    onChanged: (_) => _onTextEdited(),
                    validator: (value) {
                      final excVal = _parsePositive(value ?? '');
                      if (excVal == null) return 'Enter > 0';
                      final maxVal = _parsePositive(_maxGoalController.text);
                      if (maxVal != null && excVal <= maxVal) {
                        return 'Must be > Max Goal';
                      }
                      final scaleVal =
                          _parsePositive(_maxScaleController.text);
                      if (scaleVal != null && excVal >= scaleVal) {
                        return 'Must be < Max Scale';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CalorieThresholdField(
                    key: const ValueKey('max_scale_field'),
                    controller: _maxScaleController,
                    label: 'Max Scale',
                    accentColor: barColors.danger,
                    enabled: !_isSaving,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => _onTextEdited(),
                    onFieldSubmitted: (_) => _onUpdatePressed(),
                    validator: (value) {
                      final scaleVal = _parsePositive(value ?? '');
                      if (scaleVal == null) return 'Enter > 0';
                      final excVal = _parsePositive(_exceededController.text);
                      if (excVal != null && scaleVal <= excVal) {
                        return 'Must be > Exceeded';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: barColors.warning,
                      inactiveTrackColor:
                          theme.colorScheme.surfaceContainerHighest,
                      thumbColor: barColors.warning,
                      overlayColor: barColors.warning.withValues(alpha: 0.16),
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 8),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 14),
                    ),
                    child: Slider(
                      key: const ValueKey('exceeded_slider'),
                      value: exceededVal,
                      min: exceededMinBound,
                      max: exceededMaxBound,
                      divisions: exceededDivisions,
                      label: '${trimTrailingZero(exceededVal)} kcal',
                      onChanged: _isSaving
                          ? null
                          : (value) {
                              final snapped = ((value / 25).round() * 25.0)
                                  .clamp(exceededMinBound, exceededMaxBound);
                              _onExceededChanged(snapped);
                            },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: barColors.danger,
                      inactiveTrackColor:
                          theme.colorScheme.surfaceContainerHighest,
                      thumbColor: barColors.danger,
                      overlayColor: barColors.danger.withValues(alpha: 0.16),
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 8),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 14),
                    ),
                    child: Slider(
                      key: const ValueKey('max_scale_slider'),
                      value: scaleVal,
                      min: scaleMinBound,
                      max: scaleMaxBound,
                      divisions: scaleDivisions,
                      label: '${trimTrailingZero(scaleVal)} kcal',
                      onChanged: _isSaving
                          ? null
                          : (value) {
                              final snapped = ((value / 50).round() * 50.0)
                                  .clamp(scaleMinBound, scaleMaxBound);
                              _onMaxScaleChanged(snapped);
                            },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApplyScopeCard(ThemeData theme) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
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
                      setState(() => _applyScope = selected.first);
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
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _isSaving ? null : () => Navigator.pop(context),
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
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Update'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final barColors = CalorieBarColors.of(context);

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
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide =
              constraints.maxWidth >= HomeLayoutConfig.compactDesktopBreakpoint;

          final previewCard = _buildPreviewCard(theme, isWide);
          final thresholdsCard = _buildThresholdsCard(theme, barColors);
          final scopeCard = _buildApplyScopeCard(theme);
          final actionButtons = _buildActionButtons();

          return SingleChildScrollView(
            padding: EdgeInsets.all(isWide ? 24.0 : 16.0),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isWide ? 960 : 620),
                child: Form(
                  key: _formKey,
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 350, child: previewCard),
                            const SizedBox(width: 24),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  thresholdsCard,
                                  const SizedBox(height: 16),
                                  scopeCard,
                                  const SizedBox(height: 20),
                                  actionButtons,
                                ],
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            previewCard,
                            const SizedBox(height: 16),
                            thresholdsCard,
                            const SizedBox(height: 16),
                            scopeCard,
                            const SizedBox(height: 20),
                            actionButtons,
                          ],
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CalorieThresholdField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final Color accentColor;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final String? Function(String?) validator;

  const _CalorieThresholdField({
    super.key,
    required this.controller,
    required this.label,
    required this.accentColor,
    required this.enabled,
    this.textInputAction = TextInputAction.next,
    this.onChanged,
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
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      decoration: InputDecoration(
        labelText: label,
        suffixText: 'kcal',
        prefixIcon: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Container(
            width: 10,
            height: 10,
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
