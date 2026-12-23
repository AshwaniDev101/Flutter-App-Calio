import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/config/user_settings.dart';
import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../core/sync/sync_orchestrator.dart';
import '../../../core/theme/calorie_bar_colors.dart';
import '../../../core/utils/logger.dart';
import '../../../database/shared_preference/calorie_preferences.dart';
import '../logic/calorie_calculator.dart';
import '../widgets/calorie_calculator_controls_card.dart';
import '../widgets/calorie_calculator_results_column.dart';
import '../widgets/calorie_preview_card.dart';
import '../widgets/calorie_thresholds_card.dart';

class CalorieConfigurePage extends ConsumerStatefulWidget {
  const CalorieConfigurePage({super.key});

  @override
  ConsumerState<CalorieConfigurePage> createState() =>
      _CalorieConfigurePageState();
}

class _CalorieConfigurePageState extends ConsumerState<CalorieConfigurePage> {
  // Calculator state
  bool _isMale = true;
  double _weightKg = 100;
  double _heightCm = 180;
  double _ageYears = 29;
  int _selectedActivityIndex = 0;
  double _deficitKcal = 500;

  late final TextEditingController _weightController;
  late final TextEditingController _heightController;
  late final TextEditingController _ageController;
  late final TextEditingController _deficitController;

  // Threshold configuration state
  final _configFormKey = GlobalKey<FormState>();
  bool _useRecommendedState = true;
  CalorieApplyScope _applyScope = CalorieApplyScope.fromToday;
  bool _isSaving = false;
  late double _sampleIntakeKcal;

  late double _minGoal;
  late double _maxGoal;
  late double _exceeded;
  late double _maxScale;

  late final TextEditingController _minGoalController;
  late final TextEditingController _maxGoalController;
  late final TextEditingController _exceededController;
  late final TextEditingController _maxScaleController;
  Timer? _syncDebounce;

  @override
  void initState() {
    super.initState();
    final savedSampleIntake = _loadSavedSettings();

    _weightController = TextEditingController(
      text: trimTrailingZero(_weightKg),
    );
    _heightController = TextEditingController(
      text: _heightCm.toStringAsFixed(0),
    );
    _ageController = TextEditingController(
      text: _ageYears.toStringAsFixed(0),
    );
    _deficitController = TextEditingController(
      text: _deficitKcal.toStringAsFixed(0),
    );

    final config = ref.read(calorieConfigProvider);
    _minGoal = config.minimumGoalCalories;
    _maxGoal = config.maximumGoalCalories;
    _exceeded = config.exceededCalories;
    _maxScale = config.maxCalories;

    _minGoalController =
        TextEditingController(text: trimTrailingZero(_minGoal));
    _maxGoalController =
        TextEditingController(text: trimTrailingZero(_maxGoal));
    _exceededController =
        TextEditingController(text: trimTrailingZero(_exceeded));
    _maxScaleController =
        TextEditingController(text: trimTrailingZero(_maxScale));

    _sampleIntakeKcal =
        (savedSampleIntake ?? ((_minGoal + _maxGoal) / 2))
            .clamp(0.0, _maxScale);

    if (_useRecommendedState) {
      _applyRecommendedValuesIfEnabled();
    }
  }

  double? _loadSavedSettings() {
    final settings = ref.read(userSettingsProvider);
    _isMale = settings.isMale;
    _weightKg = settings.weightKg;
    _heightCm = settings.heightCm;
    _ageYears = settings.ageYears;
    _selectedActivityIndex = settings.activityIndex;
    _deficitKcal = settings.deficitKcal;
    _useRecommendedState = settings.useRecommendedThresholds;

    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return null;
    return CaloriePreferences(prefs)
        .loadCalculatorSettings(
          maxActivityIndex: CalorieCalculatorMath.activityLevels.length - 1,
        )
        .sampleIntakeKcal;
  }

