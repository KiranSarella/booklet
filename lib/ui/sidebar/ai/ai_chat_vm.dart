import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:booklet/business/page_content.dart';
import 'package:booklet/application/editor_controller.dart';
import 'package:booklet/application/ai_repository.dart';
import 'package:booklet/business/ai_block.dart';
import 'package:booklet/ui/components/component_snapshot.dart';

enum GenerationMode {
  chat('Preview in chat', 'Review a draft here before inserting it.'),
  page(
    'Preview on page',
    'Review on the page. Accept to save, or refine in chat.',
  ),
  direct(
    'Insert directly',
    'Each response inserts a new set of components. Undo removes the set.',
  );

  const GenerationMode(this.label, this.description);
  final String label;
  final String description;
}

class ChatTurn {
  ChatTurn(this.prompt, this.blocks);
  final String prompt;
  final List<AiBlock> blocks;
  String? status;
}

class DraftTarget {
  DraftTarget(this.page, this.afterId);
  final PageContent page;
  final String? afterId;
  int? index(EditorController editor) {
    if (editor.selectedPage != page ||
        editor.documentSettingsController.isReadOnly) {
      return null;
    }
    if (afterId == null) return page.components.length;
    final i = page.components.indexWhere((box) => box.component.id == afterId);
    return i < 0 ? null : i + 1;
  }
}

typedef PageDraft = ({ChatTurn turn, DraftTarget target});

class _Session {
  PageDraft? preview;
  String key = '';
  String draft = '';
  final turns = <ChatTurn>[];
}

class AiChatVM extends ChangeNotifier {
  AiChatVM(this.repository);
  final AiRepository repository;
  static const _modeKey = 'ai.generationMode';
  GenerationMode _mode = GenerationMode.page;
  GenerationMode get mode => _mode;
  bool _disposed = false;
  bool _changed = false;
  PageDraft? get preview => _session.preview;

  Future<void> loadMode() async {
    final prefs = await SharedPreferences.getInstance();
    if (_disposed || _changed) return;
    _mode =
        GenerationMode.values.asNameMap()[prefs.getString(_modeKey)] ??
        GenerationMode.page;
    notifyListeners();
  }

  Future<void> setMode(GenerationMode value) async {
    if (value == mode) return;
    _changed = true;
    _mode = value;
    for (final session in _sessions.values) {
      session.preview = null;
    }
    stop();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modeKey, mode.name);
  }

  void discard() {
    preview?.turn.status = 'Discarded';
    _session.preview = null;
    stop();
  }

  bool accept(EditorController editor) {
    final current = preview;
    final index = current?.target.index(editor);
    if (current == null || index == null || pending != null) return false;
    return insert(editor, current.turn, index: index);
  }

  final _sessions = {
    for (final provider in AiProvider.values) provider: _Session(),
  };
  AiProvider _provider = AiProvider.chatGpt;
  AiProvider get provider => _provider;
  _Session get _session => _sessions[provider]!;
  List<ChatTurn> get _turns => _session.turns;
  List<ChatTurn> get turns => List.unmodifiable(_turns);
  bool get connected => _session.key.isNotEmpty;
  String get draft => _session.draft;
  set draft(String value) => _session.draft = value;

  void activate(AiProvider next) {
    if (next == provider) return;
    _provider = next;
    error = null;
    stop();
  }

  String? error;
  String? pending;
  Completer<void>? _cancel;

  void configure(String key) {
    _session.key = key.trim();
    clear();
  }

  void clear() {
    _session.preview = null;
    _turns.clear();
    draft = '';
    error = null;
    stop();
  }

  void stop() {
    _cancel?.complete();
    _cancel = null;
    pending = null;
    notifyListeners();
  }

  Future<void> send({EditorController? editor, bool regenerate = false}) async {
    final prompt = regenerate ? preview?.turn.prompt ?? '' : draft.trim();
    final page = editor?.selectedPage;
    final target =
        editor == null ||
            page == null ||
            editor.documentSettingsController.isReadOnly ||
            mode == GenerationMode.chat
        ? null
        : preview?.target.page == page
        ? preview!.target
        : DraftTarget(page, editor.viewModel.selectedComponent?.component.id);
    if (!connected || prompt.isEmpty || pending != null) return;
    final token = _cancel = Completer<void>();
    pending = prompt;
    error = null;
    notifyListeners();
    try {
      final result = await repository.generate(provider, _session.key, [
        for (final turn
            in _turns.reversed
                .skip(regenerate ? 1 : 0)
                .take(3)
                .toList()
                .reversed) ...[
          {'role': 'user', 'content': turn.prompt},
          {
            'role': 'assistant',
            'content': jsonEncode({'blocks': turn.blocks}),
          },
        ],
        {'role': 'user', 'content': prompt},
      ], token.future);
      if (token.isCompleted) return;
      final turn = ChatTurn(prompt, result);
      if (regenerate) _turns.removeLast();
      if (preview?.target.page == page) preview?.turn.status = 'Revised';
      _session.preview = null;
      _turns.add(turn);
      if (!regenerate) draft = '';
      if (editor != null && target != null) {
        final index = target.index(editor);
        if (index == null) {
          error = 'Page or insertion point changed. Review this draft in chat.';
        } else if (mode == GenerationMode.page) {
          _session.preview = (turn: turn, target: target);
        } else if (mode == GenerationMode.direct) {
          insert(editor, turn, index: index);
        }
      }
    } catch (e) {
      if (!token.isCompleted) {
        error = e is AiFailure
            ? e.message
            : 'Could not reach ${provider.label}. Check your connection.';
      }
    } finally {
      if (!token.isCompleted) stop();
    }
  }

  bool insert(EditorController editor, ChatTurn turn, {int? index}) {
    if (editor
        .insertComponentSnapshots(snapshots(turn), index: index)
        .isEmpty) {
      return false;
    }
    turn.status = 'Inserted into ${editor.selectedPage!.title}';
    if (preview?.turn == turn) _session.preview = null;
    notifyListeners();
    return true;
  }

  static List<ComponentSnapshot> snapshots(ChatTurn turn) => turn.blocks
      .map(
        (block) => ComponentSnapshot.fromJson({
          'type': block.type,
          if (block.type == 'table')
            'extra': {
              'header': true,
              'rows': [
                for (final row in block.rows)
                  [
                    for (final cell in row) {'text': cell},
                  ],
              ],
            }
          else if (block.type == 'code_block')
            'extra': {'code': block.text, 'language': 'plaintext'}
          else
            'delta': [
              {'insert': '${block.text}\n'},
            ],
        }),
      )
      .toList();

  @override
  void dispose() {
    _cancel?.complete();
    _disposed = true;
    _sessions.clear();
    super.dispose();
  }
}
