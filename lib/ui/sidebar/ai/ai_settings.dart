import 'package:flutter/material.dart';

import 'ai_chat_vm.dart';

class AiSettings extends StatelessWidget {
  const AiSettings({super.key, required this.chat});
  final AiChatVM chat;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: chat,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AI Assistant Settings',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 10),
        Text(
          'Generation behaviour',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        RadioGroup<GenerationMode>(
          groupValue: chat.mode,
          onChanged: (mode) {
            if (mode != null) chat.setMode(mode);
          },
          child: Column(
            children: [
              for (final mode in GenerationMode.values)
                RadioListTile<GenerationMode>(
                  value: mode,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(mode.label),
                ),
            ],
          ),
        ),
        Text(
          chat.mode.description,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (chat.pending != null || chat.preview != null)
          const Text(
            'Changing modes stops generation and returns unsaved previews to chat.',
          ),
      ],
    ),
  );
}
