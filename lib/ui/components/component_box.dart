import 'package:booklet/business/components_business/component_def.dart';
import 'package:booklet/ui/components/component.dart';
import 'package:booklet/ui/components/component_state.dart';
import 'package:booklet/ui/components/inbuilt_components/component_defs/code_block_component.dart';
import 'package:booklet/ui/components/inbuilt_components/component_defs/math_component.dart';
import 'package:booklet/application/page_settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';

class ComponentBox {
  ComponentBox({required this.component, List<dynamic>? delta}) {
    component.initialize(delta: delta);
  }

  Component component;
  bool hasFocusBar = false;
  final GlobalKey componentKey = GlobalKey();

  bool get isSelected => component.state.isSelected;

  set isSelected(bool value) => component.state.isSelected = value;

  bool get isFocused =>
      component.state.isFocused ||
      (component is ComponentFocusScope &&
          (component as ComponentFocusScope).hasFocusedChild);

  // Any component with an editable focus target gets the select-then-edit
  // two-tap flow; pure media pickers (image/video/audio) stay single-tap.
  bool get _supportsTapToEdit =>
      component.state is TextComponentState ||
      component.state is QuoteComponentState ||
      component.state is CodeBlockComponentState ||
      component.state is MathComponentState ||
      component.state is EmbedComponentState;

  Widget buildUI({
    required PageSettingsController theme,
    bool isNested = false,
    required VoidCallback onSelect,
    required VoidCallback onSelectRange,
    required ValueChanged<TextSelection?> onCreateBelow,
    required VoidCallback onBackspaceAtStart,
    required ValueChanged<bool> onMoveToAdjacentTextComponent,
    required Future<bool> Function(String text) onPasteText,
  }) {
    final isReadOnly = theme.documentSettingsController.isReadOnly;
    _applyReadOnly(isReadOnly);
    // Descendant focus protects editing from page shortcuts, but the outer
    // composition keeps its selection border while an inner field is active.
    final focused = component.state.isFocused && !isReadOnly;
    final selected = !isNested && isSelected;

    final state = component.state;
    if (state is TextComponentState) {
      state.showPlaceholderWhenIdle = isNested;
    }
    if (!isNested && isTextComponent && state is TextComponentState) {
      state.onBackspaceAtStart = isReadOnly ? null : onBackspaceAtStart;
      state.onPasteText = isReadOnly ? null : onPasteText;
      state.onMoveToAdjacentTextComponent = isReadOnly
          ? null
          : onMoveToAdjacentTextComponent;
    }

    Widget child = component.buildUI(
      theme: theme,
      componentState: component.state,
      isSelected: selected,
      onSelect: onSelect,
      onCreateBelow: () {
        onCreateBelow(
          isTextComponent && state is TextComponentState
              ? state.controller.selection
              : null,
        );
      },
    );

    if (_supportsTapToEdit && state is! TextComponentState) {
      // Read-only text stays interactive so it can be selected/copied; in
      // edit mode a single tap only selects, requiring a second tap to edit.
      child = AbsorbPointer(absorbing: !isReadOnly && !focused, child: child);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _handleTap(
        onSelect: onSelect,
        onSelectRange: onSelectRange,
        isReadOnly: isReadOnly,
      ),
      child: CustomPaint(
        // Keep selection decoration behind native platform views. Painting it
        // above a WebView creates an overlay that can intercept its input.
        painter: selected && !focused ? const _RainbowBorderPainter() : null,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: focused ? Colors.grey.shade400 : Colors.transparent,
              width: (focused || selected) ? 1.8 : 0,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  void _handleTap({
    required VoidCallback onSelect,
    required VoidCallback onSelectRange,
    required bool isReadOnly,
  }) {
    if (HardwareKeyboard.instance.isShiftPressed) {
      onSelectRange();
      return;
    }
    if (isReadOnly) {
      onSelect();
      return;
    }
    if (_supportsTapToEdit) {
      if (!isSelected) {
        onSelect();
        return;
      }
      if (!isFocused) {
        requestFocus();
        return;
      }
      return;
    }
    onSelect();
  }

  // Blocks mutation while still allowing selection/copy of the rendered text.
  void _applyReadOnly(bool isReadOnly) {
    final state = component.state;
    if (state is TextComponentState) {
      state.controller.readOnly = isReadOnly;
    } else if (state is QuoteComponentState) {
      state.quote.controller.readOnly = isReadOnly;
      state.author.controller.readOnly = isReadOnly;
    }
  }

  bool get isTextComponent => component.def.type == ComponentType.text;

  void requestFocus({bool markFocused = false}) {
    final state = component.state;
    final target = switch (state) {
      TextComponentState s => s.focusNode,
      QuoteComponentState s => s.quote.focusNode,
      CodeBlockComponentState s => s.focusNode,
      MathComponentState s => s.focusNode,
      EmbedComponentState s => s.focusNode,
      LocationComponentState s => s.focusNode,
      LinkComponentState s => s.urlFocusNode,
      _ => null,
    };
    if (target == null) return;
    // Nested selection must tell the page that focus is moving into this
    // field before Flutter delivers the asynchronous focus notification.
    if (markFocused) state.isFocused = true;
    target.requestFocus();
  }

  void clearFocus() {
    final state = component.state;
    state.isFocused = false;
    if (component is ComponentFocusScope) {
      (component as ComponentFocusScope).clearChildFocus();
    }
    if (state is TextComponentState) {
      state.focusNode.unfocus();
      _collapseSelection(state);
    } else if (state is QuoteComponentState) {
      state.quote.focusNode.unfocus();
      state.author.focusNode.unfocus();
      _collapseSelection(state.quote);
      _collapseSelection(state.author);
    } else if (state is CodeBlockComponentState) {
      state.focusNode.unfocus();
    } else if (state is MathComponentState) {
      state.focusNode.unfocus();
    } else if (state is EmbedComponentState) {
      state.focusNode.unfocus();
    } else if (state is LinkComponentState) {
      state.urlFocusNode.unfocus();
      state.titleFocusNode.unfocus();
    } else if (state is LocationComponentState) {
      state.focusNode.unfocus();
    } else if (state is AssetsComponentState) {
      state.focusNode.unfocus();
      if (!isSelected) state.controller.clearAssetSelection();
    }
  }

  void _collapseSelection(TextComponentState state) {
    final selection = state.controller.selection;
    if (!selection.isValid || selection.isCollapsed) {
      return;
    }
    state.controller.updateSelection(
      TextSelection.collapsed(offset: selection.extentOffset),
      ChangeSource.local,
    );
  }

  void dispose() {
    component.dispose();
  }
}

class _RainbowBorderPainter extends CustomPainter {
  const _RainbowBorderPainter();

  static const _gradient = LinearGradient(
    colors: [
      Colors.red,
      Colors.orange,
      // Colors.yellow,
      Colors.green,
      Colors.blue,
      Colors.indigo,
      Colors.purple,
    ],
  );

  @override
  void paint(Canvas canvas, Size size) {
    const width = 1.8;
    final rect = Offset.zero & size;
    final border = RRect.fromRectAndRadius(
      rect.deflate(width / 2),
      const Radius.circular(16 - width / 2),
    );
    canvas.drawRRect(
      border,
      Paint()
        ..shader = _gradient.createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  @override
  bool shouldRepaint(covariant _RainbowBorderPainter oldDelegate) => false;

  @override
  bool hitTest(Offset position) => false;
}
