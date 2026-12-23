import 'package:flutter/material.dart';
import 'package:booklet/application/editor_controller.dart';
import 'package:booklet/ui/components/component_state.dart';

import 'ai_chat_vm.dart';

/// Owns temporary boxes that never join the document or its undo history.
class AiPagePreview extends StatefulWidget {
  const AiPagePreview({
    super.key,
    required this.chat,
    required this.editor,
    required this.turn,
  });
  final AiChatVM chat;
  final EditorController editor;
  final ChatTurn turn;

  @override
  State<AiPagePreview> createState() => _AiPagePreviewState();
}

class _AiPagePreviewState extends State<AiPagePreview> {
  late final boxes = AiChatVM.snapshots(widget.turn)
      .map((s) => s.instantiate())
      .toList();
  final header = GlobalKey();

  @override
  void initState() {
    super.initState();
    int number = 0;
    for (final box in boxes) {
      final state = box.component.state;
      if (state is NumberedListComponentState) {
        state.sequenceNumber = ++number;
      } else {
        number = 0;
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = header.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.15,
          duration: const Duration(milliseconds: 220),
        );
      }
    });
  }

  @override
  void dispose() {
    for (final box in boxes) {
      box.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final chat = widget.chat;
    final busy = chat.pending != null;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: colors.primary.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            key: header,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Icon(
                Icons.auto_awesome_outlined,
                size: 18,
                color: colors.primary,
              ),
              Text('AI draft', style: Theme.of(context).textTheme.titleSmall),
              const Text('Unsaved'),
            ],
          ),
          const SizedBox(height: 12),
          ExcludeFocus(
            child: IgnorePointer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final box in boxes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: box.buildUI(
                        theme: widget.editor.editorTheme,
                        onSelect: () {},
                        onSelectRange: () {},
                        onCreateBelow: (_) {},
                        onBackspaceAtStart: () {},
                        onMoveToAdjacentTextComponent: (_) {},
                        onPasteText: (_) async => false,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          Wrap(
            spacing: 6,
            children: [
              FilledButton(
                onPressed: busy ? null : () => chat.accept(widget.editor),
                child: const Text('Accept'),
              ),
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () => chat.send(editor: widget.editor, regenerate: true),
                child: const Text('Regenerate'),
              ),
              TextButton(onPressed: chat.discard, child: const Text('Discard')),
            ],
          ),
        ],
      ),
    );
  }
}