  void _applyRemoteUserSettings(UserSettings settings) {
    setState(() {
      _isMale = settings.isMale;
      _weightKg = settings.weightKg;
      _heightCm = settings.heightCm;
      _ageYears = settings.ageYears;
      _selectedActivityIndex = settings.activityIndex;
      _deficitKcal = settings.deficitKcal;
      _useRecommendedState = settings.useRecommendedThresholds;
      _weightController.text = trimTrailingZero(_weightKg);
      _heightController.text = _heightCm.toStringAsFixed(0);
      _ageController.text = _ageYears.toStringAsFixed(0);
      _deficitController.text = _deficitKcal.toStringAsFixed(0);
      _applyRecommendedValuesIfEnabled();
    });
  }

  Future<void> _saveCalculatorSettings({
    bool syncImmediately = false,
    bool scheduleDebounce = true,
  }) async {
    ref
        .read(lifestyleActivityIndexProvider.notifier)
        .setActivityIndex(_selectedActivityIndex);

    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs != null) {
      await CaloriePreferences(prefs).saveCalculatorSettings(
        CalorieCalculatorSettings(
          isMale: _isMale,
          weightKg: _weightKg,
          heightCm: _heightCm,
          ageYears: _ageYears,
          activityIndex: _selectedActivityIndex,
          deficitKcal: _deficitKcal,
          useRecommendedThresholds: _useRecommendedState,
          sampleIntakeKcal: _sampleIntakeKcal,
        ),
      );
    }

    _syncDebounce?.cancel();
    await ref.read(userSettingsProvider.notifier).updateSettings(
          (current) => current.copyWith(
            isMale: _isMale,
            weightKg: _weightKg,
            heightCm: _heightCm,
            ageYears: _ageYears,
            activityIndex: _selectedActivityIndex,
            deficitKcal: _deficitKcal,
            useRecommendedThresholds: _useRecommendedState,
          ),
          triggerSync: syncImmediately,
        );

