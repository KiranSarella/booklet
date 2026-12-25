import 'package:booklet/ui/sidebar/ai/ai_chat_vm.dart';
import 'package:booklet/ui/sidebar/ai/ai_page_preview.dart';
import 'package:booklet/ui/components/composed/composed_component.dart';
import 'package:booklet/ui/components/inbuilt_components/component_defs/text_component.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;

import 'dart:async';

import 'package:flutter/material.dart' hide PageView;
import 'package:flutter/services.dart';
import 'package:booklet/ui/detail/editor/editor_search.dart';

import 'package:booklet/application/editor_controller.dart';
import 'package:booklet/application/page_settings_controller.dart';
import 'package:booklet/ui/components/component_box.dart';
import 'package:booklet/ui/components/component_state.dart';
import 'package:booklet/ui/detail/editor/editor_vm.dart';
import 'package:booklet/ui/detail/editor/editor_minimap.dart';
import 'package:booklet/ui/detail/editor/table_of_contents_button.dart';
import 'package:booklet/ui/detail/editor/options_dock/opitons_dock.dart';
import 'package:booklet/ui/detail/editor/page_view/page_view.dart';

import 'reading_metrics.dart';
import 'page_ruler.dart';

enum _ComponentMenuAction { selectAll, copy, copyAsPlainText, paste }

class EditorView extends StatefulWidget {
  const EditorView({super.key, required this.controller, this.chat});
  final AiChatVM? chat;

  final EditorController controller;

  @override
  State<EditorView> createState() => EditorViewState();
}

class EditorViewState extends State<EditorView> {
  final ScrollController _scrollController = ScrollController();
  final _paperKey = GlobalKey();
  double _paperTop = 0;
  ReadingEstimate _estimate = emptyEstimate;
  Timer? _countTimer;

