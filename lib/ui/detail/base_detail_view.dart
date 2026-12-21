import 'package:flutter/material.dart';

import 'package:booklet/application/editor_controller.dart';

import 'package:booklet/ui/detail/editor/editor_view.dart';

class BaseDetailView extends StatelessWidget {
  const BaseDetailView({
    super.key,
    required this.controller,
    required this.isReadOnly,
    this.editorKey,
  });

  final EditorController controller;
  final bool isReadOnly;
  final GlobalKey<EditorViewState>? editorKey;

  @override
  Widget build(BuildContext context) {
    return EditorView(key: editorKey, controller: controller);
  }
}
