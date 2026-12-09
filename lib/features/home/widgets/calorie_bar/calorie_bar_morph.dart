import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/calorie_config.dart';
import '../../../../core/helpers/platform_helper.dart';
import '../../../../core/helpers/progress_visuals_helper.dart';

enum CalorieBarMode { linear, rounded }

/// A widget that morphs smoothly between a linear calorie bar (morphProgress = 0.0)
/// and a semicircle arc calorie bar (morphProgress = 1.0).
class CalorieBarMorphWidget extends ConsumerWidget {
  final double current;
  final double morphProgress; // 0.0 = linear, 1.0 = rounded arc
  final CalorieConfig? config;
  final double? size;
  final double? strokeWidth;
  final bool showTicks;
  final bool showCenterPercent;
  final bool? isWideLayout;

  const CalorieBarMorphWidget({
    super.key,
    required this.current,
    required this.morphProgress,
    this.config,
    this.size,
    this.strokeWidth,
    this.showTicks = true,
    this.showCenterPercent = true,
    this.isWideLayout,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWide = isWideLayout ?? PlatformHelper.isWideLayout(context);
    final effectiveSize = size ?? (isWide ? 280.0 : 240.0);
    final watchedConfig = ref.watch(calorieConfigProvider);
    final baseConfig = config ?? watchedConfig;
    final effectiveStrokeWidth = strokeWidth ?? config?.strokeWidth ?? (isWide ? 26.0 : 22.0);

    final effectiveConfig = baseConfig
        .copyWith(strokeWidth: effectiveStrokeWidth)
        .withTheme(context);
    final seg = effectiveConfig.segments();
    final targetFrac = effectiveConfig.numToFrac(current);
    final theme = Theme.of(context);
    final activeColor = effectiveConfig.colorForValue(current);

    final m = morphProgress.clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : effectiveSize;
        final maxArcWidth = effectiveSize > 0 ? effectiveSize : (isWide ? 280.0 : 240.0);
        final targetArcWidth = min(availableWidth, maxArcWidth);
        final effectiveR = targetArcWidth / 2;

        final arcHeight = 48.0 + effectiveR + (effectiveConfig.strokeWidth / 2) + (isWide ? 30.0 : 26.0);
        final totalHeight = lerpDouble(88.0, arcHeight, m)!;

        return SizedBox(
          width: double.infinity,
          height: totalHeight,
          child: ClipRect(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: targetFrac),
              duration: effectiveConfig.animationDuration,
              curve: Curves.easeOutCubic,
              builder: (context, animFrac, _) {
                return CustomPaint(
                  painter: _CalorieBarMorphPainter(
                    animFrac: animFrac,
                    morphProgress: m,
                    current: current,
                    size: effectiveSize,
                    strokeWidth: effectiveConfig.strokeWidth,
                    isWideLayout: isWide,
                    bgColor: effectiveConfig.bgColor,
                    segFrac0: seg.segFrac0,
                    segFrac1: seg.segFrac1,
                    segFrac2: seg.segFrac2,
                    segFrac3: seg.segFrac3,
                    segColor0: effectiveConfig.color0,
                    segColor1: effectiveConfig.color1,
                    segColor2: effectiveConfig.color2,
                    segColor3: effectiveConfig.color3,
                    tick1Frac: seg.tick1Frac,
                    tick2Frac: seg.tick2Frac,
                    tick3Frac: seg.tick3Frac,
                    tick1Value: effectiveConfig.tick1,
                    tick2Value: effectiveConfig.tick2,
                    tick3Value: effectiveConfig.tick3,
                    maxCalories: effectiveConfig.maxCalories,
                    showTicks: showTicks,
                    showCenterPercent: showCenterPercent,
                    activeColor: activeColor,
                    textColor: theme.colorScheme.onSurface,
                    subTextColor: theme.colorScheme.onSurfaceVariant,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// An implicitly animated widget that smoothly animates between linear and rounded arc
/// when [isRounded] changes.
class CalorieBarTransition extends StatelessWidget {
  final double current;
  final bool isRounded;
  final Duration duration;
  final Curve curve;
  final CalorieConfig? config;
  final double? size;
  final double? strokeWidth;
  final bool showTicks;
  final bool showCenterPercent;
  final bool? isWideLayout;

  const CalorieBarTransition({
    super.key,
    required this.current,
    this.isRounded = true,
    this.duration = const Duration(milliseconds: 500),
    this.curve = Curves.easeInOutCubic,
    this.config,
    this.size,
    this.strokeWidth,
    this.showTicks = true,
    this.showCenterPercent = true,
    this.isWideLayout,
  });

  @override
  Widget build(BuildContext context) {
    final targetMorph = isRounded ? 1.0 : 0.0;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: targetMorph),
      duration: duration,
      curve: curve,
      builder: (context, morph, child) {
        return CalorieBarMorphWidget(
          current: current,
          morphProgress: morph,
          config: config,
          size: size,
          strokeWidth: strokeWidth,
          showTicks: showTicks,
          showCenterPercent: showCenterPercent,
          isWideLayout: isWideLayout,
        );
      },
    );
  }
}

class _CalorieBarMorphPainter extends CustomPainter {
  final double animFrac;
  final double morphProgress;
  final double current;
  final double size;
  final double strokeWidth;
  final bool isWideLayout;
  final Color bgColor;

  final double segFrac0, segFrac1, segFrac2, segFrac3;
  final Color segColor0, segColor1, segColor2, segColor3;

  final double tick1Frac, tick2Frac, tick3Frac;
  final double tick1Value, tick2Value, tick3Value;
  final double maxCalories;

  final bool showTicks;
  final bool showCenterPercent;
  final Color activeColor;
  final Color textColor;
  final Color subTextColor;

  _CalorieBarMorphPainter({
    required this.animFrac,
    required this.morphProgress,
    required this.current,
    required this.size,
    required this.strokeWidth,
    required this.isWideLayout,
    required this.bgColor,
    required this.segFrac0,
    required this.segFrac1,
    required this.segFrac2,
    required this.segFrac3,
    required this.segColor0,
    required this.segColor1,
    required this.segColor2,
    required this.segColor3,
    required this.tick1Frac,
    required this.tick2Frac,
    required this.tick3Frac,
    required this.tick1Value,
    required this.tick2Value,
    required this.tick3Value,
    required this.maxCalories,
    required this.showTicks,
    required this.showCenterPercent,
    required this.activeColor,
    required this.textColor,
    required this.subTextColor,
  });

  @override
  void paint(Canvas c, Size s) {
    final m = morphProgress.clamp(0.0, 1.0);
    final W = s.width;

    final trackThickness = lerpDouble(16.0, strokeWidth, m)!;
    final lineY = 44.0;
    final arcTopY = 48.0;
    final yTop = lerpDouble(lineY, arcTopY, m)!;

    final maxArcWidth = size > 0 ? size : 240.0;
    final targetArcWidth = min(W, maxArcWidth);
    final barWidth = lerpDouble(W, targetArcWidth, m)!;

    final xLeft = (W - barWidth) / 2;
    final xRight = xLeft + barWidth;
    final xCenter = W / 2;

    final mCalc = max(m, 0.0001);
    final sagitta = (barWidth / 2) * tan(mCalc * pi / 4);
    final R = (barWidth / 2) / sin(mCalc * pi / 2);

    final yCenter = yTop + R;

    final startAngle = (1.5 * pi) - (mCalc * pi / 2);
    final sweepAngle = mCalc * pi;

    final bgPaint = Paint()
      ..color = bgColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = trackThickness
      ..strokeCap = StrokeCap.butt;

    if (m <= 0.001) {
      c.drawLine(Offset(xLeft, lineY), Offset(xRight, lineY), bgPaint);
    } else {
      final rect = Rect.fromCircle(center: Offset(xCenter, yCenter), radius: R);
      c.drawArc(rect, startAngle, sweepAngle, false, bgPaint);
    }

    final drawnFrac = animFrac.clamp(0.0, 1.0);
    if (drawnFrac > 0) {
      final segments = [
        (segFrac0, segColor0),
        (segFrac1, segColor1),
        (segFrac2, segColor2),
        (segFrac3, segColor3),
      ];

      double accumFrac = 0.0;
      for (final (segFrac, color) in segments) {
        if (drawnFrac <= accumFrac) break;

        final startF = accumFrac;
        final remaining = drawnFrac - accumFrac;
        final drawF = min(segFrac, remaining);
        final endF = startF + drawF;

        final segPaint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = trackThickness
          ..strokeCap = StrokeCap.butt;

        if (m <= 0.001) {
          c.drawLine(
            Offset(xLeft + startF * barWidth, lineY),
            Offset(xLeft + endF * barWidth, lineY),
            segPaint,
          );
        } else {
          final sAngle = startAngle + (startF * sweepAngle);
          final swAngle = (endF - startF) * sweepAngle;
          final rect = Rect.fromCircle(center: Offset(xCenter, yCenter), radius: R);
          c.drawArc(rect, sAngle, swAngle, false, segPaint);
        }

        accumFrac += segFrac;
      }
    }

    double trackPointYAt(double f) {
      if (m <= 0.001) return lineY;
      final angle = startAngle + f * sweepAngle;
      return yCenter + R * sin(angle);
    }

    double trackPointXAt(double f) {
      if (m <= 0.001) return xLeft + f * barWidth;
      final angle = startAngle + f * sweepAngle;
      return xCenter + R * cos(angle);
    }

    final fontSize0Inf = isWideLayout ? 13.0 : 11.0;

    final tpZero = TextPainter(
      text: TextSpan(
        text: '0 kcal',
        style: TextStyle(
          fontSize: fontSize0Inf,
          color: subTextColor,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final tpInf = TextPainter(
      text: TextSpan(
        text: '\u221E kcal',
        style: TextStyle(
          fontSize: fontSize0Inf,
          color: subTextColor,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    if (showTicks) {
      final ticks = [
        (tick1Frac, segColor1, tick1Value),
        (tick2Frac, segColor2, tick2Value),
        (tick3Frac, segColor3, tick3Value),
      ];

      final tickPaint = Paint()
        ..strokeWidth = lerpDouble(1.5, isWideLayout ? 3.5 : 3.0, m)!
        ..strokeCap = StrokeCap.butt;

      final labelPainters = <TextPainter>[];
      final xLins = <double>[];
      final arcAngles = <double>[];

      for (final (frac, color, value) in ticks) {
        final tx = trackPointXAt(frac);
        final ty = trackPointYAt(frac);

        final angle = startAngle + frac * sweepAngle;
        final arcNormal = Offset(cos(angle), sin(angle));
        const linearNormal = Offset(0, 1);
        final normal = Offset(
          lerpDouble(linearNormal.dx, arcNormal.dx, m)!,
          lerpDouble(linearNormal.dy, arcNormal.dy, m)!,
        );

        final innerOffset = trackThickness / 2;
        final outerOffset = trackThickness / 2 + (10 * m);

        final p1 = Offset(tx - normal.dx * innerOffset, ty - normal.dy * innerOffset);
        final p2 = Offset(tx + normal.dx * outerOffset, ty + normal.dy * outerOffset);

        tickPaint.color = color;
        c.drawLine(p1, p2, tickPaint);

        final tp = TextPainter(
          text: TextSpan(
            text: trimTrailingZero(value),
            style: TextStyle(
              fontSize: isWideLayout ? 13 : 11,
              color: subTextColor,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        labelPainters.add(tp);
        xLins.add(xLeft + frac * barWidth);
        arcAngles.add(angle);
      }

      // Resolve linear label overlaps against 0/∞ labels and adjacent ticks.
      const labelGap = 6.0;
      for (int pass = 0; pass < 4; pass++) {
        for (int i = 0; i < labelPainters.length; i++) {
          final halfW = labelPainters[i].width / 2;
          final minC = xLeft + tpZero.width + labelGap + halfW;
          final maxC = xRight - tpInf.width - labelGap - halfW;
          if (minC <= maxC) {
            xLins[i] = xLins[i].clamp(minC, maxC);
          }
        }
        for (int i = 0; i < labelPainters.length - 1; i++) {
          final rightEdge = xLins[i] + labelPainters[i].width / 2;
          final leftEdgeNext = xLins[i + 1] - labelPainters[i + 1].width / 2;
          final gap = leftEdgeNext - rightEdge;
          if (gap < labelGap) {
            final shift = (labelGap - gap) / 2;
            xLins[i] -= shift;
            xLins[i + 1] += shift;
          }
        }
      }
      for (int i = 0; i < labelPainters.length; i++) {
        final halfW = labelPainters[i].width / 2;
        final minC = xLeft + tpZero.width + labelGap + halfW;
        final maxC = xRight - tpInf.width - labelGap - halfW;
        if (minC <= maxC) {
          xLins[i] = xLins[i].clamp(minC, maxC);
        }
      }

      // Resolve arc label overlaps along the outer label circumference.
      final labelRadius = R + trackThickness / 2 + 20;
      double tangentialExtent(TextPainter tp, double angle) {
        return (tp.width / 2) * sin(angle).abs() +
            (tp.height / 2) * cos(angle).abs();
      }

      final minAngle = startAngle + 0.04;
      final maxAngle = startAngle + sweepAngle - 0.04;
      if (labelRadius > 0 && minAngle < maxAngle) {
        for (int pass = 0; pass < 4; pass++) {
          for (int i = 0; i < arcAngles.length; i++) {
            arcAngles[i] = arcAngles[i].clamp(minAngle, maxAngle);
          }
          for (int i = 0; i < arcAngles.length - 1; i++) {
            final minSep = (tangentialExtent(labelPainters[i], arcAngles[i]) +
                    tangentialExtent(labelPainters[i + 1], arcAngles[i + 1]) +
                    4.0) /
                labelRadius;
            final delta = arcAngles[i + 1] - arcAngles[i];
            if (delta < minSep) {
              final shift = (minSep - delta) / 2;
              arcAngles[i] -= shift;
              arcAngles[i + 1] += shift;
            }
          }
        }
        for (int i = 0; i < arcAngles.length; i++) {
          arcAngles[i] = arcAngles[i].clamp(minAngle, maxAngle);
        }
      }

      final yLin = lineY + trackThickness / 2 + 14;
      for (int i = 0; i < labelPainters.length; i++) {
        final tp = labelPainters[i];
        final xArc = xCenter + labelRadius * cos(arcAngles[i]);
        final yArc = yCenter + labelRadius * sin(arcAngles[i]);

        final labelX = lerpDouble(xLins[i], xArc, m)!;
        final labelY = lerpDouble(yLin, yArc, m)!;

        tp.paint(c, Offset(labelX - tp.width / 2, labelY - tp.height / 2));
      }
    }

    final kcalText = '${trimTrailingZero(current)} kcal';
    final double nextThreshold;
    final Color nextThresholdColor;
    if (current < tick1Value) {
      nextThreshold = tick1Value;
      nextThresholdColor = segColor1;
    } else if (current < tick2Value) {
      nextThreshold = tick2Value;
      nextThresholdColor = segColor2;
    } else if (current < tick3Value) {
      nextThreshold = tick3Value;
      nextThresholdColor = segColor3;
    } else {
      nextThreshold = maxCalories;
      nextThresholdColor = segColor3;
    }
    final remainingToNext = max(0.0, nextThreshold - current);
    final nextText = '${trimTrailingZero(remainingToNext)} kcal';

    final tpKcal = TextPainter(
      text: TextSpan(
        text: kcalText,
        style: TextStyle(
          fontSize: lerpDouble(isWideLayout ? 18 : 16, isWideLayout ? 22 : 18, m)!,
          fontWeight: m > 0.5 ? FontWeight.w700 : FontWeight.bold,
          color: textColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final kcalLinX = xLeft;
    final kcalLinY = 12.0;
    final kcalArcX = xCenter - tpKcal.width / 2;
    final kcalArcY = yTop + (barWidth / 4) + (isWideLayout ? 14 : 10) - tpKcal.height / 2;

    tpKcal.paint(
      c,
      Offset(
        lerpDouble(kcalLinX, kcalArcX, m)!,
        lerpDouble(kcalLinY, kcalArcY, m)!,
      ),
    );

    final tpNext = TextPainter(
      text: TextSpan(
        text: nextText,
        style: TextStyle(
          fontSize: lerpDouble(isWideLayout ? 15 : 14, isWideLayout ? 14 : 12, m)!,
          fontWeight: FontWeight.w600,
          color: nextThresholdColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final nextLinX = xRight - tpNext.width;
    final nextLinY = 12.0;
    final nextArcX = xCenter - tpNext.width / 2;
    final nextArcY = yTop + (barWidth / 4) + (isWideLayout ? 42 : 36) - tpNext.height / 2;

    if (showCenterPercent || m < 0.5) {
      tpNext.paint(
        c,
        Offset(
          lerpDouble(nextLinX, nextArcX, m)!,
          lerpDouble(nextLinY, nextArcY, m)!,
        ),
      );
    }

    final zeroLinX = xLeft;
    final zeroLinY = lineY + trackThickness / 2 + 14;
    final zeroArcX = (xLeft - tpZero.width / 2).clamp(0.0, max(0.0, W - tpZero.width));
    final zeroArcY = yTop + sagitta + (isWideLayout ? 10.0 : 8.0);

    tpZero.paint(
      c,
      Offset(
        lerpDouble(zeroLinX, zeroArcX, m)!,
        lerpDouble(zeroLinY, zeroArcY, m)!,
      ),
    );

    final infLinX = xRight - tpInf.width;
    final infLinY = lineY + trackThickness / 2 + 14;
    final infArcX = (xRight - tpInf.width / 2).clamp(0.0, max(0.0, W - tpInf.width));
    final infArcY = yTop + sagitta + (isWideLayout ? 10.0 : 8.0);

    tpInf.paint(
      c,
      Offset(
        lerpDouble(infLinX, infArcX, m)!,
        lerpDouble(infLinY, infArcY, m)!,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _CalorieBarMorphPainter old) {
    return old.animFrac != animFrac ||
        old.morphProgress != morphProgress ||
        old.current != current ||
        old.size != size ||
        old.strokeWidth != strokeWidth ||
        old.isWideLayout != isWideLayout ||
        old.bgColor != bgColor ||
        old.segFrac0 != segFrac0 ||
        old.segFrac1 != segFrac1 ||
        old.segFrac2 != segFrac2 ||
        old.segFrac3 != segFrac3 ||
        old.segColor0 != segColor0 ||
        old.segColor1 != segColor1 ||
        old.segColor2 != segColor2 ||
        old.segColor3 != segColor3 ||
        old.tick1Frac != tick1Frac ||
        old.tick2Frac != tick2Frac ||
        old.tick3Frac != tick3Frac ||
        old.tick1Value != tick1Value ||
        old.tick2Value != tick2Value ||
        old.tick3Value != tick3Value ||
        old.maxCalories != maxCalories ||
        old.showTicks != showTicks ||
        old.showCenterPercent != showCenterPercent ||
        old.activeColor != activeColor ||
        old.textColor != textColor ||
        old.subTextColor != subTextColor;
  }
}
