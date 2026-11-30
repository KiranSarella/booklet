import 'package:booklet/ui/components/media/preview_size.dart';
import 'package:booklet/ui/components/component_fullscreen_preview.dart';
import 'package:flutter/material.dart';
import 'package:booklet/application/page_settings_controller.dart';
import 'package:booklet/business/components_business/component_def.dart';
import 'package:booklet/business/components_business/inbuilt_components/inbuit_components_definations.dart';
import 'package:booklet/ui/components/component.dart';
import 'package:booklet/ui/components/component_state.dart';
import 'package:booklet/ui/components/drawing/drawing_document.dart';
import 'package:booklet/ui/components/drawing/drawing_editor.dart';

class DrawingComponent implements Component {
  DrawingComponent({required this.id});
  @override
  final String id;
  @override
  final DrawingComponentState state = DrawingComponentState();
  @override
  ComponentDef get def => DrawingComponentDef();
  @override
  Object? get output => state.output;
  @override
  List<dynamic>? get textDelta => null;
  @override
  void initialize({List<dynamic>? delta}) {}
  @override
  void dispose() => state.dispose();
  @override
  Widget buildUI({
    required PageSettingsController theme,
    required ComponentState componentState,
    required bool isSelected,
    required VoidCallback onSelect,
    required VoidCallback onCreateBelow,
  }) {
    return ListenableBuilder(
      listenable: Listenable.merge([state, theme.documentSettingsController]),
      builder: (context, _) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onSelect,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected)
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 8,
                    children: [
                      if (state.preview != null &&
                          !theme.documentSettingsController.isReadOnly)
                        for (final size in PreviewSize.values)
                          PreviewSizeButton(
                            size: size,
                            selected: state.previewSize == size,
                            onPressed: () => state.previewSize = size,
                          ),
                      TextButton.icon(
                        icon: const Icon(Icons.open_in_full),
                        label: const Text('Preview drawing'),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            fullscreenDialog: true,
                            builder: (_) =>
                                DrawingFullscreenPreview(state: state),
                          ),
                        ),
                      ),
                      if (!theme.documentSettingsController.isReadOnly)
                        TextButton.icon(
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Edit drawing'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              fullscreenDialog: true,
                              builder: (_) => DrawingEditor(state: state),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: state.preview == null
                        ? PreviewSize.large.maxExtent
                        : state.previewSize.maxExtent,
                    maxHeight: state.preview == null
                        ? double.infinity
                        : state.previewSize.maxExtent,
                  ),
                  child: AspectRatio(
                    aspectRatio: state.canvasSize.aspectRatio,
                    child: state.preview == null
                        ? Container(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerLow,
                            child: const Center(
                              child: Text('Drawing — select to edit'),
                            ),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              state.preview!,
                              fit: BoxFit.contain,
                              gaplessPlayback: true,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