  void _measure() {
    if (!mounted || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    final paper = _paperKey.currentContext?.findRenderObject();
    if (!position.hasContentDimensions ||
        paper is! RenderBox ||
        !paper.hasSize) {
      return;
    }
    _viewModel.reading.value = measureReading(
      paper.size.height,
      position.pixels - _paperTop,
      position.pixels,
      position.maxScrollExtent,
      _estimate,
    );
  }

  void jumpToPage(int page) {
    if (!_scrollController.hasClients) return;
    final target = page <= 1 ? 0.0 : _paperTop + (page - 1) * pageStep;
    _scrollController.animateTo(
      target.clamp(0.0, _scrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
  }

  final GlobalKey _viewportKey = GlobalKey();
  TextComponentState? _highlightTarget;

  void _captureHighlightSelection() {
    _highlightTarget = null;
    final selectedFields = <TextComponentState>[];
    for (final box in _viewModel.components) {
      final state = box.component.state;
      final fields = switch (state) {
        TextComponentState() => [state],
        QuoteComponentState() => [state.quote, state.author],
        _ => <TextComponentState>[],
      };
      for (final field in fields) {
        final selection = field.controller.selection;
        if (!selection.isValid || selection.isCollapsed) continue;
        if (field.focusNode.hasFocus) {
          _highlightTarget = field;
          return;
        }
        selectedFields.add(field);
      }
    }
    // A toolbar or keyboard action may take focus without clearing selection.
    // Only fall back when the selected range identifies one unambiguous field.
    if (selectedFields.length == 1) {
      _highlightTarget = selectedFields.single;
    }
  }

  TextComponentState? get _formattingTarget {
    if (widget.controller.documentSettingsController.isReadOnly ||
        _viewModel.selectedComponents.length > 1) {
      return null;
    }
    final component = _viewModel.selectedComponent?.component;
    if (component is TextComponent) {
      final state = component.state;
      final selection = state.controller.selection;
      return selection.isValid && !selection.isCollapsed ? state : null;
    }
    if (component is! ComposedComponent) return null;
    Iterable<TextComponentState> textFields(ComponentState state) sync* {
      if (state is TextComponentState) {
        yield state;
      } else if (state is QuoteComponentState) {
        yield state.quote;
        yield state.author;
      } else if (state is ComposedState) {
        for (final child in state.leaves.values) {
          yield* textFields(child.component.state);
        }
      }
    }

    final ranges = <TextComponentState>[];
    for (final field in textFields(component.state)) {
      final selection = field.controller.selection;
      if (!selection.isValid || selection.isCollapsed) continue;
      if (field.focusNode.hasFocus) return field;
      ranges.add(field);
    }
    // Clicking the toolbar may temporarily move focus away from the editor.
    return ranges.length == 1 ? ranges.single : null;
  }

  static final _inlineAttributes = <String, quill.Attribute>{
    'bold': quill.Attribute.bold,
    'italic': quill.Attribute.italic,
    'strike': quill.Attribute.strikeThrough,
    'code': quill.Attribute.inlineCode,
  };

  Set<String> get _activeInlineFormats {
    final style = _formattingTarget?.controller.getSelectionStyle();
    return {
      for (final entry in _inlineAttributes.entries)
        if (style?.attributes[entry.value.key]?.value == entry.value.value)
          entry.key,
    };
  }

  void _toggleInlineFormat(String key) {
    final target = _formattingTarget;
    final attribute = _inlineAttributes[key];
    if (target == null || attribute == null) return;
    final active = _activeInlineFormats.contains(key);
    target.controller.formatSelection(
      active ? quill.Attribute.clone(attribute, null) : attribute,
    );
    target.focusNode.requestFocus();
  }

  bool _showMinimap = false;
  bool _showSearch = false;
  bool _showReplace = false;
  bool _searchCaseSensitive = false;
  final _replaceController = TextEditingController();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode(debugLabel: 'editor-search');
  int _searchIndex = 0;
  EditorSearchMatch? _activeSearchMatch;

  void _clearSearchSelection() {
    final match = _activeSearchMatch;
    _activeSearchMatch = null;
    if (match != null && _viewModel.components.contains(match.component)) {
      match.clearSelection();
    }
  }

  List<EditorSearchMatch> get _searchMatches => _showSearch
      ? findEditorMatches(
          _viewModel.components,
          _searchController.text,
          caseSensitive: _searchCaseSensitive,
        )
      : const [];

  void _replaceSearch({bool all = false}) {
    if (widget.controller.documentSettingsController.isReadOnly) return;
    final count = _viewModel.replaceSearchMatches(
      _searchController.text,
      _replaceController.text,
      caseSensitive: _searchCaseSensitive,
      matchIndex: all ? null : _searchIndex,
    );
    if (count == 0) return;
    _navigateSearch(0);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Replaced $count ${count == 1 ? 'match' : 'matches'}'),
      ),
    );
  }

  void revealBookletMatch(
    String query,
    int index, {
    bool caseSensitive = false,
  }) {
    _clearSearchSelection();
    final matches = findEditorMatches(
      _viewModel.components,
      query,
      caseSensitive: caseSensitive,
    );
    if (index < 0 || index >= matches.length) return;
    final match = matches[index];
    match.select();
    _activeSearchMatch = match;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _viewModel.components.contains(match.component)) {
        _scrollToComponent(match.component);
      }
    });
  }

  void _openSearch() {
    setState(() => _showSearch = true);
    _searchFocusNode.requestFocus();
    _searchController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _searchController.text.length,
    );
  }

  void _closeSearch() {
    _clearSearchSelection();
    setState(() {
      _showSearch = false;
      _showReplace = false;
    });
    _pageFocusNode.requestFocus();
  }

  void _navigateSearch(int step, {bool reset = false}) {
    _clearSearchSelection();
    final matches = _searchMatches;
    setState(() {
      _searchIndex = matches.isEmpty || reset
          ? 0
          : (_searchIndex + step) % matches.length;
    });
    if (matches.isEmpty) return;
    final match = matches[_searchIndex];
    // Keep typing in the search field while selecting the result in the page.
    match.select();
    _activeSearchMatch = match;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _viewModel.components.contains(match.component)) {
        _scrollToComponent(match.component);
      }
    });
  }

  final _optionsDockKey = GlobalKey<OptionsDockState>();
  final FocusNode _pageFocusNode = FocusNode(debugLabel: 'page-shortcuts');

  EditorVM get _viewModel => widget.controller.viewModel;

  void selectComponent(ComponentBox component) {
    // Don't steal focus back to the page when this selection is the result
    // of the component's own text field gaining focus (entering edit mode).
    final claimPageFocus = !component.isFocused;
    setState(() => _viewModel.selectComponent(component));
    if (claimPageFocus) {
      _pageFocusNode.requestFocus();
    }
  }

  void selectComponentRange(ComponentBox component) {
    final claimPageFocus = !component.isFocused;
    setState(() => _viewModel.selectComponentRange(component));
    if (claimPageFocus) {
      _pageFocusNode.requestFocus();
    }
  }

  KeyEventResult _handlePageKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    final selected = _viewModel.selectedComponent;
    if (event is KeyDownEvent &&
        node.hasPrimaryFocus &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter) &&
        !keyboard.isControlPressed &&
        !keyboard.isMetaPressed &&
        !keyboard.isAltPressed &&
        !keyboard.isShiftPressed &&
        !widget.controller.documentSettingsController.isReadOnly &&
        selected != null &&
        selected.isTextComponent &&
        !selected.isFocused) {
      selected.requestFocus();
      return KeyEventResult.handled;
    }
    if (node.hasPrimaryFocus &&
        !keyboard.isControlPressed &&
        !keyboard.isMetaPressed &&
        _scrollController.hasClients) {
      final position = _scrollController.position;
      double? target;
      if (event.logicalKey == LogicalKeyboardKey.space &&
          !keyboard.isAltPressed) {
        target =
            position.pixels +
            (keyboard.isShiftPressed ? -1 : 1) * position.viewportDimension;
      }
      if (target != null) {
        unawaited(
          _scrollController.animateTo(
            target.clamp(position.minScrollExtent, position.maxScrollExtent),
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
          ),
        );
        return KeyEventResult.handled;
      }
    }
    if (HardwareKeyboard.instance.isShiftPressed) {
      final selected = _viewModel.selectedComponent;
      if (selected == null || selected.isFocused) {
        return KeyEventResult.ignored;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        setState(() => _viewModel.extendSelectionWithArrowKey(true));
        _revealKeyboardSelection(true);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        setState(() => _viewModel.extendSelectionWithArrowKey(false));
        _revealKeyboardSelection(false);
        return KeyEventResult.handled;
      }
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown ||
        event.logicalKey == LogicalKeyboardKey.arrowUp) {
      final selected = _viewModel.selectedComponent;
      if (selected != null && !selected.isFocused) {
        setState(
          () => _viewModel.moveSelectedComponent(
            event.logicalKey == LogicalKeyboardKey.arrowDown,
          ),
        );
        _revealKeyboardSelection(
          event.logicalKey == LogicalKeyboardKey.arrowDown,
        );
        return KeyEventResult.handled;
      }
    }
    final isCommandPressed =
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed;
    if (isCommandPressed && event.logicalKey == LogicalKeyboardKey.keyC) {
      final selectedComponent = _viewModel.selectedComponent;
      if (selectedComponent == null || selectedComponent.isFocused) {
        return KeyEventResult.ignored;
      }
      copySelectedComponents();
      return KeyEventResult.handled;
    }
    if (isCommandPressed && event.logicalKey == LogicalKeyboardKey.keyV) {
      if (_viewModel.selectedComponent?.isFocused ?? false) {
        return KeyEventResult.ignored;
      }
      if (!widget.controller.canPasteComponents) {
        return KeyEventResult.ignored;
      }
      pasteComponents();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void copySelectedComponents() {
    unawaited(widget.controller.copySelectedComponents());
  }

  void pasteComponents() {
    unawaited(_pasteComponentsAsync());
  }

  Future<void> _pasteComponentsAsync() async {
    final pasted = await widget.controller.pasteComponents();
    if (!mounted || pasted.isEmpty) {
      return;
    }
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToComponent(pasted.last);
    });
  }

  void clearSelectionAndFocus() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_viewModel.selectedComponent != null) {
      setState(_viewModel.clearSelectedComponent);
    }
    _pageFocusNode.requestFocus();
  }

  EditorVM get viewModel => _viewModel;

  void dismissOptionsMenu() {
    _optionsDockKey.currentState?.dismissMenu();
  }

  void _createEntryBelow(int index, TextSelection? selection) {
    late final ComponentBox newComponent;
    setState(() {
      newComponent = _viewModel.createComponentBelow(
        index,
        selection: selection,
      );
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToComponent(newComponent);
      newComponent.requestFocus();
    });
  }

  void _moveToTextComponent(int index, bool moveDown) {
    final components = _viewModel.components;
    var targetIndex = index + (moveDown ? 1 : -1);
    while (targetIndex >= 0 && targetIndex < components.length) {
      final target = components[targetIndex];
      if (target.component.state is TextComponentState) {
        setState(() => _viewModel.selectComponent(target));
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) target.requestFocus();
        });
        return;
      }
      targetIndex += moveDown ? 1 : -1;
    }
  }

  Future<bool> _pasteTextAt(int index, String text) async {
    ComponentBox? last;
    setState(() {
      last = _viewModel.pasteTextLines(index, text);
    });
    final target = last;
    if (target == null) return false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToComponent(target);
      target.requestFocus();
    });
    return true;
  }

  void _mergeTextComponentWithPrevious(int index) {
    ComponentBox? previousComponent;
    setState(() {
      previousComponent = _viewModel.mergeTextComponentWithPrevious(index);
    });
    if (previousComponent == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToComponent(previousComponent!);
      if (previousComponent!.isTextComponent) {
        previousComponent!.requestFocus();
      }
    });
  }

  void addComponentBelowSelected(String type) {
    final selectedComponent = _viewModel.selectedComponent;
    final selectedIndex = selectedComponent == null
        ? -1
        : _viewModel.components.indexOf(selectedComponent);
    late final ComponentBox newComponent;
    setState(() {
      newComponent = _viewModel.createComponentBelowType(selectedIndex, type);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToComponent(newComponent);
      newComponent.requestFocus();
    });
  }

  /*

May this day of your birth be auspicious!

*/

  void deleteSelectedComponent() {
    setState(_viewModel.deleteSelectedComponent);
  }

  void transformSelectedComponent(String type) {
    setState(() => _viewModel.transformSelectedComponent(type));
  }

  void _revealKeyboardSelection(bool moveDown) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final componentContext =
          _viewModel.selectedComponent?.componentKey.currentContext;
      if (componentContext == null) return;
      unawaited(
        Scrollable.ensureVisible(
          componentContext,
          alignment: moveDown ? 1 : 0,
          alignmentPolicy: moveDown
              ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
              : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        ),
      );
    });
  }

  void _scrollToComponent(ComponentBox component) {
    final componentContext = component.componentKey.currentContext;
    if (componentContext == null) {
      return;
    }

    Scrollable.ensureVisible(
      componentContext,
      alignment: 0.5,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_measure);
    FocusManager.instance.addEarlyKeyEventHandler(_handleHistoryKey);
    FocusManager.instance.addEarlyKeyEventHandler(_handleScrollBoundaryKey);
  }

  KeyEventResult _handleScrollBoundaryKey(KeyEvent event) {
    if ((event is! KeyDownEvent && event is! KeyRepeatEvent) ||
        (!_pageFocusNode.hasFocus && _viewModel.selectedComponent != null) ||
        ModalRoute.of(context)?.isCurrent == false ||
        !_scrollController.hasClients) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    if (!keyboard.isAltPressed ||
        keyboard.isShiftPressed ||
        keyboard.isControlPressed ||
        keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      scrollToTop();
    } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      scrollToBottom();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void scrollToTop() => _scrollToBoundary(bottom: false);

  void scrollToBottom() => _scrollToBoundary(bottom: true);

  void _scrollToBoundary({required bool bottom}) {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    unawaited(
      _scrollController.animateTo(
        bottom ? position.maxScrollExtent : position.minScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      ),
    );
  }

  void applyHistory({bool redo = false}) {
    redo ? _viewModel.redo() : _viewModel.undo();
    _pageFocusNode.requestFocus();
  }

  KeyEventResult _handleHistoryKey(KeyEvent event) {
    if (event is! KeyDownEvent || !_pageFocusNode.hasFocus) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    if (!keyboard.isMetaPressed && !keyboard.isControlPressed) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyZ) {
      applyHistory(redo: keyboard.isShiftPressed);
      return KeyEventResult.handled;
    }
    if (keyboard.isControlPressed &&
        event.logicalKey == LogicalKeyboardKey.keyY) {
      applyHistory(redo: true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_handleHistoryKey);
    FocusManager.instance.removeEarlyKeyEventHandler(_handleScrollBoundaryKey);
    _replaceController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _countTimer?.cancel();
    _scrollController.dispose();
    _pageFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, alt: true): _openSearch,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true):
            _openSearch,
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true): _openSearch,
        if (_showSearch)
          const SingleActivator(LogicalKeyboardKey.escape): _closeSearch,
      },
      child: ListenableBuilder(
        listenable: Listenable.merge([
          widget.controller,
          widget.controller.editorTheme,
          widget.chat,
          widget.controller.documentSettingsController,
          ..._viewModel.components.map((box) => box.component.state),
        ]),
        builder: (context, _) {
          final preview = widget.chat?.preview;
          final previewIndex = preview?.target.index(widget.controller);
          final matches = _searchMatches;
          final widePage =
              widget.controller.editorTheme.pageWidth == PageWidth.wide;
          const pageMargin = 90.0;
          final showRuler = widget.controller.editorTheme.showRuler;
          final gutter = showRuler ? 60.0 : 0.0;
          const minimapLeft = 64.0;
          const minimapWidth = 172.0;
          const minimapGap = 16.0;
          final pageTop = widePage && !_showMinimap ? 0.0 : pageMargin;
          _paperTop = pageTop;
          _countTimer?.cancel();
          _countTimer = Timer(const Duration(milliseconds: 180), () {
            _estimate = estimateReading(
              _viewModel.components.map((box) => box.component.state),
            );
            _measure();
          });
          WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
          return Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: clearSelectionAndFocus,
                child: Focus(
                  focusNode: _pageFocusNode,
                  onKeyEvent: _handlePageKeyEvent,
                  child: ColoredBox(
                    color: widePage && !showRuler
                        ? widget.controller.editorTheme.pageBackgroundColor
                        : Theme.of(context).scaffoldBackgroundColor,
                    child: LayoutBuilder(
                      builder: (context, viewport) =>
                          NotificationListener<ScrollMetricsNotification>(
                            onNotification: (event) {
                              if (event.depth == 0) _measure();
                              return false;
                            },
                            child: SingleChildScrollView(
                              key: _viewportKey,
                              controller: _scrollController,
                              padding: EdgeInsets.fromLTRB(
                                _showMinimap
                                    ? minimapLeft + minimapWidth + minimapGap
                                    : (widePage ? 0 : pageMargin),
                                pageTop,
                                widePage ? 0 : pageMargin - gutter,
                                widePage ? 0 : pageMargin,
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: widePage
                                        ? double.infinity
                                        : PageSettingsController
                                                  .normalContentWidth +
                                              gutter,
                                  ),
                                  child: Stack(
                                    children: [
                                      Padding(
                                        padding: EdgeInsets.only(right: gutter),
                                        child: Container(
                                          key: _paperKey,
                                          decoration: BoxDecoration(
                                            boxShadow: widePage
                                                ? null
                                                : [
                                                    BoxShadow(
                                                      color: Colors.grey
                                                          .withValues(
                                                            alpha: 0.1,
                                                          ),
                                                      blurRadius: 30,
                                                      offset: const Offset(
                                                        0,
                                                        -2,
                                                      ),
                                                    ),
                                                  ],
                                          ),
                                          child: PageView(
                                            viewportHeight: viewport.maxHeight,
                                            pageTop: pageTop,
                                            previewIndex: previewIndex,
                                            preview:
                                                preview != null &&
                                                    previewIndex != null
                                                ? AiPagePreview(
                                                    key: ObjectKey(
                                                      preview.turn,
                                                    ),
                                                    chat: widget.chat!,
                                                    editor: widget.controller,
                                                    turn: preview.turn,
                                                  )
                                                : null,
                                            fillAvailableWidth: widePage,
                                            searchComponents: matches
                                                .map((m) => m.component)
                                                .toSet(),
                                            activeSearchComponent:
                                                matches.isEmpty
                                                ? null
                                                : matches[_searchIndex %
                                                          matches.length]
                                                      .component,
                                            editorTheme:
                                                widget.controller.editorTheme,
                                            page:
                                                widget.controller.selectedPage,
                                            onSelectComponent: selectComponent,
                                            onSelectComponentRange:
                                                selectComponentRange,
                                            onCreateEntryBelow:
                                                _createEntryBelow,
                                            onBackspaceAtStart:
                                                _mergeTextComponentWithPrevious,
                                            onMoveToAdjacentTextComponent:
                                                _moveToTextComponent,
                                            onPasteText: _pasteTextAt,
                                            onTapEmptySpace:
                                                clearSelectionAndFocus,
                                          ),
                                        ),
                                      ),
                                      if (showRuler)
                                        Positioned(
                                          right: 8,
                                          top: 0,
                                          bottom: 0,
                                          width: 44,
                                          child: PageRuler(
                                            metrics: _viewModel.reading,
                                            onJump: jumpToPage,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 82,
                left: 12,
                child: TableOfContentsButton(
                  components: () => _viewModel.components,
                  onSelected: (component) {
                    if (!_viewModel.components.contains(component)) return;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _scrollToComponent(component);
                    });
                  },
                ),
              ),
              Positioned(
                top: 130,
                left: 12,
                child: IconButton(
                  tooltip: _showMinimap ? 'Hide minimap' : 'Show minimap',
                  isSelected: _showMinimap,
                  icon: const Icon(Icons.map_outlined),
                  selectedIcon: const Icon(Icons.map),
                  onPressed: () => setState(() => _showMinimap = !_showMinimap),
                ),
              ),
              Positioned(
                top: 178,
                left: 12,
                child: IconButton(
                  tooltip: 'Find in page (Alt+F)',
                  icon: const Icon(Icons.search),
                  onPressed: _openSearch,
                ),
              ),
              if (!widget.controller.documentSettingsController.isReadOnly)
                Positioned(
                  top: 226,
                  left: 12,
                  child: PopupMenuButton<_ComponentMenuAction>(
                    tooltip: 'Component actions',
                    icon: const Icon(Icons.more_horiz),
                    position: PopupMenuPosition.under,
                    onSelected: (action) async {
                      switch (action) {
                        case _ComponentMenuAction.selectAll:
                          setState(_viewModel.selectAllComponents);
                          _pageFocusNode.requestFocus();
                        case _ComponentMenuAction.copy:
                          copySelectedComponents();
                        case _ComponentMenuAction.copyAsPlainText:
                          final text = _viewModel
                              .selectedComponentsAsPlainText();
                          if (text.isNotEmpty) {
                            await Clipboard.setData(ClipboardData(text: text));
                          }
                        case _ComponentMenuAction.paste:
                          pasteComponents();
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: _ComponentMenuAction.selectAll,
                        enabled: _viewModel.components.isNotEmpty,
                        child: const Text('Select all'),
                      ),
                      PopupMenuItem(
                        value: _ComponentMenuAction.copy,
                        enabled: _viewModel.selectedComponent != null,
                        child: const Text('Copy components'),
                      ),
                      PopupMenuItem(
                        value: _ComponentMenuAction.copyAsPlainText,
                        enabled: _viewModel.selectedComponent != null,
                        child: const Text('Copy as plain text'),
                      ),
                      PopupMenuItem(
                        value: _ComponentMenuAction.paste,
                        enabled: widget.controller.canPasteComponents,
                        child: const Text('Paste components'),
                      ),
                    ],
                  ),
                ),
              if (_showMinimap)
                Positioned(
                  top: pageTop,
                  bottom: 24,
                  left: minimapLeft,
                  width: minimapWidth,
                  child: EditorMinimap(
                    showRuler: showRuler,
                    pageTop: pageTop,
                    reading: _viewModel.reading,
                    onJump: jumpToPage,
                    components: List.of(_viewModel.components),
                    scrollController: _scrollController,
                    viewportKey: _viewportKey,
                    onNavigate: _scrollToComponent,
                  ),
                ),
              Positioned.fill(
                child: OptionsDock(
                  theme: _viewModel.theme,
                  documentPath: widget.controller.documentPath,
                  documentComponents: [
                    for (final page in _viewModel.loadedPages)
                      for (final box in page.components)
                        if (box.component.state is ComposedState)
                          (box.component.state as ComposedState).template,
                  ],
                  canFormatText: _formattingTarget != null,
                  activeInlineFormats: _activeInlineFormats,
                  onInlineFormat: _toggleInlineFormat,
                  onHighlightAction: _captureHighlightSelection,
                  onHighlightSelected: (color) {
                    if (widget
                        .controller
                        .documentSettingsController
                        .isReadOnly) {
                      _highlightTarget?.highlightReadingSelection(color);
                    }
                  },
                  key: _optionsDockKey,
                  onComponentSelected: addComponentBelowSelected,
                  onComponentTransformed: transformSelectedComponent,
                  onFocusBarToggled: () =>
                      setState(_viewModel.toggleFocusBarOnSelection),
                  onComponentDeleted: deleteSelectedComponent,
                  onListStyleChanged: (style) =>
                      _viewModel.setSelectedListStyle(style),
                  hasSelection: _viewModel.selectedComponent != null,
                  hasFocusBar: _viewModel.selectedHasFocusBar,
                  canTransformSelection:
                      _viewModel.canTransformSelectedComponent,
                  selectedListKind: _viewModel.selectedListKind,
                  selectedListStyle: _viewModel.selectedListStyle,
                  selectedListStyleOptions: _viewModel.selectedListStyleOptions,
                  isReadOnly:
                      widget.controller.documentSettingsController.isReadOnly,
                ),
              ),
              if (_showSearch)
                Positioned(
                  top: 62,
                  right: 24,
                  left: 72,
                  child: Align(
                    alignment: Alignment.topRight,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Material(
                        elevation: 8,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  IconButton(
                                    tooltip: _showReplace
                                        ? 'Hide replace'
                                        : 'Show replace',
                                    isSelected: _showReplace,
                                    icon: Icon(
                                      _showReplace
                                          ? Icons.expand_more
                                          : Icons.chevron_right,
                                    ),
                                    onPressed: () {
                                      setState(
                                        () => _showReplace = !_showReplace,
                                      );
                                      if (!_showReplace) {
                                        _searchFocusNode.requestFocus();
                                      }
                                    },
                                  ),
                                  Expanded(
                                    child: TextField(
                                      controller: _searchController,
                                      focusNode: _searchFocusNode,
                                      decoration: const InputDecoration(
                                        hintText: 'Find in page',
                                        border: InputBorder.none,
                                        isDense: true,
                                      ),
                                      onChanged: (_) =>
                                          _navigateSearch(0, reset: true),
                                      onSubmitted: (_) {
                                        _navigateSearch(
                                          HardwareKeyboard
                                                  .instance
                                                  .isShiftPressed
                                              ? -1
                                              : 1,
                                        );
                                        _searchFocusNode.requestFocus();
                                      },
                                    ),
                                  ),
                                  Text(
                                    _searchController.text.isEmpty
                                        ? ''
                                        : matches.isEmpty
                                        ? 'No results'
                                        : '${_searchIndex % matches.length + 1}/${matches.length}',
                                  ),
                                  IconButton(
                                    tooltip: 'Match case',
                                    isSelected: _searchCaseSensitive,
                                    icon: const Icon(Icons.text_fields),
                                    onPressed: () {
                                      setState(
                                        () => _searchCaseSensitive =
                                            !_searchCaseSensitive,
                                      );
                                      _navigateSearch(0, reset: true);
                                    },
                                  ),
                                  IconButton(
                                    tooltip: 'Previous match (Shift+Enter)',
                                    icon: const Icon(Icons.keyboard_arrow_up),
                                    onPressed: matches.isEmpty
                                        ? null
                                        : () => _navigateSearch(-1),
                                  ),
                                  IconButton(
                                    tooltip: 'Next match (Enter)',
                                    icon: const Icon(Icons.keyboard_arrow_down),
                                    onPressed: matches.isEmpty
                                        ? null
                                        : () => _navigateSearch(1),
                                  ),
                                  IconButton(
                                    tooltip: 'Close search (Esc)',
                                    icon: const Icon(Icons.close),
                                    onPressed: _closeSearch,
                                  ),
                                ],
                              ),
                              if (_showReplace)
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _replaceController,
                                        enabled: !widget
                                            .controller
                                            .documentSettingsController
                                            .isReadOnly,
                                        decoration: const InputDecoration(
                                          hintText: 'Replace with',
                                          border: InputBorder.none,
                                          isDense: true,
                                        ),
                                        onSubmitted: (_) => _replaceSearch(),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed:
                                          matches.isEmpty ||
                                              widget
                                                  .controller
                                                  .documentSettingsController
                                                  .isReadOnly
                                          ? null
                                          : () => _replaceSearch(),
                                      child: const Text('Replace'),
                                    ),
                                    TextButton(
                                      onPressed:
                                          matches.isEmpty ||
                                              widget
                                                  .controller
                                                  .documentSettingsController
                                                  .isReadOnly
                                          ? null
                                          : () => _replaceSearch(all: true),
                                      child: const Text('Replace all'),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
