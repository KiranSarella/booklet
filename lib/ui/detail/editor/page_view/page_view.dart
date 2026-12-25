import 'package:booklet/ui/detail/editor/page_settings/page_texture_painter.dart';
import 'package:booklet/ui/components/focus_bar.dart';
import 'package:booklet/business/page_content.dart';
import 'package:booklet/ui/components/component_box.dart';
import 'package:booklet/ui/components/component_state.dart';
import 'package:booklet/application/page_settings_controller.dart';
import 'package:flutter/material.dart';

class PageView extends StatelessWidget {
  const PageView({
    super.key,
    this.viewportHeight = double.infinity,
    this.pageTop = 0,
    this.readerLayout = false,
    this.previewIndex,
    this.preview,
    this.fillAvailableWidth = false,
    this.searchComponents = const {},
    this.activeSearchComponent,
    required this.editorTheme,
    required this.page,
    required this.onSelectComponent,
    required this.onSelectComponentRange,
    required this.onCreateEntryBelow,
    required this.onBackspaceAtStart,
    required this.onPasteText,
    required this.onTapEmptySpace,
    required this.onMoveToAdjacentTextComponent,
  });

  final int? previewIndex;
  final Widget? preview;
  final double viewportHeight, pageTop;
  final bool readerLayout;
  final bool fillAvailableWidth;
  final Set<ComponentBox> searchComponents;
  final ComponentBox? activeSearchComponent;
  final PageSettingsController editorTheme;
  final PageContent? page;
  final ValueChanged<ComponentBox> onSelectComponent;
  final ValueChanged<ComponentBox> onSelectComponentRange;
  final void Function(int index, TextSelection? selection) onCreateEntryBelow;
  final ValueChanged<int> onBackspaceAtStart;
  final Future<bool> Function(int index, String text) onPasteText;
  final VoidCallback onTapEmptySpace;
  final void Function(int index, bool moveDown) onMoveToAdjacentTextComponent;

  int? _numberedSequenceAt(int index) {
    final components = page?.components;
    if (components == null ||
        components[index].component.state is! NumberedListComponentState) {
      return null;
    }
    final currentState =
        components[index].component.state as NumberedListComponentState;
    var number = 0;
    for (var previousIndex = index - 1; previousIndex >= 0; previousIndex--) {
      final previousState = components[previousIndex].component.state;
      if (previousState is! NumberedListComponentState ||
          previousState.nestingLevel < currentState.nestingLevel) {
        break;
      }
      if (previousState.nestingLevel == currentState.nestingLevel) {
        number = previousState.sequenceNumber;
        break;
      }
    }
    return currentState.customSequenceNumber ?? (number == 0 ? 1 : number + 1);
  }

  Widget _buildComponent(int index) {
    final component = page!.components[index];
    final state = component.component.state;
    if (state is NumberedListComponentState) {
      state.sequenceNumber = _numberedSequenceAt(index) ?? 1;
    }

    return Padding(
      key: component.componentKey,
      padding: const EdgeInsets.only(bottom: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: searchComponents.contains(component)
              ? Colors.amber.withValues(
                  alpha: component == activeSearchComponent ? 0.24 : 0.10,
                )
              : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: component.buildUI(
          theme: editorTheme,
          onSelect: () => onSelectComponent(component),
          onSelectRange: () => onSelectComponentRange(component),
          onCreateBelow: (selection) => onCreateEntryBelow(index, selection),
          onBackspaceAtStart: () => onBackspaceAtStart(index),
          onMoveToAdjacentTextComponent: (moveDown) =>
              onMoveToAdjacentTextComponent(index, moveDown),
          onPasteText: (text) => onPasteText(index, text),
        ),
      ),
    );
  }

  List<Widget> _buildComponents() {
    final components = page?.components ?? const <ComponentBox>[];
    final widgets = <Widget>[];
    var index = 0;
    while (index < components.length) {
      if (index == previewIndex && preview != null) widgets.add(preview!);
      if (!components[index].hasFocusBar) {
        widgets.add(_buildComponent(index++));
        continue;
      }
      final run = <Widget>[];
      while (index < components.length &&
          components[index].hasFocusBar &&
          (run.isEmpty || index != previewIndex)) {
        run.add(_buildComponent(index++));
      }
      widgets.add(
        FocusBar(
          color: editorTheme.styleColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: run,
          ),
        ),
      );
    }
    if (index == previewIndex && preview != null) widgets.add(preview!);
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final pageTheme = Theme.of(context).copyWith(
      brightness: editorTheme.effectiveBrightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: editorTheme.styleColor,
        brightness: editorTheme.effectiveBrightness,
      ),
    );

    final wide = fillAvailableWidth || editorTheme.fillsViewport;
    return Theme(
      data: pageTheme,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTapEmptySpace,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: wide
                  ? double.infinity
                  : editorTheme.maxContentWidth ?? double.infinity,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // A4 portrait proportions are a minimum, so long pages can grow.
                final minHeight = wide
                    ? (readerLayout ? 0.0 : 900.0)
                    : constraints.maxWidth * 297 / 210;
                return Container(
                  constraints: BoxConstraints(minHeight: minHeight),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: editorTheme.pageBackgroundColor,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.passthrough,
                    children: [
                      if (editorTheme.textureEnabled ||
                          editorTheme.borderEnabled)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: PageArtwork(
                              theme: editorTheme,
                              framePage: !wide,
                              viewportHeight: viewportHeight,
                              pageTop: pageTop,
                            ),
                          ),
                        ),
                      Padding(
                        padding: EdgeInsets.all(
                          readerLayout && editorTheme.borderEnabled
                              ? 40
                              : readerLayout
                              ? (MediaQuery.sizeOf(context).width < 600
                                    ? 12
                                    : 32)
                              : 60,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: _buildComponents(),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
