import 'package:flutter/material.dart';

import 'reading_metrics.dart';

TextStyle rulerNumberStyle(ColorScheme colors, double size) => TextStyle(
  fontSize: size,
  fontWeight: FontWeight.w200,
  color: colors.brightness == Brightness.dark
      ? Colors.grey.shade400
      : Colors.grey.shade700,
);

class PageRuler extends StatelessWidget {
  const PageRuler({super.key, required this.metrics, required this.onJump});
  final ValueNotifier<ReadingMetrics> metrics;
  final ValueChanged<int> onJump;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, size) => ValueListenableBuilder(
        valueListenable: metrics,
        builder: (context, value, _) => Stack(
          children: [
            for (int tick = 0; tick * pageStep / 4 < size.maxHeight; tick++)
              if (tick % 4 == 0)
                Positioned(
                  top: tick * pageStep / 4,
                  left: 0,
                  child: InkWell(
                    onTap: () => onJump(tick ~/ 4 + 1),
                    child: SizedBox(
                      width: 44,
                      height: 28,
                      child: Row(
                        textDirection: TextDirection.ltr,
                        children: [
                          Container(
                            width: 12,
                            height: 1,
                            color: value.current == tick ~/ 4 + 1
                                ? colors.primary
                                : colors.outline,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: FittedBox(
                              child: Text(
                                '${tick ~/ 4 + 1}',
                                semanticsLabel: 'Go to page ${tick ~/ 4 + 1}',
                                style: rulerNumberStyle(colors, 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Positioned(
                  top: tick * pageStep / 4 + 14,
                  left: 0,
                  child: Container(
                    width: tick.isEven ? 9 : 5,
                    height: 1,
                    color: colors.outlineVariant,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
