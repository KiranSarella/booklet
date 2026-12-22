import 'package:booklet/ui/detail/editor/editor_minimap.dart';
import 'package:booklet/ui/detail/editor/page_view/page_view.dart' as editor;
import 'package:booklet/application/document_settings_controller.dart';
import 'package:booklet/application/editor_controller.dart';
import 'package:booklet/application/page_settings_controller.dart';
import 'package:booklet/ui/components/component_state.dart';
import 'package:booklet/ui/detail/editor/editor_view.dart';
import 'package:booklet/ui/detail/editor/page_ruler.dart';
import 'package:booklet/ui/document_status_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Status jump and ruler follow a long continuous component', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(1300, 750));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final settings = DocumentSettingsController();
    final theme = PageSettingsController(settings);
    final controller = EditorController(theme, settings);
    final vm = controller.viewModel;
    final key = GlobalKey<EditorViewState>();
    (vm.components.last.component.state as TextComponentState).replaceDocument(
      Document.fromJson([
        {'insert': 'Line\n' * 140},
      ]),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [FlutterQuillLocalizations.delegate],
        home: Scaffold(
          body: Column(
            children: [
              Expanded(
                child: EditorView(key: key, controller: controller),
              ),
              DocumentStatusBar(
                documentPath: null,
                reading: vm.reading,
                onJump: (page) => key.currentState!.jumpToPage(page),
                pageSettingsController: theme,
                documentSettingsController: settings,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();
    expect(vm.reading.value.words, 140);
    expect(vm.reading.value.total, greaterThan(2));
    expect(find.byType(PageRuler), findsOneWidget);
    void expectOutside() {
      final paper = tester.getRect(find.byType(editor.PageView));
      final ruler = tester.getRect(find.byType(PageRuler));
      expect(ruler.left, greaterThan(paper.right));
      expect(ruler.top, paper.top);
      expect(ruler.height, paper.height);
    }

    expectOutside();
    await tester.tap(find.textContaining('Page 1 of'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '2');
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(vm.reading.value.current, 2);
    expect(find.textContaining('Page 2 of'), findsOneWidget);
    await tester.tap(find.byTooltip('Show minimap'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsAtLeastNWidgets(2));
    expectOutside();
    theme.updatePageWidth(PageWidth.wide);
    await tester.pumpAndSettle();
    expectOutside();
    final minimap = find.byType(EditorMinimap);
    final marker = find.descendant(of: minimap, matching: find.text('2'));
    expect(marker, findsOneWidget);
    theme.updateRuler(false);
    await tester.pumpAndSettle();
    expect(find.byType(PageRuler), findsNothing);
    expect(minimap, findsOneWidget);
    expect(marker, findsNothing);
    theme.updateRuler(true);
    await tester.pumpAndSettle();
    expect(marker, findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    theme.dispose();
    settings.dispose();
  });
}