    if (!syncImmediately && scheduleDebounce && SyncOrchestrator.isRuntimeAvailable) {
      _syncDebounce = Timer(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        try {
          ref.read(syncOrchestratorProvider).triggerSync();
        } catch (e) {
          AppLogger.t('CalorieConfigurePage: Debounced sync skipped: $e');
        }
      });
    }
  }

  @override
  void dispose() {
    _syncDebounce?.cancel();
    _weightController.dispose();
    _heightController.dispose();
    _ageController.dispose();
    _deficitController.dispose();
    _minGoalController.dispose();
    _maxGoalController.dispose();
    _exceededController.dispose();
    _maxScaleController.dispose();
    super.dispose();
  }

  double get _bmr => CalorieCalculatorMath.calculateBmr(
        isMale: _isMale,
        weightKg: _weightKg,
        heightCm: _heightCm,
        ageYears: _ageYears,
      );

  double get _tdee => CalorieCalculatorMath.calculateTdee(
        bmr: _bmr,
        activityIndex: _selectedActivityIndex,
      );

  double get _dailyCenter => _tdee - _deficitKcal;

  int get _rangeLow => (_dailyCenter - 100).round();

  int get _rangeHigh => (_dailyCenter + 100).round();

  void _syncConfigControllers() {
    _minGoalController.text = trimTrailingZero(_minGoal);
    _maxGoalController.text = trimTrailingZero(_maxGoal);
    _exceededController.text = trimTrailingZero(_exceeded);
    _maxScaleController.text = trimTrailingZero(_maxScale);
  }

  void _applyRecommendedValuesIfEnabled() {
    if (!_useRecommendedState) return;
    final rec = CalorieCalculatorMath.recommendedThresholds(
      rangeLow: _rangeLow,
      rangeHigh: _rangeHigh,
      tdee: _tdee,
    );

    _minGoal = rec.minGoal;
    _maxGoal = rec.maxGoal;
    _exceeded = rec.exceeded;
    _maxScale = rec.maxScale;
    _sampleIntakeKcal = _sampleIntakeKcal.clamp(0.0, _maxScale);
    _syncConfigControllers();
    _configFormKey.currentState?.validate();
  }

  void _toggleRecommendedState(bool enabled) {
    setState(() {
      _useRecommendedState = enabled;
      if (_useRecommendedState) {
        _applyRecommendedValuesIfEnabled();
      }
    });
    unawaited(_saveCalculatorSettings(syncImmediately: true));
  }

  void _resetCalculatorMetrics() {
    setState(() {
      _isMale = true;
      _weightKg = 100;
      _heightCm = 180;
      _ageYears = 29;
      _selectedActivityIndex = 0;
      _deficitKcal = 500;
      _weightController.text = '100';
      _heightController.text = '180';
      _ageController.text = '29';
      _deficitController.text = '500';
      _applyRecommendedValuesIfEnabled();
    });
    unawaited(_saveCalculatorSettings(syncImmediately: true));
  }

  void _updateNumericField({
    required String rawValue,
    required double min,
    required double max,
    required ValueChanged<double> onValid,
    bool allowNegative = false,
  }) {
    if (allowNegative && (rawValue == '-' || rawValue.isEmpty)) return;
    final parsed = double.tryParse(rawValue);
    if (parsed != null && parsed >= min && parsed <= max) {
      setState(() {
        onValid(parsed);
        _applyRecommendedValuesIfEnabled();
      });
      unawaited(_saveCalculatorSettings());
    }
  }

  void _syncSlider({
    required double value,
    required TextEditingController controller,
    required ValueChanged<double> setter,
    int decimals = 0,
  }) {
    setState(() {
      setter(value);
      controller.text = value.toStringAsFixed(decimals);
      _applyRecommendedValuesIfEnabled();
    });
    unawaited(_saveCalculatorSettings());
  }

  double? _parsePositive(String raw) {
    final value = double.tryParse(raw.trim());
    if (value == null || value.isNaN || value.isInfinite || value <= 0) {
      return null;
    }
    return value;
  }

  void _onConfigTextEdited() {
    if (_useRecommendedState) return;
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
        _sampleIntakeKcal = _sampleIntakeKcal.clamp(0.0, _maxScale);
      });
    }
    _configFormKey.currentState?.validate();
  }

  void _onGoalRangeChanged(double nextStart, double nextEnd) {
    setState(() {
      _minGoal = nextStart;
      _maxGoal = nextEnd;
      _minGoalController.text = trimTrailingZero(_minGoal);
      _maxGoalController.text = trimTrailingZero(_maxGoal);
    });
    _configFormKey.currentState?.validate();
  }

  void _onExceededChanged(double nextExceeded) {
    setState(() {
      _exceeded = nextExceeded;
      _exceededController.text = trimTrailingZero(_exceeded);
    });
    _configFormKey.currentState?.validate();
  }

  void _onMaxScaleChanged(double nextMaxScale) {
    setState(() {
      _maxScale = nextMaxScale;
      _sampleIntakeKcal = _sampleIntakeKcal.clamp(0.0, _maxScale);
      _maxScaleController.text = trimTrailingZero(_maxScale);
    });
    _configFormKey.currentState?.validate();
  }

  void _fillDefaults() {
    const defaults = CalorieConfig();
    setState(() {
      _useRecommendedState = false;
      _minGoal = defaults.minimumGoalCalories;
      _maxGoal = defaults.maximumGoalCalories;
      _exceeded = defaults.exceededCalories;
      _maxScale = defaults.maxCalories;
      _sampleIntakeKcal = _sampleIntakeKcal.clamp(0.0, _maxScale);
      _syncConfigControllers();
    });
    _configFormKey.currentState?.validate();
    unawaited(_saveCalculatorSettings(syncImmediately: true));
  }

  CalorieConfig get _draftConfig => CalorieConfig(
        tick1: _minGoal,
        tick2: _maxGoal,
        tick3: _exceeded,
        maxCalories: _maxScale,
        useRelativeTickSpacing: ref.read(relativeTickSpacingProvider),
      );

  Future<void> _onUpdatePressed() async {
    if (_isSaving) return;
    if (!(_configFormKey.currentState?.validate() ?? false)) return;

    final minGoal = _parsePositive(_minGoalController.text)!;
    final maxGoal = _parsePositive(_maxGoalController.text)!;
    final exceeded = _parsePositive(_exceededController.text)!;
    final maxScale = _parsePositive(_maxScaleController.text)!;

    setState(() => _isSaving = true);
    try {
      await _saveCalculatorSettings(scheduleDebounce: false);
      await ref.read(calorieConfigProvider.notifier).updateTargets(
            tick1: minGoal,
            tick2: maxGoal,
            tick3: exceeded,
            maxCalories: maxScale,
            applyToAllHistory: _applyScope == CalorieApplyScope.allHistory,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _applyScope == CalorieApplyScope.allHistory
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
    ref.listen<UserSettings>(userSettingsProvider, (previous, next) {
      if (previous != null && next.isCloudSynced && !next.contentEquals(previous)) {
        _applyRemoteUserSettings(next);
      }
    });

    final theme = Theme.of(context);
    final barColors = CalorieBarColors.of(context);
    final isBelowBmr = _rangeLow < _bmr.round();
    final targetColor = isBelowBmr ? barColors.danger : theme.colorScheme.primary;

    final controlsCard = CalorieCalculatorControlsCard(
      isMale: _isMale,
      weightKg: _weightKg,
      heightCm: _heightCm,
      ageYears: _ageYears,
      selectedActivityIndex: _selectedActivityIndex,
      deficitKcal: _deficitKcal,
      weightController: _weightController,
      heightController: _heightController,
      ageController: _ageController,
      deficitController: _deficitController,
      onSexChanged: (isMale) {
        setState(() {
          _isMale = isMale;
          _applyRecommendedValuesIfEnabled();
        });
        unawaited(_saveCalculatorSettings());
      },
      onWeightTextChanged: (val) => _updateNumericField(
        rawValue: val,
        min: 25,
        max: 250,
        onValid: (v) => _weightKg = v,
      ),
      onWeightSliderChanged: (val) => _syncSlider(
        value: val,
        controller: _weightController,
        setter: (v) => _weightKg = v,
        decimals: val % 1 == 0 ? 0 : 1,
      ),
      onHeightTextChanged: (val) => _updateNumericField(
        rawValue: val,
        min: 100,
        max: 250,
        onValid: (v) => _heightCm = v,
      ),
      onHeightSliderChanged: (val) => _syncSlider(
        value: val,
        controller: _heightController,
        setter: (v) => _heightCm = v,
      ),
      onAgeTextChanged: (val) => _updateNumericField(
        rawValue: val,
        min: 10,
        max: 110,
        onValid: (v) => _ageYears = v,
      ),
      onAgeSliderChanged: (val) => _syncSlider(
        value: val,
        controller: _ageController,
        setter: (v) => _ageYears = v,
      ),
      onActivityChanged: (val) {
        setState(() {
          _selectedActivityIndex = val;
          _applyRecommendedValuesIfEnabled();
        });
        unawaited(_saveCalculatorSettings());
      },
      onDeficitTextChanged: (val) => _updateNumericField(
        rawValue: val,
        min: -1000,
        max: 1500,
        allowNegative: true,
        onValid: (v) => _deficitKcal = v,
      ),
      onDeficitSliderChanged: (val) => _syncSlider(
        value: val,
        controller: _deficitController,
        setter: (v) => _deficitKcal = v,
      ),
      onDeficitChipSelected: (value) {
        setState(() {
          _deficitKcal = value;
          _deficitController.text = value.toStringAsFixed(0);
          _applyRecommendedValuesIfEnabled();
        });
        unawaited(_saveCalculatorSettings());
      },
    );

    final resultsColumn = CalorieCalculatorResultsColumn(
      rangeLow: _rangeLow,
      rangeHigh: _rangeHigh,
      bmr: _bmr,
      tdee: _tdee,
      weightKg: _weightKg,
      deficitKcal: _deficitKcal,
      isBelowBmr: isBelowBmr,
      targetColor: targetColor,
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Calorie Configure'),
        centerTitle: true,
        actions: [
          TextButton.icon(
            onPressed: _isSaving ? null : _resetCalculatorMetrics,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Reset'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Calorie Target Calculator',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 740;
                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: controlsCard),
                          const SizedBox(width: 16),
                          Expanded(flex: 2, child: resultsColumn),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        controlsCard,
                        const SizedBox(height: 16),
                        resultsColumn,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                const CalorieConversionNote(),
                const SizedBox(height: 24),
                Divider(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 16),
                _buildConfigureSection(theme),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConfigureSection(ThemeData theme) {
    final controlsLocked = _isSaving || _useRecommendedState;
    final isExceededTdee = _exceeded == _tdee.roundToDouble();

    return Form(
      key: _configFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Threshold Configuration',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Configure thresholds used across the calorie bar, heatmaps, and daily status.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: _isSaving ? null : _fillDefaults,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Defaults'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: _useRecommendedState
                    ? theme.colorScheme.primary.withValues(alpha: 0.7)
                    : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: SwitchListTile.adaptive(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              value: _useRecommendedState,
              onChanged: _isSaving ? null : _toggleRecommendedState,
              title: Text(
                'Use recommended thresholds',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                _useRecommendedState
                    ? 'Goal = ${trimTrailingZero(_minGoal)}–${trimTrailingZero(_maxGoal)} · Exceeded = ${trimTrailingZero(_exceeded)}${isExceededTdee ? ' (TDEE)' : ''} · Max = ${trimTrailingZero(_maxScale)}'
                    : 'Auto-fills Goal Range from your target range and Exceeded from maintenance.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 740;
              final preview = CaloriePreviewCard(
                draftConfig: _draftConfig,
                maxScale: _maxScale,
                sampleIntakeKcal: _sampleIntakeKcal,
                isWide: isWide,
                onSampleIntakeChanged: (val) {
                  setState(() => _sampleIntakeKcal = val);
                  unawaited(_saveCalculatorSettings());
                },
              );
              final rightStack = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CalorieThresholdsCard(
                    minGoal: _minGoal,
                    maxGoal: _maxGoal,
                    exceeded: _exceeded,
                    maxScale: _maxScale,
                    controlsLocked: controlsLocked,
                    minGoalController: _minGoalController,
                    maxGoalController: _maxGoalController,
                    exceededController: _exceededController,
                    maxScaleController: _maxScaleController,
                    parsePositive: _parsePositive,
                    onTextEdited: _onConfigTextEdited,
                    onGoalRangeChanged: _onGoalRangeChanged,
                    onExceededChanged: _onExceededChanged,
                    onMaxScaleChanged: _onMaxScaleChanged,
                    onSubmit: _onUpdatePressed,
                  ),
                  const SizedBox(height: 14),
                  _buildApplyScopeCard(theme),
                  const SizedBox(height: 16),
                  _buildActionButtons(),
                ],
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 340, child: preview),
                    const SizedBox(width: 20),
                    Expanded(child: rightStack),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  preview,
                  const SizedBox(height: 14),
                  rightStack,
                ],
              );
            },
          ),
        ],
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
        padding: const EdgeInsets.all(14),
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
            SegmentedButton<CalorieApplyScope>(
              segments: const [
                ButtonSegment<CalorieApplyScope>(
                  value: CalorieApplyScope.fromToday,
                  label: Text('From today'),
                  icon: Icon(Icons.today_rounded, size: 18),
                ),
                ButtonSegment<CalorieApplyScope>(
                  value: CalorieApplyScope.allHistory,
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
              _applyScope == CalorieApplyScope.fromToday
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
}
