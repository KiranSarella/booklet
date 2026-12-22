import 'dart:math' as math;

import 'package:booklet/ui/components/component_state.dart';
import 'package:booklet/ui/components/composed/composed_component.dart';
import 'package:booklet/ui/components/drawing/drawing_document.dart';
import 'package:booklet/ui/components/gantt_chart/gantt_chart_document.dart';
import 'package:booklet/ui/components/statistical_chart/statistical_chart_document.dart';
import 'package:booklet/ui/components/math_graph/math_graph_document.dart';

import 'component_plain_text.dart';

const pageStep = 1120.0;
typedef ReadingMetrics = ({
  int current,
  int total,
  int progress,
  int words,
  int minutes,
});
typedef ReadingEstimate = ({int words, int minutes});
const emptyEstimate = (words: 0, minutes: 0);

ReadingMetrics measureReading(
  double height,
  double offset,
  double pixels,
  double maxScroll,
  ReadingEstimate estimate,
) {
  final total = math.max(1, (height / pageStep).ceil());
  final fraction = maxScroll <= 0 ? 0.0 : (pixels / maxScroll).clamp(0.0, 1.0);
  return (
    current: fraction == 1
        ? total
        : (1 + (offset / pageStep).floor()).clamp(1, total),
    total: total,
    progress: maxScroll <= 0 ? 100 : (fraction * 100).round(),
    words: estimate.words,
    minutes: estimate.minutes,
  );
}

final _word = RegExp(r"[\p{L}\p{N}][\p{L}\p{M}\p{N}'’-]*", unicode: true);
ReadingEstimate estimateReading(Iterable<ComponentState> states) {
  var words = 0;
  var media = 0;
  void visit(ComponentState state) {
    if (state is ComposedState) {
      for (final leaf in state.leaves.values) {
        visit(leaf.component.state);
      }
      return;
    }
    final text = switch (state) {
      TextComponentState() => state.output,
      LinkComponentState() => state.title,
      CaptionedMediaComponentState() => state.caption,
      AudioComponentState() ||
      AssetsComponentState() ||
      EmbedComponentState() => '',
      _ => componentsAsPlainText([state]),
    };
    words += _word.allMatches(text).length;
    if (state is CaptionedMediaComponentState ||
        state is AudioComponentState ||
        state is EmbedComponentState ||
        state is DrawingComponentState ||
        state is GanttChartState ||
        state is StatisticalChartState ||
        state is MathGraphState) {
      media++;
    }
  }

  states.forEach(visit);
  return (words: words, minutes: (words / 225 + media / 6).ceil());
}
