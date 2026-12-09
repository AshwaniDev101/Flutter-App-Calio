import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/calorie_config.dart';
import '../../../core/config/user_settings.dart';
import '../../../core/helpers/progress_visuals_helper.dart';
import '../../../core/sync/sync_orchestrator.dart';
import '../../../core/theme/calorie_bar_colors.dart';
import '../../../database/shared_preference/calorie_preferences.dart';
import '../../home/widgets/calorie_bar/calorie_bar_rounded.dart';

enum _ApplyScope { fromToday, allHistory }

class _ActivityLevel {
  final String label;
  final String summary;
  final List<String> examples;
  final double multiplier;

  const _ActivityLevel({
    required this.label,
    required this.summary,
    required this.examples,
    required this.multiplier,
  });
}

class CalorieConfigurePage extends ConsumerStatefulWidget {
  const CalorieConfigurePage({super.key});

  @override
  ConsumerState<CalorieConfigurePage> createState() =>
      _CalorieConfigurePageState();
}

class _CalorieConfigurePageState extends ConsumerState<CalorieConfigurePage> {
  static const double _minGap = 50.0;

  static const List<_ActivityLevel> _activityLevels = [
    _ActivityLevel(
      label: 'Sedentary (1.2x)',
      summary:
          'Mostly sitting at a desk or home, under ~4,000 steps/day, no planned workouts.',
      examples: [
        'Desk / WFH job with minimal walking around the house',
        'Driving or riding for commutes; no gym or sports',
        'Short 10-minute casual stroll once or twice a week',
      ],
      multiplier: 1.2,
    ),
    _ActivityLevel(
      label: 'Lightly Active (1.375x)',
      summary:
          'Desk routine plus 1–3 days/week of light workouts, or ~5,000–7,500 daily steps.',
      examples: [
        'Brisk walking for 30–40 minutes, 3 days a week',
        '15–20 minutes of light jogging, 2–3 days a week',
        'Home dumbbell workout (3 sets × 10–12 reps across 4–5 exercises) 2–3 days/week',
        '15 minutes of bodyweight squats, pushups & planks, 3 days a week',
      ],
      multiplier: 1.375,
    ),
    _ActivityLevel(
      label: 'Moderately Active (1.55x)',
      summary:
          '3–5 days/week of structured 45–60 min workouts, or ~7,500–10,000+ daily steps.',
      examples: [
        '45–60 minutes of gym lifting (4–5 exercises, 3–4 sets each), 3–5 days/week',
        'Jogging or cycling at a steady pace for 30–45 minutes, 4 days/week',
        'Two shorter daily sessions (20 min dumbbells + 25 min brisk walk) 4–5 days/week',
        'Active on-your-feet job (retail, teaching, workshop) plus 1–2 workouts/week',
      ],
      multiplier: 1.55,
    ),
    _ActivityLevel(
      label: 'Very Active (1.725x)',
      summary:
          '6–7 days/week of hard training, or an active job combined with regular workouts.',
      examples: [
        '60–75 minutes of heavy strength training or intense cardio, 6 days/week',
        'Running 6–10 km or high-intensity cycling, 5–6 days/week',
        'Competitive sports practice (football, badminton, swimming) 5+ days/week',
        'Physical job (delivery, warehouse, site work) plus 3–4 gym sessions/week',
      ],
      multiplier: 1.725,
    ),
    _ActivityLevel(
      label: 'Extra Active (1.9x)',
      summary:
          'Full-time heavy physical labor plus intense daily athletic training.',
      examples: [
        'Construction, farming, or heavy manual labor 8+ hours/day + evening workouts',
        'Two-a-day athletic training (morning 10 km run + evening weight/sport session)',
        'Endurance athlete or manual tradesperson averaging 15,000–20,000+ steps daily',
      ],
      multiplier: 1.9,
    ),
  ];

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
  _ApplyScope _applyScope = _ApplyScope.fromToday;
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
        .loadCalculatorSettings(maxActivityIndex: _activityLevels.length - 1)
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

