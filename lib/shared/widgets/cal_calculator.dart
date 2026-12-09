import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const CalorieCalculatorApp());
}

enum _ApplyScope { fromToday, allHistory }

String _trimTrailingZero(double value) {
  final fixed = value.toStringAsFixed(2);
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

class CalorieCalculatorApp extends StatelessWidget {
  const CalorieCalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Slate dark palette with warm amber accents
    const surfaceBg = Color(0xFF0F172A);
    const cardBg = Color(0xFF1E293B);
    const accentAmber = Color(0xFFF59E0B);

    return MaterialApp(
      title: 'Calorie Target Calculator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: surfaceBg,
        colorScheme: const ColorScheme.dark(
          primary: accentAmber,
          secondary: Color(0xFF38BDF8),
          surface: cardBg,
          onSurface: Color(0xFFF8FAFC),
          onPrimary: Color(0xFF0F172A),
        ),
        cardTheme: CardThemeData(
          color: cardBg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFF334155)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surfaceBg,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF334155)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF334155)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: accentAmber, width: 1.5),
          ),
        ),
      ),
      home: const CaloriePlaygroundScreen(),
    );
  }
}

class ActivityLevel {
  final String label;
  final String summary;
  final List<String> examples;
  final double multiplier;

  const ActivityLevel({
    required this.label,
    required this.summary,
    required this.examples,
    required this.multiplier,
  });
}

class CaloriePlaygroundScreen extends StatefulWidget {
  const CaloriePlaygroundScreen({super.key});

  @override
  State<CaloriePlaygroundScreen> createState() => _CaloriePlaygroundScreenState();
}

class _CaloriePlaygroundScreenState extends State<CaloriePlaygroundScreen> {
  static const double _minGap = 50.0;

  static const List<ActivityLevel> _activityLevels = [
    ActivityLevel(
      label: 'Sedentary (1.2x)',
      summary: 'Mostly sitting at a desk or home, under ~4,000 steps/day, no planned workouts.',
      examples: [
        'Desk / WFH job with minimal walking around the house',
        'Driving or riding for commutes; no gym or sports',
        'Short 10-minute casual stroll once or twice a week',
      ],
      multiplier: 1.2,
    ),
    ActivityLevel(
      label: 'Lightly Active (1.375x)',
      summary: 'Desk routine plus 1–3 days/week of light workouts, or ~5,000–7,500 daily steps.',
      examples: [
        'Brisk walking for 30–40 minutes, 3 days a week',
        '15–20 minutes of light jogging, 2–3 days a week',
        'Home dumbbell workout (3 sets × 10–12 reps across 4–5 exercises) 2–3 days/week',
        '15 minutes of bodyweight squats, pushups & planks, 3 days a week',
      ],
      multiplier: 1.375,
    ),
    ActivityLevel(
      label: 'Moderately Active (1.55x)',
      summary: '3–5 days/week of structured 45–60 min workouts, or ~7,500–10,000+ daily steps.',
      examples: [
        '45–60 minutes of gym lifting (4–5 exercises, 3–4 sets each), 3–5 days/week',
        'Jogging or cycling at a steady pace for 30–45 minutes, 4 days/week',
        'Two shorter daily sessions (e.g., 20 min morning dumbbells + 25 min evening brisk walk) 4–5 days/week',
        'Active on-your-feet job (retail, teaching, workshop) plus 1–2 workouts/week',
      ],
      multiplier: 1.55,
    ),
    ActivityLevel(
      label: 'Very Active (1.725x)',
      summary: '6–7 days/week of hard, sweaty training, or an active job combined with regular workouts.',
      examples: [
        '60–75 minutes of heavy strength training or intense cardio, 6 days/week',
        'Running 6–10 km or high-intensity cycling, 5–6 days/week',
        'Competitive sports practice (football, badminton, swimming) 5+ days/week',
        'Physical job (delivery, warehouse, site work) plus 3–4 gym sessions/week',
      ],
      multiplier: 1.725,
    ),
    ActivityLevel(
      label: 'Extra Active (1.9x)',
      summary: 'Full-time heavy physical labor plus intense daily athletic training.',
      examples: [
        'Construction, farming, or heavy manual labor 8+ hours/day + evening workouts',
        'Two-a-day athletic training (e.g., morning 10 km run + evening weight/sport session)',
        'Endurance athlete or manual tradesperson averaging 15,000–20,000+ steps daily',
      ],
      multiplier: 1.9,
    ),
  ];

