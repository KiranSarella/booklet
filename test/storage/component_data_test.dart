import 'dart:convert';
import 'dart:io';

import 'package:booklet/application/document_settings_controller.dart';
import 'package:booklet/application/page_settings_controller.dart';
import 'package:booklet/ui/components/math_graph/math_graph_document.dart';
import 'package:booklet/ui/components/statistical_chart/statistical_chart_document.dart';
import 'package:booklet/ui/components/gantt_chart/gantt_chart_document.dart';
import 'package:booklet/storage/booklet_file.dart';
import 'package:booklet/storage/component_data.dart';
import 'package:booklet/ui/sidebar/pages_navigation/navigation_node.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  late String path;
  late File file;
  late PageSettingsController theme;
  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('component_files');
    addTearDown(() => dir.delete(recursive: true));
    path = dir.path;
    theme = PageSettingsController(DocumentSettingsController());
    file = File('$path/pages/p.json');
    await file.parent.create();
    await file.writeAsString(
      jsonEncode({
        'id': 'p',
        'title': 'Page',
        'components': [
          {
            'id': 'a',
            'type': 'table',
            'focusBar': true,
            'rows': [
              [
                {'text': 'Recover me'},
              ],
            ],
          },
          {
            'id': 'b',
            'type': 'drawing',
            'canvasWidth': 800,
            'canvasHeight': 600,
          },
          {'id': 'c', 'type': 'math_graph', ...MathGraphState().toJson()},
          {
            'id': 'd',
            'type': 'statistical_chart',
            ...StatisticalChartState().toJson(),
          },
          {'id': 'e', 'type': 'gantt_chart', ...GanttChartState().toJson()},
        ],
      }),
    );
  });
  test(
    'composed instances keep separate tables for the same layout node',
    () async {
      Map<String, dynamic> instance(String id) => {
        'type': 'composed:layout',
        'id': id,
        'children': {
          'cell': {
            'type': 'table',
            'extra': <String, dynamic>{
              'rows': [
                [
                  {'text': id},
                ],
              ],
            },
          },
        },
      };
      final first = instance('one');
      final second = instance('two');
      await ComponentData.save(path, first);
      await ComponentData.save(path, second);
      expect(
        ComponentData.paths(first).single,
        isNot(ComponentData.paths(second).single),
      );
      await ComponentData.restore(
        first,
        (relative) => File('$path/$relative').readAsString(),
      );
      expect(first, instance('one'));
    },
  );
  test('inline pages migrate to readable files and round trip', () async {
    final page = await BookletFile.loadPage(path, 'p', theme);
    addTearDown(page.dispose);
    await BookletFile.savePage(path, page);
    final entries = jsonDecode(await file.readAsString())['components'] as List;
    expect(entries, hasLength(5));
    for (final entry in entries) {
      expect(
        entry.keys,
        everyElement(isIn(['id', 'type', 'kind', 'dataPath', 'focusBar'])),
      );
      expect(
        entry['dataPath'],
        'components_data/${entry['type']}/${entry['id']}.json',
      );
      final data = jsonDecode(
        await File('$path/${entry['dataPath']}').readAsString(),
      );
      expect(data['id'], entry['id']);
      expect(data['type'], entry['type']);
      if (entry['type'] == 'table') {
        expect(data['rows'][0][0]['text'], 'Recover me');
      }
      if (entry['type'] == 'drawing') expect(data['canvasWidth'], 800);
    }
    final loaded = await BookletFile.loadPage(path, 'p', theme);
    addTearDown(loaded.dispose);
    expect(loaded.components.first.hasFocusBar, isTrue);
    expect(
      loaded.components.map((b) => b.component.output),
      page.components.map((b) => b.component.output),
    );
    await BookletFile.savePage(path, loaded);
    await File('$path/components_data/table/a.json').delete();
    await expectLater(
      BookletFile.loadPage(path, 'p', theme),
      throwsA(isA<FileSystemException>()),
    );
  });
  test('copied and staged pages use independent data files', () async {
    final source = NavigationNode.page(title: 'Page', pageId: 'p');
    final copy = NavigationNode.page(title: 'Copy', pageId: 'q');
    final bundle = await BookletFile.exportNavigationSubtree(
      packagePath: path,
      node: source,
      loadedPages: [],
      theme: theme,
    );
    final staged = '$path/staged';
    await BookletFile.importNavigationSubtree(
      packagePath: staged,
      sourceNode: source,
      copiedNode: copy,
      bundle: bundle,
    );
    await BookletFile.copyStagedNavigationPages(path, staged, copy);
    final page = await BookletFile.loadPage(path, 'q', theme);
    addTearDown(page.dispose);
    expect(page.components.first.component.id, isNot('a'));
    expect(
      jsonEncode(page.components.first.component.output),
      contains('Recover me'),
    );
  });
}