    if (!syncImmediately && scheduleDebounce && Firebase.apps.isNotEmpty) {
      _syncDebounce = Timer(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        try {
          ref.read(syncOrchestratorProvider).triggerSync();
        } catch (_) {}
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

  double get _bmr {
    final base = (10 * _weightKg) + (6.25 * _heightCm) - (5 * _ageYears);
    return _isMale ? base + 5 : base - 161;
  }

  double get _tdee => _bmr * _activityLevels[_selectedActivityIndex].multiplier;

  double get _dailyCenter => _tdee - _deficitKcal;

  int get _rangeLow => (_dailyCenter - 100).round();

  int get _rangeHigh => (_dailyCenter + 100).round();

  double _weightDeltaForDays(int days) => -(_deficitKcal * days) / 7700.0;

  String _formatDelta(double delta) {
    if (delta.abs() < 0.005) return '0.0 kg';
    final sign = delta > 0 ? '+' : '-';
    return '$sign${delta.abs().toStringAsFixed(1)} kg';
  }

  void _syncConfigControllers() {
    _minGoalController.text = trimTrailingZero(_minGoal);
    _maxGoalController.text = trimTrailingZero(_maxGoal);
    _exceededController.text = trimTrailingZero(_exceeded);
    _maxScaleController.text = trimTrailingZero(_maxScale);
  }

  /// Maps calculated Mifflin-St Jeor target range & maintenance (TDEE)
  /// into valid ordered Calio thresholds.
  void _applyRecommendedValuesIfEnabled() {
    if (!_useRecommendedState) return;
    final recMin = math.max(100.0, _rangeLow.toDouble());
    final recMax = math.max(recMin + _minGap, _rangeHigh.toDouble());
    final tdeeRounded = _tdee.roundToDouble();
    final recExceeded = tdeeRounded >= recMax + _minGap
        ? tdeeRounded
        : recMax + 250.0;
    final recMaxScale =
        (((recExceeded + 500.0) / 50.0).ceil() * 50.0).toDouble();

    _minGoal = recMin;
    _maxGoal = recMax;
    _exceeded = recExceeded;
    _maxScale = recMaxScale;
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

  ShapeBorder _cardShape(ThemeData theme, {double radius = 16}) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(
        color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
      ),
    );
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
                          Expanded(
                            flex: 3,
                            child: _buildCalculatorControlsCard(theme),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: _buildResultsColumn(
                              theme,
                              barColors,
                              isBelowBmr,
                              targetColor,
                            ),
                          ),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        _buildCalculatorControlsCard(theme),
                        const SizedBox(height: 16),
                        _buildResultsColumn(
                          theme,
                          barColors,
                          isBelowBmr,
                          targetColor,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                _buildConversionNote(theme),
                const SizedBox(height: 24),
                Divider(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 16),
                _buildConfigureSection(theme, barColors),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConfigureSection(ThemeData theme, CalorieBarColors barColors) {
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
              final preview = _buildPreviewCard(theme, barColors, isWide);
              final rightStack = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildThresholdsCard(theme, barColors, controlsLocked),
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

  Widget _buildPreviewCard(
    ThemeData theme,
    CalorieBarColors barColors,
    bool isWide,
  ) {
    final relativeTickSpacing = ref.watch(relativeTickSpacingProvider);
    final maxScale = math.max(100.0, _maxScale);
    final clampedSample = _sampleIntakeKcal.clamp(0.0, maxScale);
    final resolvedConfig = _draftConfig
        .copyWith(useRelativeTickSpacing: relativeTickSpacing)
        .withColors(barColors);
    final activeColor = resolvedConfig.colorForValue(clampedSample);
    final statusLabel = resolvedConfig.categoryLabelFor(clampedSample);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      shape: _cardShape(theme, radius: 18),
      child: Padding(
        padding: EdgeInsets.all(isWide ? 18 : 14),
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
              current: clampedSample,
              config: resolvedConfig.copyWith(animationDuration: Duration.zero),
              size: isWide ? 240 : 210,
              isWideLayout: isWide,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: activeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: activeColor.withValues(alpha: 0.4)),
              ),
              child: Text(
                statusLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Sample Logged Intake',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${clampedSample.round()} kcal',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: activeColor,
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: activeColor,
                inactiveTrackColor: theme.colorScheme.surfaceContainerHighest,
                thumbColor: activeColor,
                overlayColor: activeColor.withValues(alpha: 0.16),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              ),
              child: Slider(
                key: const ValueKey('sample_intake_slider'),
                value: clampedSample,
                min: 0,
                max: maxScale,
                onChanged: (v) {
                  setState(() => _sampleIntakeKcal = v.roundToDouble());
                  unawaited(_saveCalculatorSettings());
                },
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Relative Tick Spacing',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Switch(
                  key: const ValueKey('preview_relative_tick_spacing_switch'),
                  value: relativeTickSpacing,
                  onChanged: (value) {
                    ref
                        .read(relativeTickSpacingProvider.notifier)
                        .setRelativeTickSpacing(value);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThresholdsCard(
    ThemeData theme,
    CalorieBarColors barColors,
    bool controlsLocked,
  ) {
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
      shape: _cardShape(theme, radius: 18),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                    enabled: !controlsLocked,
                    onChanged: (_) => _onConfigTextEdited(),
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
                    enabled: !controlsLocked,
                    onChanged: (_) => _onConfigTextEdited(),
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
                onChanged: controlsLocked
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
                    enabled: !controlsLocked,
                    onChanged: (_) => _onConfigTextEdited(),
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
                    enabled: !controlsLocked,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => _onConfigTextEdited(),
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
                      onChanged: controlsLocked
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
                      onChanged: controlsLocked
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
      shape: _cardShape(theme, radius: 18),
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

  Widget _buildResultsColumn(
    ThemeData theme,
    CalorieBarColors barColors,
    bool isBelowBmr,
    Color targetColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: _cardShape(theme),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DAILY DIET TARGET RANGE (±100 KCAL)',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        '$_rangeLow–$_rangeHigh',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: targetColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'kcal / day',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                if (isBelowBmr) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: barColors.danger.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: barColors.danger.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: barColors.danger,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Low end of range is below your BMR. Increase daily activity rather than dropping below BMR.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildProjectionsCard(theme, barColors),
        const SizedBox(height: 12),
        _buildExplainedMetricCard(
          theme: theme,
          title: 'BMR (Organ Baseline)',
          value: '${_bmr.round()} kcal',
          badgeText: 'Min daily floor',
          badgeColor: barColors.warning,
          description:
              'Minimum kcal your body needs at rest for vital organs. Going below this daily is over-dieting—increase daily activity instead of dropping below this floor.',
        ),
        const SizedBox(height: 12),
        _buildExplainedMetricCard(
          theme: theme,
          title: 'TDEE (Maintenance Ceiling)',
          value: '${_tdee.round()} kcal',
          badgeText: 'Weight-steady cap',
          badgeColor: barColors.success,
          description:
              'Daily kcal cap to maintain your current weight with your chosen lifestyle. Eating above TDEE regularly increases weight; eating below creates a deficit.',
        ),
      ],
    );
  }

  Widget _buildExplainedMetricCard({
    required ThemeData theme,
    required String title,
    required String value,
    required String badgeText,
    required Color badgeColor,
    required String description,
  }) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: _cardShape(theme),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: badgeColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    badgeText,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectionsCard(ThemeData theme, CalorieBarColors barColors) {
    final milestones = [
      (label: '1 Week', days: 7),
      (label: '1 Month', days: 30),
      (label: '3 Months', days: 90),
      (label: '6 Months', days: 180),
      (label: '12 Months', days: 365),
    ];

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: _cardShape(theme),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'EXPECTED PACE & PROJECTION',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Change → Est. Weight',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...List.generate(milestones.length, (index) {
              final item = milestones[index];
              final delta = _weightDeltaForDays(item.days);
              final projectedWeight = (_weightKg + delta).clamp(30.0, 300.0);
              final deltaColor = delta < -0.005
                  ? barColors.success
                  : delta > 0.005
                      ? barColors.warning
                      : theme.colorScheme.onSurfaceVariant;

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == milestones.length - 1 ? 0 : 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        item.label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        item.days == 7
                            ? '${delta >= 0 ? "+" : "-"}${delta.abs().toStringAsFixed(2)} kg'
                            : _formatDelta(delta),
                        textAlign: TextAlign.right,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: deltaColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant
                              .withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        '${projectedWeight.toStringAsFixed(1)} kg',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            Divider(
              height: 22,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
            Text(
              'Linear estimate (7,700 kcal/kg). Actual long-term loss slows slightly as BMR drops with weight—recalculate every 5 kg.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversionNote(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 6,
        children: [
          Text(
            'Reference Energy Equivalents (Body Fat):',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '500 g ≈ 3,850 kcal  •  1 kg ≈ 7,700 kcal',
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculatorControlsCard(ThemeData theme) {
    final currentActivity = _activityLevels[_selectedActivityIndex];

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: _cardShape(theme),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '1. Body Metrics',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: true,
                  label: Text('Male (+5)'),
                  icon: Icon(Icons.male_rounded),
                ),
                ButtonSegment(
                  value: false,
                  label: Text('Female (-161)'),
                  icon: Icon(Icons.female_rounded),
                ),
              ],
              selected: {_isMale},
              onSelectionChanged: (selection) {
                setState(() {
                  _isMale = selection.first;
                  _applyRecommendedValuesIfEnabled();
                });
                unawaited(_saveCalculatorSettings());
              },
            ),
            const SizedBox(height: 18),
            _buildParameterControl(
              theme: theme,
              label: 'Weight (kg)',
              controller: _weightController,
              value: _weightKg,
              min: 25,
              max: 250,
              divisions: 450,
              allowDecimal: true,
              onTextChanged: (val) => _updateNumericField(
                rawValue: val,
                min: 25,
                max: 250,
                onValid: (v) => _weightKg = v,
              ),
              onSliderChanged: (val) => _syncSlider(
                value: val,
                controller: _weightController,
                setter: (v) => _weightKg = v,
                decimals: val % 1 == 0 ? 0 : 1,
              ),
            ),
            const SizedBox(height: 12),
            _buildParameterControl(
              theme: theme,
              label: 'Height (cm)',
              controller: _heightController,
              value: _heightCm,
              min: 100,
              max: 250,
              divisions: 150,
              onTextChanged: (val) => _updateNumericField(
                rawValue: val,
                min: 100,
                max: 250,
                onValid: (v) => _heightCm = v,
              ),
              onSliderChanged: (val) => _syncSlider(
                value: val,
                controller: _heightController,
                setter: (v) => _heightCm = v,
              ),
            ),
            const SizedBox(height: 12),
            _buildParameterControl(
              theme: theme,
              label: 'Age (years)',
              controller: _ageController,
              value: _ageYears,
              min: 10,
              max: 110,
              divisions: 100,
              onTextChanged: (val) => _updateNumericField(
                rawValue: val,
                min: 10,
                max: 110,
                onValid: (v) => _ageYears = v,
              ),
              onSliderChanged: (val) => _syncSlider(
                value: val,
                controller: _ageController,
                setter: (v) => _ageYears = v,
              ),
            ),
            Divider(
              height: 28,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
            Text(
              '2. Lifestyle Multiplier',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _selectedActivityIndex,
              isExpanded: true,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.25),
              ),
              items: List.generate(_activityLevels.length, (index) {
                final item = _activityLevels[index];
                return DropdownMenuItem(
                  value: index,
                  child: Text(
                    item.label,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                );
              }),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedActivityIndex = val;
                    _applyRecommendedValuesIfEnabled();
                  });
                  unawaited(_saveCalculatorSettings());
                }
              },
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentActivity.summary,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Examples that count for this level:',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...currentActivity.examples.map(
                    (ex) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '•  ',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              ex,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 28,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
            _buildParameterControl(
              theme: theme,
              label: _deficitKcal < 0
                  ? 'Daily Surplus (${(-_deficitKcal).round()} kcal)'
                  : 'Daily Calorie Deficit (kcal)',
              controller: _deficitController,
              value: _deficitKcal,
              min: -1000,
              max: 1500,
              divisions: 50,
              allowNegative: true,
              onTextChanged: (val) => _updateNumericField(
                rawValue: val,
                min: -1000,
                max: 1500,
                allowNegative: true,
                onValid: (v) => _deficitKcal = v,
              ),
              onSliderChanged: (val) => _syncSlider(
                value: val,
                controller: _deficitController,
                setter: (v) => _deficitKcal = v,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildDeficitChip('Maintain (0)', 0),
                _buildDeficitChip('Mild (-250)', 250),
                _buildDeficitChip('Standard (-500)', 500),
                _buildDeficitChip('Aggressive (-750)', 750),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeficitChip(String label, double value) {
    final isSelected = (_deficitKcal - value).abs() < 1;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: isSelected,
      onSelected: (_) {
        setState(() {
          _deficitKcal = value;
          _deficitController.text = value.toStringAsFixed(0);
          _applyRecommendedValuesIfEnabled();
        });
        unawaited(_saveCalculatorSettings());
      },
    );
  }

  Widget _buildParameterControl({
    required ThemeData theme,
    required String label,
    required TextEditingController controller,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<String> onTextChanged,
    required ValueChanged<double> onSliderChanged,
    bool allowDecimal = false,
    bool allowNegative = false,
  }) {
    final regexPattern = allowNegative
        ? (allowDecimal ? r'^-?\d*\.?\d*' : r'^-?\d*')
        : (allowDecimal ? r'^\d*\.?\d*' : r'^\d*');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            SizedBox(
              width: 96,
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: allowDecimal,
                  signed: allowNegative,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(regexPattern)),
                ],
                textAlign: TextAlign.right,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.25),
                ),
                onChanged: onTextChanged,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onSliderChanged,
        ),
      ],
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