  // Top calculator state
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

  // Bottom configuration section state
  final _configFormKey = GlobalKey<FormState>();
  bool _useRecommendedState = false;
  _ApplyScope _applyScope = _ApplyScope.fromToday;
  bool _isSaving = false;
  double _sampleIntakeKcal = 1850;

  late double _minGoal;
  late double _maxGoal;
  late double _exceeded;
  late double _maxScale;

  late final TextEditingController _minGoalController;
  late final TextEditingController _maxGoalController;
  late final TextEditingController _exceededController;
  late final TextEditingController _maxScaleController;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(text: _weightKg.toStringAsFixed(0));
    _heightController = TextEditingController(text: _heightCm.toStringAsFixed(0));
    _ageController = TextEditingController(text: _ageYears.toStringAsFixed(0));
    _deficitController = TextEditingController(text: _deficitKcal.toStringAsFixed(0));

    _minGoal = 1782;
    _maxGoal = 1982;
    _exceeded = 1985;
    _maxScale = 2382;

    _minGoalController = TextEditingController(text: _trimTrailingZero(_minGoal));
    _maxGoalController = TextEditingController(text: _trimTrailingZero(_maxGoal));
    _exceededController = TextEditingController(text: _trimTrailingZero(_exceeded));
    _maxScaleController = TextEditingController(text: _trimTrailingZero(_maxScale));
  }

  @override
  void dispose() {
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
    _minGoalController.text = _trimTrailingZero(_minGoal);
    _maxGoalController.text = _trimTrailingZero(_maxGoal);
    _exceededController.text = _trimTrailingZero(_exceeded);
    _maxScaleController.text = _trimTrailingZero(_maxScale);
  }

  // Maps recommended values into the configure thresholds and keeps scale/exceeded valid
  void _applyRecommendedValuesIfEnabled() {
    if (!_useRecommendedState) return;
    final recMin = math.max(50.0, _rangeLow.toDouble());
    final recMax = math.max(recMin + _minGap, _rangeHigh.toDouble());
    final recExceeded = math.max(recMax + _minGap, _bmr.roundToDouble());
    final recMaxScale = math.max(recExceeded + _minGap, _tdee.roundToDouble());

    _minGoal = recMin;
    _maxGoal = recMax;
    _exceeded = recExceeded;
    _maxScale = recMaxScale;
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
      });
    }
    _configFormKey.currentState?.validate();
  }

  void _onGoalRangeChanged(double nextStart, double nextEnd) {
    setState(() {
      _minGoal = nextStart;
      _maxGoal = nextEnd;
      _minGoalController.text = _trimTrailingZero(_minGoal);
      _maxGoalController.text = _trimTrailingZero(_maxGoal);
    });
    _configFormKey.currentState?.validate();
  }

  void _onExceededChanged(double nextExceeded) {
    setState(() {
      _exceeded = nextExceeded;
      _exceededController.text = _trimTrailingZero(_exceeded);
    });
    _configFormKey.currentState?.validate();
  }

  void _onMaxScaleChanged(double nextMaxScale) {
    setState(() {
      _maxScale = nextMaxScale;
      _maxScaleController.text = _trimTrailingZero(_maxScale);
    });
    _configFormKey.currentState?.validate();
  }

  void _fillDefaults() {
    setState(() {
      _useRecommendedState = false;
      _minGoal = 1782;
      _maxGoal = 1982;
      _exceeded = 1985;
      _maxScale = 2382;
      _syncConfigControllers();
    });
    _configFormKey.currentState?.validate();
  }

  Future<void> _onUpdatePressed() async {
    if (_isSaving) return;
    if (!(_configFormKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _applyScope == _ApplyScope.allHistory
              ? 'Calorie bar thresholds staged for all history (${_trimTrailingZero(_minGoal)}–${_trimTrailingZero(_maxGoal)} kcal)'
              : 'Calorie bar thresholds staged from today onward (${_trimTrailingZero(_minGoal)}–${_trimTrailingZero(_maxGoal)} kcal)',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBelowBmr = _rangeLow < _bmr.round();
    final targetColor = isBelowBmr ? const Color(0xFFEF4444) : const Color(0xFFF59E0B);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: const Text(
          'Mifflin-St Jeor Calorie Playground',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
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
            },
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Reset'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 740;
                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: _buildControlsColumn()),
                          const SizedBox(width: 16),
                          Expanded(flex: 2, child: _buildResultsColumn(isBelowBmr, targetColor)),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        _buildControlsColumn(),
                        const SizedBox(height: 16),
                        _buildResultsColumn(isBelowBmr, targetColor),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                _buildBottomConversionNote(),
                const SizedBox(height: 24),
                const Divider(color: Color(0xFF334155)),
                const SizedBox(height: 16),
                _buildConfigureSection(Theme.of(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConfigureSection(ThemeData theme) {
    final controlsLocked = _isSaving || _useRecommendedState;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _configFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Calorie Configure',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Tune target goal range, BMR exceeded threshold, and daily scale ceiling.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _useRecommendedState
                        ? const Color(0xFFF59E0B).withOpacity(0.6)
                        : const Color(0xFF334155),
                  ),
                ),
                child: SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _useRecommendedState,
                  onChanged: _isSaving ? null : _toggleRecommendedState,
                  title: const Text(
                    'Use Recommended state',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text(
                    _useRecommendedState
                        ? 'Min/Max Goal = $_rangeLow–$_rangeHigh · Exceeded (BMR) = ${_bmr.round()} · Max Scale (TDEE) = ${_tdee.round()}'
                        : 'Locks & fills fields from Target Range (Min/Max Goal), BMR (Exceeded), and TDEE (Max Scale).',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 740;
                  final preview = _buildPreviewCard(theme, isWide);
                  final rightStack = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildThresholdsCard(theme, controlsLocked),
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
                        SizedBox(width: 310, child: preview),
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
        ),
      ),
    );
  }

  Widget _buildPreviewCard(ThemeData theme, bool isWide) {
    return Container(
      padding: EdgeInsets.all(isWide ? 18 : 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        children: [
          const Text(
            'Preview',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 12),
          _CalorieArcPreview(
            current: _sampleIntakeKcal,
            minGoal: _minGoal,
            maxGoal: _maxGoal,
            exceeded: _exceeded,
            maxScale: _maxScale,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Sample Logged Intake',
                style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
              ),
              Text(
                '${_sampleIntakeKcal.round()} kcal',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
          Slider(
            value: _sampleIntakeKcal.clamp(0.0, math.max(1000.0, _maxScale)),
            min: 0,
            max: math.max(1000.0, _maxScale),
            onChanged: (v) => setState(() => _sampleIntakeKcal = v),
          ),
        ],
      ),
    );
  }

  Widget _buildThresholdsCard(ThemeData theme, bool controlsLocked) {
    const underColor = Color(0xFF38BDF8);
    const successColor = Color(0xFF22C55E);
    const warningColor = Color(0xFFF59E0B);
    const dangerColor = Color(0xFFEF4444);

    final goalMinBound = _minGoal < 400 ? 0.0 : 400.0;
    final goalMaxBound = math.max(goalMinBound + 200.0, _exceeded - _minGap);
    final goalStart = _minGoal.clamp(goalMinBound, goalMaxBound);
    final goalEnd = _maxGoal.clamp(goalStart, goalMaxBound);
    final goalSpan = goalMaxBound - goalMinBound;
    final goalDivisions = goalSpan >= 50 ? (goalSpan / 25).round().clamp(1, 300) : null;

    final exceededMinBound = _maxGoal + _minGap;
    final exceededMaxBound = math.max(exceededMinBound + 100.0, _maxScale - _minGap);
    final exceededVal = _exceeded.clamp(exceededMinBound, exceededMaxBound);
    final exceededSpan = exceededMaxBound - exceededMinBound;
    final exceededDivisions =
    exceededSpan >= 50 ? (exceededSpan / 25).round().clamp(1, 300) : null;

    final scaleMinBound = _exceeded + _minGap;
    final scaleMaxBound = math.max(scaleMinBound + 500.0, math.max(5000.0, _maxScale));
    final scaleVal = _maxScale.clamp(scaleMinBound, scaleMaxBound);
    final scaleSpan = scaleMaxBound - scaleMinBound;
    final scaleDivisions = scaleSpan >= 50 ? (scaleSpan / 50).round().clamp(1, 300) : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF334155)),
      ),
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
                  accentColor: underColor,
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
                  accentColor: successColor,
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
              activeTrackColor: successColor,
              inactiveTrackColor: const Color(0xFF334155),
              thumbColor: successColor,
              overlayColor: successColor.withOpacity(0.16),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: RangeSlider(
              key: const ValueKey('goal_range_slider'),
              values: RangeValues(goalStart, goalEnd),
              min: goalMinBound,
              max: goalMaxBound,
              divisions: goalDivisions,
              labels: RangeLabels(
                '${_trimTrailingZero(goalStart)} kcal',
                '${_trimTrailingZero(goalEnd)} kcal',
              ),
              onChanged: controlsLocked
                  ? null
                  : (values) {
                double snap(double v) => (v / 25).round() * 25.0;
                var nextStart = snap(values.start).clamp(goalMinBound, goalMaxBound);
                var nextEnd = snap(values.end).clamp(goalMinBound, goalMaxBound);

                if (nextEnd - nextStart < _minGap) {
                  final startMovedMore =
                      (nextStart - _minGoal).abs() > (nextEnd - _maxGoal).abs();
                  if (startMovedMore) {
                    nextStart = (nextEnd - _minGap).clamp(goalMinBound, goalMaxBound);
                    if (nextEnd - nextStart < _minGap) {
                      nextEnd = (nextStart + _minGap).clamp(goalMinBound, goalMaxBound);
                    }
                  } else {
                    nextEnd = (nextStart + _minGap).clamp(goalMinBound, goalMaxBound);
                    if (nextEnd - nextStart < _minGap) {
                      nextStart = (nextEnd - _minGap).clamp(goalMinBound, goalMaxBound);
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
                  accentColor: warningColor,
                  enabled: !controlsLocked,
                  onChanged: (_) => _onConfigTextEdited(),
                  validator: (value) {
                    final excVal = _parsePositive(value ?? '');
                    if (excVal == null) return 'Enter > 0';
                    final maxVal = _parsePositive(_maxGoalController.text);
                    if (maxVal != null && excVal <= maxVal) {
                      return 'Must be > Max Goal';
                    }
                    final scaleVal = _parsePositive(_maxScaleController.text);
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
                  accentColor: dangerColor,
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
                    activeTrackColor: warningColor,
                    inactiveTrackColor: const Color(0xFF334155),
                    thumbColor: warningColor,
                    overlayColor: warningColor.withOpacity(0.16),
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                  ),
                  child: Slider(
                    key: const ValueKey('exceeded_slider'),
                    value: exceededVal,
                    min: exceededMinBound,
                    max: exceededMaxBound,
                    divisions: exceededDivisions,
                    label: '${_trimTrailingZero(exceededVal)} kcal',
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
                    activeTrackColor: dangerColor,
                    inactiveTrackColor: const Color(0xFF334155),
                    thumbColor: dangerColor,
                    overlayColor: dangerColor.withOpacity(0.16),
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                  ),
                  child: Slider(
                    key: const ValueKey('max_scale_slider'),
                    value: scaleVal,
                    min: scaleMinBound,
                    max: scaleMaxBound,
                    divisions: scaleDivisions,
                    label: '${_trimTrailingZero(scaleVal)} kcal',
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
    );
  }

  Widget _buildApplyScopeCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Apply Changes To',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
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
            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _isSaving ? null : _fillDefaults,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Reset Thresholds'),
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

  Widget _buildResultsColumn(bool isBelowBmr, Color targetColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DAILY DIET TARGET RANGE (±100 KCAL)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: Color(0xFF94A3B8),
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
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          color: targetColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'kcal / day',
                      style: TextStyle(fontSize: 15, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
                if (isBelowBmr) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withOpacity(0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.5)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 20),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Low end of range is below your BMR. This leans into over-dieting—increase daily exercise rather than dropping below BMR.',
                            style: TextStyle(fontSize: 12, color: Color(0xFFFCA5A5)),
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
        _buildProjectionsCard(),
        const SizedBox(height: 12),
        _buildExplainedMetricCard(
          title: 'BMR (Organ Baseline)',
          value: '${_bmr.round()} kcal',
          badgeText: 'Min daily floor',
          badgeColor: const Color(0xFFF59E0B),
          description:
          'Minimum kcal your body needs at rest for vital organs. Going below this daily is over-dieting—it reduces muscle, slows metabolism, and makes fat loss harder. Increase daily exercise instead of dropping below this number.',
        ),
        const SizedBox(height: 12),
        _buildExplainedMetricCard(
          title: 'TDEE (Maintenance Ceiling)',
          value: '${_tdee.round()} kcal',
          badgeText: 'Weight-steady cap',
          badgeColor: const Color(0xFF38BDF8),
          description:
          'Roughly the daily kcal cap to stay at your current weight with your chosen lifestyle. Eating more than TDEE regularly will increase your weight; eating below it creates a deficit.',
        ),
      ],
    );
  }

  Widget _buildExplainedMetricCard({
    required String title,
    required String value,
    required String badgeText,
    required Color badgeColor,
    required String description,
  }) {
    return Card(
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
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFF8FAFC),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: badgeColor.withOpacity(0.45)),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFFCBD5E1),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectionsCard() {
    final milestones = [
      (label: '1 Week', days: 7),
      (label: '1 Month', days: 30),
      (label: '3 Months', days: 90),
      (label: '6 Months', days: 180),
      (label: '12 Months', days: 365),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'EXPECTED PACE & PROJECTION',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                Text(
                  'Change → Est. Weight',
                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...List.generate(milestones.length, (index) {
              final item = milestones[index];
              final delta = _weightDeltaForDays(item.days);
              final projectedWeight = (_weightKg + delta).clamp(30.0, 300.0);
              final deltaColor = delta < -0.005
                  ? const Color(0xFF38BDF8)
                  : delta > 0.005
                  ? const Color(0xFFF59E0B)
                  : const Color(0xFF94A3B8);

              return Padding(
                padding: EdgeInsets.only(bottom: index == milestones.length - 1 ? 0 : 10),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFE2E8F0),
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
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: deltaColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF334155)),
                      ),
                      child: Text(
                        '${projectedWeight.toStringAsFixed(1)} kg',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFF8FAFC),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const Divider(height: 22, color: Color(0xFF334155)),
            const Text(
              'Note: Linear estimate (7,700 kcal/kg). Actual long-term loss slows slightly as BMR drops with weight—recalculate every 5 kg.',
              style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8), height: 1.35),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomConversionNote() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.75),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: const Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 6,
        children: [
          Text(
            'Reference Energy Equivalents (Body Fat):',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFFCBD5E1),
            ),
          ),
          Text(
            '500 g body weight ≈ 3,850 kcal   •   1 kg body weight ≈ 7,700 kcal',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFFF59E0B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsColumn() {
    final currentActivity = _activityLevels[_selectedActivityIndex];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '1. Body Metrics',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Male (+5)'), icon: Icon(Icons.male)),
                ButtonSegment(value: false, label: Text('Female (-161)'), icon: Icon(Icons.female)),
              ],
              selected: {_isMale},
              onSelectionChanged: (selection) {
                setState(() {
                  _isMale = selection.first;
                  _applyRecommendedValuesIfEnabled();
                });
              },
            ),
            const SizedBox(height: 18),
            _buildParameterControl(
              label: 'Weight (kg)',
              controller: _weightController,
              value: _weightKg,
              min: 35,
              max: 200,
              divisions: 330,
              allowDecimal: true,
              onTextChanged: (val) => _updateNumericField(
                rawValue: val,
                min: 35,
                max: 200,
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
              label: 'Height (cm)',
              controller: _heightController,
              value: _heightCm,
              min: 120,
              max: 230,
              divisions: 110,
              onTextChanged: (val) => _updateNumericField(
                rawValue: val,
                min: 120,
                max: 230,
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
              label: 'Age (years)',
              controller: _ageController,
              value: _ageYears,
              min: 15,
              max: 90,
              divisions: 75,
              onTextChanged: (val) => _updateNumericField(
                rawValue: val,
                min: 15,
                max: 90,
                onValid: (v) => _ageYears = v,
              ),
              onSliderChanged: (val) => _syncSlider(
                value: val,
                controller: _ageController,
                setter: (v) => _ageYears = v,
              ),
            ),
            const Divider(height: 28, color: Color(0xFF334155)),
            const Text(
              '2. Lifestyle Multiplier',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              value: _selectedActivityIndex,
              dropdownColor: const Color(0xFF1E293B),
              items: List.generate(_activityLevels.length, (index) {
                final item = _activityLevels[index];
                return DropdownMenuItem(
                  value: index,
                  child: Text(item.label, style: const TextStyle(fontSize: 14)),
                );
              }),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedActivityIndex = val;
                    _applyRecommendedValuesIfEnabled();
                  });
                }
              },
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentActivity.summary,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE2E8F0),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Examples that count for this level:',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...currentActivity.examples.map(
                        (ex) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '•  ',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFFF59E0B),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              ex,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFFCBD5E1),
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
            const Divider(height: 28, color: Color(0xFF334155)),
            _buildParameterControl(
              label: 'Daily Calorie Deficit (kcal)',
              controller: _deficitController,
              value: _deficitKcal,
              min: -500,
              max: 1100,
              divisions: 32,
              allowNegative: true,
              onTextChanged: (val) => _updateNumericField(
                rawValue: val,
                min: -500,
                max: 1100,
                allowNegative: true,
                onValid: (v) => _deficitKcal = v,
              ),
              onSliderChanged: (val) => _syncSlider(
                value: val,
                controller: _deficitController,
                setter: (v) => _deficitKcal = v,
              ),
            ),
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
      },
    );
  }

  Widget _buildParameterControl({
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
                style: const TextStyle(fontSize: 13, color: Color(0xFFCBD5E1)),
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
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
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
      ),
      validator: validator,
    );
  }
}

