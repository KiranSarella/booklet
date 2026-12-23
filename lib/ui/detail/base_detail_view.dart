import 'package:booklet/ui/sidebar/ai/ai_chat_vm.dart';
import 'package:flutter/material.dart';

import 'package:booklet/application/editor_controller.dart';

import 'package:booklet/ui/detail/editor/editor_view.dart';

class BaseDetailView extends StatelessWidget {
  const BaseDetailView({
    super.key,
    required this.controller,
    required this.isReadOnly,
    this.editorKey,
    this.chat,
  });

  final EditorController controller;
  final bool isReadOnly;
  final AiChatVM? chat;
  final GlobalKey<EditorViewState>? editorKey;

  @override
  Widget build(BuildContext context) {
    return EditorView(chat: chat, key: editorKey, controller: controller);
  }
}
