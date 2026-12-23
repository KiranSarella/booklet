import 'package:flutter/material.dart';
import 'package:booklet/application/editor_controller.dart';
import 'package:booklet/application/ai_repository.dart';
import 'package:booklet/business/ai_block.dart';

import 'ai_chat_vm.dart';

class AiChatView extends StatefulWidget {
  const AiChatView({super.key, required this.chat, required this.editor});
  final AiChatVM chat;
  final EditorController editor;

  @override
  State<AiChatView> createState() => _AiChatViewState();
}

class _AiChatViewState extends State<AiChatView> {
  AiChatVM get chat => widget.chat;
  late final input = TextEditingController(text: chat.draft);
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    chat.addListener(_sync);
  }

  void _sync() {
    if (input.text != chat.draft) input.text = chat.draft;
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  void dispose() {
    chat.removeListener(_sync);
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> _configure() async {
    String key = '';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${chat.provider.label} API key'),
        scrollable: true,
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                chat.provider == AiProvider.gemini
                    ? 'Create a key at aistudio.google.com/apikey. Free-tier limits apply. Google may use free-tier content to improve its products.'
                    : 'Create a key at platform.openai.com/api-keys. API usage is billed separately from ChatGPT.',
              ),
              const Text(
                'Booklet keeps this key in memory for this window only.',
              ),
              const SizedBox(height: 16),
              TextField(
                autofocus: true,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'API key',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) => key = value.trim(),
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    Navigator.pop(context, value.trim());
                  }
                },
              ),
              if (chat.connected)
                const Text('Changing or removing the key clears this chat.'),
            ],
          ),
        ),
        actions: [
          if (chat.connected)
            TextButton(
              onPressed: () => Navigator.pop(context, ''),
              child: const Text('Remove key'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (key.isNotEmpty) Navigator.pop(context, key);
            },
            child: const Text('Use key'),
          ),
        ],
      ),
    );
    if (mounted && result != null) chat.configure(result);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      chat,
      widget.editor,
      widget.editor.documentSettingsController,
    ]),
    builder: (context, _) {
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final turns = chat.turns.reversed.toList();
      final busy = chat.pending != null;
      final page = widget.editor.viewModel.selectedPage;
      final editable =
          page != null && !widget.editor.documentSettingsController.isReadOnly;
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<AiProvider>(
                      isExpanded: true,
                      value: chat.provider,
                      style: theme.textTheme.labelLarge,
                      items: [
                        for (final provider in AiProvider.values)
                          DropdownMenuItem(
                            value: provider,
                            child: Text(
                              provider.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (provider) {
                        if (provider != null) chat.activate(provider);
                      },
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'New chat',
                  onPressed: chat.clear,
                  icon: const Icon(Icons.add_comment_outlined, size: 18),
                ),
                IconButton(
                  tooltip: '${chat.provider.label} API key',
                  onPressed: _configure,
                  icon: const Icon(Icons.key_outlined, size: 18),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 8, 8),
              child: Text(
                '${chat.provider.model} · ${chat.mode.label}',
                style: theme.textTheme.labelSmall,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: scroll,
              reverse: true,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: turns.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  if (busy) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(chat.pending!),
                        const SizedBox(height: 10),
                        const LinearProgressIndicator(),
                        const SizedBox(height: 12),
                      ],
                    );
                  }
                  if (chat.error != null) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        chat.error!,
                        style: TextStyle(color: colors.error),
                      ),
                    );
                  }
                  if (turns.isNotEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        color: colors.primary,
                        size: 28,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Draft with ${chat.provider.label}',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(chat.mode.description),
                      const SizedBox(height: 16),
                      if (!chat.connected) ...[
                        Text(
                          chat.provider == AiProvider.gemini
                              ? 'Use a Gemini API key from Google AI Studio. A limited free tier is available.'
                              : 'Use your own OpenAI API key. API charges apply.',
                        ),
                        const SizedBox(height: 12),
                        FilledButton.tonal(
                          onPressed: _configure,
                          child: const Text('Add API key'),
                        ),
                      ] else
                        for (final example in [
                          'Compare TCP and UDP in a table',
                          'Write a lesson on photosynthesis',
                          'Make a revision checklist',
                        ])
                          OutlinedButton(
                            onPressed: () {
                              input.text = chat.draft = example;
                            },
                            child: Text(example),
                          ),
                      const SizedBox(height: 20),
                    ],
                  );
                }
                final turn = turns[index - 1];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: SelectableText(
                          turn.prompt,
                          style: TextStyle(color: colors.onPrimaryContainer),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (turn.status != null)
                      Text(turn.status!, style: theme.textTheme.labelMedium)
                    else if (chat.preview?.turn == turn &&
                        chat.preview?.target.index(widget.editor) != null)
                      const Text(
                        'Preview on page · Accept there or ask for changes here.',
                      )
                    else ...[
                      for (final (position, block) in turn.blocks.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _Preview(
                            block,
                            position -
                                turn.blocks.lastIndexWhere(
                                  (b) => b.type != "numbered_list",
                                  position,
                                ),
                          ),
                        ),
                      FilledButton.tonalIcon(
                        onPressed: editable
                            ? () {
                                final ok = chat.insert(widget.editor, turn);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'Inserted into ${page.title}'
                                          : 'Could not insert draft',
                                    ),
                                  ),
                                );
                              }
                            : null,
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Insert draft'),
                      ),
                      Text(
                        editable
                            ? 'Into ${page.title}'
                            : 'Select a writable page',
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 20),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                TextField(
                  controller: input,
                  enabled: chat.connected && !busy,
                  minLines: 2,
                  maxLines: 4,
                  onChanged: (value) => chat.draft = value,
                  decoration: InputDecoration(
                    hintText: turns.isEmpty
                        ? 'Describe your draft…'
                        : 'Ask for changes…',
                    border: const OutlineInputBorder(),
                    suffixIcon: busy
                        ? IconButton(
                            tooltip: 'Stop',
                            onPressed: chat.stop,
                            icon: const Icon(Icons.stop_circle_outlined),
                          )
                        : ValueListenableBuilder(
                            valueListenable: input,
                            builder: (context, value, _) => IconButton(
                              tooltip: 'Send',
                              onPressed:
                                  chat.connected && value.text.trim().isNotEmpty
                                  ? () => chat.send(editor: widget.editor)
                                  : null,
                              icon: Icon(
                                Icons.arrow_circle_up_rounded,
                                color:
                                    chat.connected &&
                                        value.text.trim().isNotEmpty
                                    ? colors.primary
                                    : null,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${chat.provider.company} receives your prompt and up to 3 prior exchanges. Pages stay private.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _Preview extends StatelessWidget {
  const _Preview(this.block, this.number);
  final int number;
  final AiBlock block;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (block.type == 'table') {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(color: theme.colorScheme.outlineVariant),
          children: [
            for (final (i, row) in block.rows.indexed)
              TableRow(
                decoration: i == 0
                    ? BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                      )
                    : null,
                children: [
                  for (final cell in row)
                    Container(
                      constraints: const BoxConstraints(maxWidth: 155),
                      padding: const EdgeInsets.all(6),
                      child: Text(
                        cell,
                        style: i == 0
                            ? theme.textTheme.labelLarge
                            : theme.textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
          ],
        ),
      );
    }
    final prefix = switch (block.type) {
      'checklist' => '☐ ',
      'bulleted_list' => '• ',
      'numbered_list' => '$number. ',
      _ => '',
    };
    return SelectableText(
      prefix + block.text,
      style: switch (block.type) {
        'title' => theme.textTheme.titleLarge,
        'heading' => theme.textTheme.titleMedium,
        'subheading' => theme.textTheme.titleSmall,
        'code_block' => const TextStyle(fontFamily: 'monospace'),
        _ => theme.textTheme.bodyMedium,
      },
    );
  }
}
