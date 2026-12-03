import 'package:flutter/material.dart';

import '../../../core/theme/dynamic_palette_colors.dart';
import '../models/week_stats.dart';
import 'day_card.dart';

class WeeklyListWidget extends StatelessWidget {
  final List<WeekStats> weekStatsList;

  const WeeklyListWidget({super.key, required this.weekStatsList});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        reverse: true,
        itemCount: weekStatsList.length,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        itemBuilder: (context, index) {
          final cardColor = context.dynamicPaletteColors.colorAtIndex(weekStatsList[index].weekNumber);
          WeekStats weekStats = weekStatsList[index];
          final theme = Theme.of(context);

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  Container(
                    width: 100,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        )
                      ],
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "   Week ${weekStats.weekNumber}",
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.star,
                                  color: Colors.amber, size: 14),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "${weekStats.foodStats.calories}",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            "10500-11900",
                            style: TextStyle(
                              fontSize: 10,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            "17500",
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.amber,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  Positioned(
                    top: 0,
                    left: 0,
                    child: CustomPaint(
                      painter: CornerTrianglePainter(
                        color: cardColor,
                        isTopLeft: true,
                      ),
                      size: const Size(32, 32),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