class _CalorieArcPreview extends StatelessWidget {
  final double current;
  final double minGoal;
  final double maxGoal;
  final double exceeded;
  final double maxScale;

  const _CalorieArcPreview({
    required this.current,
    required this.minGoal,
    required this.maxGoal,
    required this.exceeded,
    required this.maxScale,
  });

  @override
  Widget build(BuildContext context) {
    final safeMax = math.max(maxScale, 100.0);
    final ratio = (current / safeMax).clamp(0.0, 1.0);

    Color statusColor;
    String statusLabel;
    if (current < minGoal) {
      statusColor = const Color(0xFF38BDF8);
      statusLabel = 'Below Min Goal';
    } else if (current <= maxGoal) {
      statusColor = const Color(0xFF22C55E);
      statusLabel = 'In Target Range';
    } else if (current <= exceeded) {
      statusColor = const Color(0xFFF59E0B);
      statusLabel = 'Above Goal (Under BMR)';
    } else {
      statusColor = const Color(0xFFEF4444);
      statusLabel = 'Exceeded BMR';
    }

    return SizedBox(
      height: 145,
      child: CustomPaint(
        painter: _ArcPainter(
          ratio: ratio,
          activeColor: statusColor,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              '${current.round()} kcal',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFFF8FAFC),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              statusLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double ratio;
  final Color activeColor;

  _ArcPainter({required this.ratio, required this.activeColor});

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final radius = math.min(size.width / 2, size.height) - strokeWidth;
    final center = Offset(size.width / 2, size.height - 16);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final bgPaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fgPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, math.pi, math.pi, false, bgPaint);
    canvas.drawArc(rect, math.pi, math.pi * ratio, false, fgPaint);
  }

  @override
  bool shouldRepaint(covariant _ArcPainter oldDelegate) {
    return oldDelegate.ratio != ratio || oldDelegate.activeColor != activeColor;
  }
}