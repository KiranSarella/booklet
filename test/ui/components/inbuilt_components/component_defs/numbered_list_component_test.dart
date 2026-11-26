import 'package:booklet/application/document_settings_controller.dart';
import 'package:booklet/application/page_settings_controller.dart';
import 'package:booklet/ui/components/component_box.dart';
import 'package:booklet/ui/components/component_snapshot.dart';
import 'package:booklet/ui/components/component_state.dart';
import 'package:booklet/ui/components/inbuilt_components/component_defs/numbered_list_component.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'custom markers survive sequence changes, style changes and snapshots',
    () {
      final component = NumberedListComponent(id: 'numbered');
      addTearDown(component.dispose);
      final state = component.state as NumberedListComponentState;
      state.sequenceNumber = 3;
      state.numberStyle = 'Custom';
      expect(state.formatNumber(3), '3.');
      state.customMarker = '3rd';
      state.sequenceNumber = 8;
      expect(state.formatNumber(8), '3rd');
      state.numberStyle = 'a.';
      expect(state.formatNumber(8), 'h.');
      state.numberStyle = 'Custom';
      expect(state.formatNumber(8), '3rd');
      final copy = ComponentSnapshot.capture(ComponentBox(component: component))
          .instantiate();
      addTearDown(copy.component.dispose);
      final copied = copy.component.state as NumberedListComponentState;
      expect(copied.numberStyle, 'Custom');
      expect(copied.formatNumber(1), '3rd');
      state.customMarker = '';
      expect(state.formatNumber(8), '');
    },
  );

  testWidgets('marker baseline aligns with the first content line', (
    tester,
  ) async {
    final settings = DocumentSettingsController();
    final theme = PageSettingsController(settings);
    final component = NumberedListComponent(id: 'alignment');
    addTearDown(component.dispose);
    addTearDown(theme.dispose);
    addTearDown(settings.dispose);
    component.initialize(
      delta: [
        {'insert': 'Item\n'},
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [FlutterQuillLocalizations.delegate],
        home: Scaffold(
          body: component.buildUI(
            theme: theme,
            componentState: component.state,
            isSelected: true,
            onSelect: () {},
            onCreateBelow: () {},
          ),
        ),
      ),
    );
    final marker = tester
        .state<EditableTextState>(find.byType(EditableText))
        .renderEditable;
    final contentFinder = find.byWidgetPredicate(
      (widget) =>
          widget is RichText && widget.text.toPlainText().contains('Item'),
    );
    final content = tester.renderObject<RenderParagraph>(contentFinder.first);
    final markerBaseline = marker
        .localToGlobal(
          Offset(
            0,
            marker.getDryBaseline(marker.constraints, TextBaseline.alphabetic)!,
          ),
        )
        .dy;
    final contentBaseline = content
        .localToGlobal(
          Offset(
            0,
            content.getDryBaseline(
              content.constraints,
              TextBaseline.alphabetic,
            )!,
          ),
        )
        .dy;
    expect(markerBaseline, closeTo(contentBaseline, 0.5));
  });

  testWidgets('custom marker preserves typed text on submit and blur', (
    tester,
  ) async {
    final settings = DocumentSettingsController();
    final theme = PageSettingsController(settings);
    final component = NumberedListComponent(id: 'numbered');
    addTearDown(component.dispose);
    addTearDown(theme.dispose);
    addTearDown(settings.dispose);
    final state = component.state as NumberedListComponentState;
    state.numberStyle = 'Custom';
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [FlutterQuillLocalizations.delegate],
        home: Scaffold(
          body: Column(
            children: [
              component.buildUI(
                theme: theme,
                componentState: state,
                isSelected: true,
                onSelect: () {},
                onCreateBelow: () {},
              ),
              TextButton(
                onPressed: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: const Text('Leave'),
              ),
            ],
          ),
        ),
      ),
    );
    final marker = find.byType(TextField);
    final field = tester.widget<TextField>(marker);
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
    await tester.enterText(marker, '1st');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(state.customMarker, '1st');
    expect(find.text('1st'), findsOneWidget);
    await tester.enterText(marker, 'Step 2');
    await tester.tap(find.text('Leave'));
    await tester.pump();
    expect(state.formatNumber(99), 'Step 2');
    expect(find.text('Step 2'), findsOneWidget);
  });
}
