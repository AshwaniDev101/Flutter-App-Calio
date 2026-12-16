import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/calorie_calculator.dart';

class CalorieCalculatorControlsCard extends StatelessWidget {
  final bool isMale;
  final double weightKg;
  final double heightCm;
  final double ageYears;
  final int selectedActivityIndex;
  final double deficitKcal;

  final TextEditingController weightController;
  final TextEditingController heightController;
  final TextEditingController ageController;
  final TextEditingController deficitController;

  final ValueChanged<bool> onSexChanged;
  final ValueChanged<String> onWeightTextChanged;
  final ValueChanged<double> onWeightSliderChanged;
  final ValueChanged<String> onHeightTextChanged;
  final ValueChanged<double> onHeightSliderChanged;
  final ValueChanged<String> onAgeTextChanged;
  final ValueChanged<double> onAgeSliderChanged;
  final ValueChanged<int> onActivityChanged;
  final ValueChanged<String> onDeficitTextChanged;
  final ValueChanged<double> onDeficitSliderChanged;
  final ValueChanged<double> onDeficitChipSelected;

  const CalorieCalculatorControlsCard({
    super.key,
    required this.isMale,
    required this.weightKg,
    required this.heightCm,
    required this.ageYears,
    required this.selectedActivityIndex,
    required this.deficitKcal,
    required this.weightController,
    required this.heightController,
    required this.ageController,
    required this.deficitController,
    required this.onSexChanged,
    required this.onWeightTextChanged,
    required this.onWeightSliderChanged,
    required this.onHeightTextChanged,
    required this.onHeightSliderChanged,
    required this.onAgeTextChanged,
    required this.onAgeSliderChanged,
    required this.onActivityChanged,
    required this.onDeficitTextChanged,
    required this.onDeficitSliderChanged,
    required this.onDeficitChipSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentActivity =
        CalorieCalculatorMath.activityLevels[selectedActivityIndex];

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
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
              selected: {isMale},
              onSelectionChanged: (selection) => onSexChanged(selection.first),
            ),
            const SizedBox(height: 18),
            _buildParameterControl(
              theme: theme,
              label: 'Weight (kg)',
              controller: weightController,
              value: weightKg,
              min: 25,
              max: 250,
              divisions: 450,
              allowDecimal: true,
              onTextChanged: onWeightTextChanged,
              onSliderChanged: onWeightSliderChanged,
            ),
            const SizedBox(height: 12),
            _buildParameterControl(
              theme: theme,
              label: 'Height (cm)',
              controller: heightController,
              value: heightCm,
              min: 100,
              max: 250,
              divisions: 150,
              onTextChanged: onHeightTextChanged,
              onSliderChanged: onHeightSliderChanged,
            ),
            const SizedBox(height: 12),
            _buildParameterControl(
              theme: theme,
              label: 'Age (years)',
              controller: ageController,
              value: ageYears,
              min: 10,
              max: 110,
              divisions: 100,
              onTextChanged: onAgeTextChanged,
              onSliderChanged: onAgeSliderChanged,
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
              initialValue: selectedActivityIndex,
              isExpanded: true,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.25),
              ),
              items: List.generate(
                CalorieCalculatorMath.activityLevels.length,
                (index) {
                  final item = CalorieCalculatorMath.activityLevels[index];
                  return DropdownMenuItem(
                    value: index,
                    child: Text(
                      item.label,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                  );
                },
              ),
              onChanged: (val) {
                if (val != null) onActivityChanged(val);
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
              label: deficitKcal < 0
                  ? 'Daily Surplus (${(-deficitKcal).round()} kcal)'
                  : 'Daily Calorie Deficit (kcal)',
              controller: deficitController,
              value: deficitKcal,
              min: -1000,
              max: 1500,
              divisions: 50,
              allowNegative: true,
              onTextChanged: onDeficitTextChanged,
              onSliderChanged: onDeficitSliderChanged,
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
    final isSelected = (deficitKcal - value).abs() < 1;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: isSelected,
      onSelected: (_) => onDeficitChipSelected(value),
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
