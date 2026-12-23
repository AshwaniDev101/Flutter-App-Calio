import 'package:flutter/material.dart';

/// Semantic status colors (success / warning) calibrated for each app theme.
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;

  const AppStatusColors({
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
  });

  /// Retrieves the active theme's [AppStatusColors] extension or a brightness-matched fallback.
  static AppStatusColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppStatusColors>() ??
        (theme.brightness == Brightness.dark
            ? AppStatusColors.dark()
            : AppStatusColors.light());
  }

  factory AppStatusColors.light() => const AppStatusColors(
        warning: Color(0xFFB45309),
        warningContainer: Color(0xFFFEF3C7),
        onWarningContainer: Color(0xFF78350F),
        success: Color(0xFF15803D),
        onSuccess: Color(0xFFFFFFFF),
        successContainer: Color(0xFFDCFCE7),
        onSuccessContainer: Color(0xFF14532D),
      );

  factory AppStatusColors.dark() => const AppStatusColors(
        warning: Color(0xFFFBBF24),
        warningContainer: Color(0xFF3E2E14),
        onWarningContainer: Color(0xFFFDE68A),
        success: Color(0xFF4ADE80),
        onSuccess: Color(0xFF052E16),
        successContainer: Color(0xFF143526),
        onSuccessContainer: Color(0xFFBBF7D0),
      );

  factory AppStatusColors.dracula() => const AppStatusColors(
        warning: Color(0xFFFFB86C),
        warningContainer: Color(0xFF423426),
        onWarningContainer: Color(0xFFF1FA8C),
        success: Color(0xFF50FA7B),
        onSuccess: Color(0xFF1E1F29),
        successContainer: Color(0xFF213B2E),
        onSuccessContainer: Color(0xFF8CFFAD),
      );

  factory AppStatusColors.ocean() => const AppStatusColors(
        warning: Color(0xFFC26A00),
        warningContainer: Color(0xFFFFF3DC),
        onWarningContainer: Color(0xFF6B3800),
        success: Color(0xFF0F766E),
        onSuccess: Color(0xFFFFFFFF),
        successContainer: Color(0xFFCCFBF1),
        onSuccessContainer: Color(0xFF134E4A),
      );

  @override
  AppStatusColors copyWith({
    Color? warning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
  }) {
    return AppStatusColors(
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
    );
  }

  @override
  AppStatusColors lerp(ThemeExtension<AppStatusColors>? other, double t) {
    if (other is! AppStatusColors) return this;
    return AppStatusColors(
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
    );
  }
}
