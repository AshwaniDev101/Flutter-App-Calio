import 'package:flutter/material.dart';
import '../../../../core/helpers/progress_visuals_helper.dart';
import 'calorie_config.dart';

class CalorieLinearProgressBarWidget extends StatelessWidget {
  final double current;
  final CalorieConfig? config;

  const CalorieLinearProgressBarWidget({
    super.key,
    required this.current,
    this.config,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveConfig = config ?? CalorieConfig();
    final seg = effectiveConfig.segments();
    final targetFrac = effectiveConfig.numToFrac(current);

    return StreamBuilder<CalorieBarData>(
      stream: effectiveConfig.watchCalorieBarData(current),
      builder: (context, snapshot) {
        final activeColor = effectiveConfig.colorForValue(current);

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
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: activeColor),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 12,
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
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LinearTrackPainter extends CustomPainter {
  final double animFrac;
  final Color bgColor;
  final double segFrac0, segFrac1, segFrac2, segFrac3;
  final Color segColor0, segColor1, segColor2, segColor3;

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
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = bgColor;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final fillWidth = size.width * animFrac.clamp(0.0, 1.0);
    if (fillWidth <= 0) return;

    double x = 0;
    void drawSegment(double frac, Color color) {
      if (x >= fillWidth) return;
      final segW = size.width * frac;
      final drawW = (x + segW > fillWidth) ? (fillWidth - x) : segW;
      final paint = Paint()..color = color;
      canvas.drawRect(Rect.fromLTWH(x, 0, drawW, size.height), paint);
      x += segW;
    }

    drawSegment(segFrac0, segColor0);
    drawSegment(segFrac1, segColor1);
    drawSegment(segFrac2, segColor2);
    drawSegment(segFrac3, segColor3);
  }

  @override
  bool shouldRepaint(covariant _LinearTrackPainter old) =>
      old.animFrac != animFrac || old.bgColor != bgColor;
}
