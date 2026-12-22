import 'package:booklet/ui/components/component_state.dart';
import 'package:booklet/ui/components/table/table_document.dart';
import 'package:booklet/ui/detail/editor/reading_metrics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Exact boundaries and short final pages use the paper height', () {
    expect(measureReading(1120, -90, 0, 600, emptyEstimate).total, 1);
    final middle = measureReading(2241, 1120, 1210, 1800, emptyEstimate);
    expect(middle.total, 3);
    expect(middle.current, 2);
    expect(middle.progress, 67);
    expect(measureReading(2241, 1710, 1800, 1800, emptyEstimate).current, 3);
    expect(measureReading(0, 0, 0, 0, emptyEstimate).total, 1);
  });
  test('Counts table words and captions without counting media URLs', () {
    final image = ImageComponentState()
      ..mediaPath = 'https://example.org/image.png'
      ..caption = 'First photo';
    final table = TableComponentState();
    addTearDown(image.dispose);
    addTearDown(table.dispose);
    table.rows.first.first.text = List.filled(220, 'word').join(' ');
    expect(estimateReading([table]), (words: 220, minutes: 1));
    expect(estimateReading([table, image]), (words: 222, minutes: 2));
  });
}
