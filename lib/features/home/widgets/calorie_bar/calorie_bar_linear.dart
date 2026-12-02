import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../core/helpers/progress_visuals_helper.dart';
import 'calorie_config.dart';

class CalorieLinearProgressBarWidget extends StatelessWidget {
  final double current;
  final CalorieConfig? config;
  final double height;
  final bool showTicks;

  const CalorieLinearProgressBarWidget({
    super.key,
    required this.current,
    this.config,
    this.height = 16,
    this.showTicks = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveConfig = config ?? CalorieConfig();
    final seg = effectiveConfig.segments();
    final targetFrac = effectiveConfig.numToFrac(current);
    final activeColor = effectiveConfig.colorForValue(current);

    return StreamBuilder<CalorieBarData>(
      stream: effectiveConfig.watchCalorieBarData(current),
      builder: (context, snapshot) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${trimTrailingZero(current)} kcal',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${(targetFrac * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: activeColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: height,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: targetFrac),
                  duration: effectiveConfig.animationDuration,
                  curve: Curves.easeOutCubic,
                  builder: (_, animFrac, __) {
                    return CustomPaint(
                      painter: _LinearTrackPainter(
                        animFrac: animFrac,
                        bgColor: effectiveConfig.bgColor,
                        segFrac0: seg.segFrac0,
                        segFrac1: seg.segFrac1,
                        segFrac2: seg.segFrac2,
                        segFrac3: seg.segFrac3,
                        segColor0: effectiveConfig.color0,
                        segColor1: effectiveConfig.color1,
                        segColor2: effectiveConfig.color2,
                        segColor3: effectiveConfig.color3,
                        tick1: seg.tick1Frac,
                        tick2: seg.tick2Frac,
                        tick3: seg.tick3Frac,
                        showTicks: showTicks,
                      ),
                    );
                  },
                ),
              ),
            ),
            if (showTicks) ...[
              const SizedBox(height: 4),
              SizedBox(
                height: 16,
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '0 kcal',
                        style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                      ),
                    ),
                    _TickLabel(
                      fraction: seg.tick1Frac,
                      label: trimTrailingZero(effectiveConfig.tick1),
                    ),
                    _TickLabel(
                      fraction: seg.tick2Frac,
                      label: trimTrailingZero(effectiveConfig.tick2),
                    ),
                    _TickLabel(
                      fraction: seg.tick3Frac,
                      label: trimTrailingZero(effectiveConfig.tick3),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '\u221E kcal',
                        style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _TickLabel extends StatelessWidget {
  final double fraction;
  final String label;

  const _TickLabel({
    required this.fraction,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = fraction.clamp(0.08, 0.92);
    return Align(
      alignment: FractionalOffset(clamped, 0.5),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.clip,
        style: TextStyle(fontSize: 11, color: Colors.grey[700]),
      ),
    );
  }
}

class _LinearTrackPainter extends CustomPainter {
  final double animFrac;
  final Color bgColor;
  final double segFrac0, segFrac1, segFrac2, segFrac3;
  final Color segColor0, segColor1, segColor2, segColor3;
  final double tick1, tick2, tick3;
  final bool showTicks;

  _LinearTrackPainter({
    required this.animFrac,
    required this.bgColor,
    required this.segFrac0,
    required this.segFrac1,
    required this.segFrac2,
    required this.segFrac3,
    required this.segColor0,
    required this.segColor1,
    required this.segColor2,
    required this.segColor3,
    required this.tick1,
    required this.tick2,
    required this.tick3,
    required this.showTicks,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = bgColor;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final fillWidth = size.width * animFrac.clamp(0.0, 1.0);
    if (fillWidth > 0) {
      double x = 0;
      void drawSegment(double frac, Color color) {
        if (x >= fillWidth) return;
        final segW = size.width * frac;
        final drawW = min(segW, fillWidth - x);
        if (drawW > 0) {
          canvas.drawRect(
            Rect.fromLTWH(x, 0, drawW, size.height),
            Paint()..color = color,
          );
        }
        x += segW;
      }

      drawSegment(segFrac0, segColor0);
      drawSegment(segFrac1, segColor1);
      drawSegment(segFrac2, segColor2);
      drawSegment(segFrac3, segColor3);
    }

    if (showTicks) {
      void drawTick(double frac, Color color) {
        final xPos = (frac.clamp(0.0, 1.0)) * size.width;
        canvas.drawLine(
          Offset(xPos, 0),
          Offset(xPos, size.height),
          Paint()
            ..color = color
            ..strokeWidth = 1.5,
        );
      }

      drawTick(tick1, segColor1);
      drawTick(tick2, segColor2);
      drawTick(tick3, segColor3);
    }
  }

  @override
  bool shouldRepaint(covariant _LinearTrackPainter old) {
    return old.animFrac != animFrac ||
        old.bgColor != bgColor ||
        old.segFrac0 != segFrac0 ||
        old.segFrac1 != segFrac1 ||
        old.segFrac2 != segFrac2 ||
        old.segFrac3 != segFrac3 ||
        old.segColor0 != segColor0 ||
        old.segColor1 != segColor1 ||
        old.segColor2 != segColor2 ||
        old.segColor3 != segColor3 ||
        old.tick1 != tick1 ||
        old.tick2 != tick2 ||
        old.tick3 != tick3 ||
        old.showTicks != showTicks;
  }
}