import 'dart:math' as math;

enum CalorieApplyScope { fromToday, allHistory }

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

class CalorieCalculatorMath {
  const CalorieCalculatorMath._();

  static const double minThresholdGap = 50.0;

  static const List<ActivityLevel> activityLevels = [
    ActivityLevel(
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
    ActivityLevel(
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
    ActivityLevel(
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
    ActivityLevel(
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
    ActivityLevel(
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

  static double calculateBmr({
    required bool isMale,
    required double weightKg,
    required double heightCm,
    required double ageYears,
  }) {
    final base = (10 * weightKg) + (6.25 * heightCm) - (5 * ageYears);
    return isMale ? base + 5 : base - 161;
  }

  static double calculateTdee({
    required double bmr,
    required int activityIndex,
  }) {
    final clampedIndex = activityIndex.clamp(0, activityLevels.length - 1);
    return bmr * activityLevels[clampedIndex].multiplier;
  }

  static ({double minGoal, double maxGoal, double exceeded, double maxScale})
      recommendedThresholds({
    required int rangeLow,
    required int rangeHigh,
    required double tdee,
  }) {
    final recMin = math.max(100.0, rangeLow.toDouble());
    final recMax = math.max(recMin + minThresholdGap, rangeHigh.toDouble());
    final tdeeRounded = tdee.roundToDouble();
    final recExceeded = tdeeRounded >= recMax + minThresholdGap
        ? tdeeRounded
        : recMax + 250.0;
    final recMaxScale =
        (((recExceeded + 500.0) / 50.0).ceil() * 50.0).toDouble();

    return (
      minGoal: recMin,
      maxGoal: recMax,
      exceeded: recExceeded,
      maxScale: recMaxScale,
    );
  }

  static double weightDeltaForDays({
    required double deficitKcal,
    required int days,
  }) =>
      -(deficitKcal * days) / 7700.0;

  static String formatWeightDelta(double delta) {
    if (delta.abs() < 0.005) return '0.0 kg';
    final sign = delta > 0 ? '+' : '-';
    return '$sign${delta.abs().toStringAsFixed(1)} kg';
  }
}
