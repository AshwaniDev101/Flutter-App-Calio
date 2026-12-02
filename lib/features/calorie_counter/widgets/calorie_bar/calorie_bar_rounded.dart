import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../core/helpers/progress_visuals_helper.dart';
import 'calorie_config.dart';

class CalorieSemicircleProgressBarWidget extends StatefulWidget {
  final double current;
  final double size;
  final double strokeWidth;

  final Color? color0;
  final Color? color1;
  final Color? color2;
  final Color? color3;
  final Color? bgColor;

  final bool showCenterPercent;
  final Duration animationDuration;
  final CalorieConfig? config;

  const CalorieSemicircleProgressBarWidget({
    super.key,
    required this.current,
    this.size = 220,
    this.strokeWidth = 22,
    this.color0,
    this.color1,
    this.color2,
    this.color3,
    this.bgColor,
    this.showCenterPercent = true,
    this.animationDuration = const Duration(milliseconds: 600),
    this.config,
  });

  @override
  State<CalorieSemicircleProgressBarWidget> createState() =>
      _CalorieSemicircleProgressBarWidgetState();
}

class _CalorieSemicircleProgressBarWidgetState
    extends State<CalorieSemicircleProgressBarWidget> {

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final current = widget.current;
    final showCenterPercent = widget.showCenterPercent;

    final color0 = widget.color0 ?? widget.config?.color0;
    final color1 = widget.color1 ?? widget.config?.color1;
    final color2 = widget.color2 ?? widget.config?.color2;
    final color3 = widget.color3 ?? widget.config?.color3;
    final bgColor = widget.bgColor ?? widget.config?.bgColor;
    final strokeWidth = widget.strokeWidth;
    final animationDuration = widget.animationDuration;

    final effectiveConfig = widget.config ??
        CalorieConfig(
          color0: color0 ?? CalorieConfig().color0,
          color1: color1 ?? CalorieConfig().color1,
          color2: color2 ?? CalorieConfig().color2,
          color3: color3 ?? CalorieConfig().color3,
          bgColor: bgColor ?? CalorieConfig().bgColor,
          strokeWidth: strokeWidth,
          animationDuration: animationDuration,
        );

    final targetFrac = effectiveConfig.numToFrac(current);
    final seg = effectiveConfig.segments();
    final theme = Theme.of(context);

    return SizedBox(
      width: size,
      height: size / 2 + 120,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: targetFrac),
        duration: effectiveConfig.animationDuration,
        curve: Curves.easeOutCubic,
        builder: (_, animFrac, __) {
          final pct = (animFrac * 100).clamp(0, 999).toStringAsFixed(0);

          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: 40,
                left: 0,
                right: 0,
                height: size / 2 + effectiveConfig.strokeWidth / 2,
                child: CustomPaint(
                  painter: _RefactoredPainter(
                    animFrac: animFrac,
                    strokeWidth: effectiveConfig.strokeWidth,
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
                    textColor: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Positioned(
                top: size / 8 + 80,
                left: 0,
                right: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${trimTrailingZero(current)} kcal',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface),
                    ),
                    if (showCenterPercent) const SizedBox(height: 6),
                    if (showCenterPercent)
                      Text(
                        '$pct%',
                        style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              Positioned(
                top: size / 2 + 40,
                left: 20,
                right: 20,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('0 kcal', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
                    Text('\u221E kcal', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RefactoredPainter extends CustomPainter {
  final double animFrac;
  final double strokeWidth;
  final Color bgColor;

  final double segFrac0, segFrac1, segFrac2, segFrac3;
  final Color segColor0, segColor1, segColor2, segColor3;

  final double tick1Frac, tick2Frac, tick3Frac;
  final double tick1Value, tick2Value, tick3Value;
  final double maxCalories;
  final Color? textColor;

  _RefactoredPainter({
    required this.animFrac,
    required this.strokeWidth,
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
    this.textColor,
  });

  @override
  void paint(Canvas c, Size s) {
    final center = Offset(s.width / 2, s.height + 10);
    final r = s.width / 2;
    final rect = Rect.fromCircle(center: center, radius: r);

    const start = pi;
    const totalSweep = pi;

    final bg = Paint()
      ..color = bgColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;
    c.drawArc(rect, start, totalSweep, false, bg);

    final drawnFrac = animFrac.clamp(0.0, 1.0);
    if (drawnFrac <= 0) return;

    final s0 = segFrac0;
    final s1 = segFrac1;
    final s2 = segFrac2;
    final s3 = segFrac3;

    double accumFrac = 0.0;

    void drawSegment(double segFrac, Color color) {
      if (drawnFrac <= accumFrac) return;

      final startAngle = start + totalSweep * accumFrac;
      final remainingDrawn = drawnFrac - accumFrac;
      final segSweepToDraw = totalSweep * min(segFrac, remainingDrawn);

      final p = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      c.drawArc(rect, startAngle, segSweepToDraw, false, p);
      accumFrac += segFrac;
    }

    drawSegment(s0, segColor0);
    drawSegment(s1, segColor1);
    drawSegment(s2, segColor2);
    drawSegment(s3, segColor3);

    final tickPaint = Paint()
      ..color = Colors.grey.shade800
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.butt;

    final tickOuter = strokeWidth / 2 + 10;
    final tickInner = strokeWidth / 2 + 0;

    void drawTick(double frac, Color color, double value) {
      final angle = start + totalSweep * frac;
      final p1 = Offset(center.dx + (r - tickInner) * cos(angle), center.dy + (r - tickInner) * sin(angle));
      final p2 = Offset(center.dx + (r + tickOuter) * cos(angle), center.dy + (r + tickOuter) * sin(angle));
      tickPaint.color = color;
      c.drawLine(p1, p2, tickPaint);

      final labelR = r + strokeWidth / 2 + 20;
      final pos = Offset(center.dx + labelR * cos(angle), center.dy + labelR * sin(angle));

      final tp = TextPainter(
        text: TextSpan(
          text: trimTrailingZero(value),
          style: TextStyle(fontSize: 11, color: textColor ?? Colors.grey.shade900),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(c, pos - Offset(tp.width / 2, tp.height / 2));
    }

    drawTick(tick1Frac, segColor1, tick1Value);
    drawTick(tick2Frac, segColor2, tick2Value);
    drawTick(tick3Frac, segColor3, tick3Value);
  }

  @override
  bool shouldRepaint(covariant _RefactoredPainter old) {
    return old.animFrac != animFrac ||
        old.strokeWidth != strokeWidth ||
        old.bgColor != bgColor ||
        old.segColor0 != segColor0 ||
        old.segColor1 != segColor1 ||
        old.segColor2 != segColor2 ||
        old.segColor3 != segColor3;
  }
}
