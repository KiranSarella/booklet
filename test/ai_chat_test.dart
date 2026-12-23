import 'package:booklet/ui/detail/editor/editor_view.dart';
import 'package:flutter_quill/flutter_quill.dart'
    show FlutterQuillLocalizations;

import 'dart:async';
import 'dart:convert';

import 'package:booklet/application/document_settings_controller.dart';
import 'package:booklet/application/editor_controller.dart';
import 'package:booklet/application/ai_repository.dart';
import 'package:booklet/application/page_settings_controller.dart';
import 'package:booklet/business/ai_block.dart';
import 'package:booklet/ui/components/table/table_document.dart';
import 'package:booklet/ui/sidebar/ai/ai_chat_vm.dart';
import 'package:booklet/ui/sidebar/base_sidebar_view.dart';
import 'package:booklet/ui/sidebar/document_settings/document_settings_vm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response reply() => http.Response.bytes(
  utf8.encode(
    jsonEncode({
      'status': 'completed',
      'output': [
        {
          'type': 'message',
          'content': [
            {
              'type': 'output_text',
              'text': jsonEncode({
                'blocks': [
                  {'type': 'heading', 'text': 'Café', 'rows': []},
                  {
                    'type': 'table',
                    'text': '',
                    'rows': [
                      ['Item', 'Cost'],
                      ['Tea', '₹10'],
                    ],
                  },
                ],
              }),
            },
          ],
        },
      ],
    }),
  ),
  200,
);

void main() {
  testWidgets('sidebar previews, inserts and undoes a native draft', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final settings = DocumentSettingsController();
    final editor = EditorController(PageSettingsController(settings), settings);
    final chat = AiChatVM(
      AiRepository(
        client: () => MockClient((request) async {
          expect(request.url.toString(), 'https://api.openai.com/v1/responses');
          expect(request.headers['Authorization'], 'Bearer test');
          final body = jsonDecode(request.body);
          expect(body['store'], false);
          expect(body['input'], [
            {'role': 'user', 'content': 'Menu'},
          ]);
          return reply();
        }),
      ),
    )..configure('test');
    Widget sidebar(double width) => MaterialApp(
      home: Scaffold(
        body: BaseSidebarView(
          width: width,
          controller: editor,
          chat: chat,
          onSearchResult: (_, _, _, _) {},
          pagesNavigation: (_, _) => const SizedBox(),
          documentSettingsViewModel: DocumentSettingsVM(
            settingsController: settings,
            editorController: editor,
          ),
        ),
      ),
    );
    await tester.pumpWidget(sidebar(282));
    expect(
      tester.getTopLeft(find.text('Pages')).dy,
      tester.getTopLeft(find.text('Settings')).dy,
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('AI Assistant Settings'), findsOneWidget);
    await tester.tap(find.text('Preview in chat'));
    await tester.pumpAndSettle();
    expect(chat.mode, GenerationMode.chat);
    await tester.tap(find.text('AI Chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ChatGPT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gemini').last);
    await tester.pumpAndSettle();
    expect(find.text('Add API key'), findsOneWidget);
    expect(chat.provider, AiProvider.gemini);
    await tester.tap(find.text('Gemini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ChatGPT').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Menu');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('₹10'), findsOneWidget);
    await tester.pumpWidget(sidebar(200));
    await tester.pumpAndSettle();
    expect(find.byTooltip('AI Chat'), findsOneWidget);
    final count = editor.viewModel.components.length;
    await tester.tap(find.text('Insert draft'));
    await tester.pump();
    expect(editor.viewModel.components.length, count + 2);
    final table =
        editor.viewModel.components.last.component.state as TableComponentState;
    expect(table.rows.last.last.text, '₹10');
    editor.viewModel.undo();
    expect(editor.viewModel.components.length, count);
    await tester.pumpWidget(const SizedBox());
    editor.dispose();
    chat.dispose();
  });

  test('invalid shapes and unknown components are rejected', () {
    for (final block in [
      {
        'type': 'table',
        'text': '',
        'rows': [
          ['A', 'B'],
          ['C'],
        ],
      },
      {'type': 'embed', 'text': 'unsafe', 'rows': []},
    ]) {
      expect(
        () => AiBlock.parse({
          'blocks': [block],
        }),
        throwsFormatException,
      );
    }
  });

  test(
    'cancel ignores late results and failed keys preserve the prompt',
    () async {
      final response = Completer<http.Response>();
      var first = true;
      final chat =
          AiChatVM(
              AiRepository(
                client: () => MockClient((_) async {
                  if (first) {
                    first = false;
                    return response.future;
                  }
                  return http.Response('secret', 401);
                }),
              ),
            )
            ..configure('test')
            ..draft = 'Hello';
      final sending = chat.send();
      chat.stop();
      response.complete(reply());
      await sending;
      expect(chat.turns, isEmpty);
      await chat.send();
      expect(chat.error, contains('API key'));
      expect(chat.draft, 'Hello');
      chat.dispose();
    },
  );

  test(
    'Gemini uses isolated credentials, drafts and conversation history',
    () async {
      final requests = <http.Request>[];
      final chat = AiChatVM(
        AiRepository(
          client: () => MockClient((request) async {
            requests.add(request);
            if (request.url.host == 'api.openai.com') return reply();
            return http.Response(
              jsonEncode({
                'candidates': [
                  {
                    'finishReason': 'STOP',
                    'content': {
                      'parts': [
                        {
                          'text': jsonEncode({
                            'blocks': [
                              {
                                'type': 'table',
                                'text': '',
                                'rows': [
                                  ['City'],
                                  ['Delhi'],
                                ],
                              },
                            ],
                          }),
                        },
                      ],
                    },
                  },
                ],
              }),
              200,
            );
          }),
        ),
      );
      chat.configure('openai-key');
      chat.draft = 'Private prompt';
      await chat.send();
      chat.draft = 'Unsent';
      chat.activate(AiProvider.gemini);
      expect(chat.connected, isFalse);
      expect(chat.draft, isEmpty);
      chat.configure('google-key');
      chat.draft = 'Cities';
      await chat.send();
      final request = requests.last;
      expect(
        request.url.toString(),
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-flash-lite:generateContent',
      );
      expect(request.headers['x-goog-api-key'], 'google-key');
      expect(request.headers.containsKey('Authorization'), isFalse);
      expect(jsonDecode(request.body)['contents'], [
        {
          'role': 'user',
          'parts': [
            {'text': 'Cities'},
          ],
        },
      ]);
      expect(chat.turns.single.blocks.single.rows.last.single, 'Delhi');
      chat.draft = 'More';
      await chat.send();
      expect(jsonDecode(requests.last.body)['contents'][1]['role'], 'model');
      chat.activate(AiProvider.chatGpt);
      expect(chat.draft, 'Unsent');
      expect(chat.turns.single.prompt, 'Private prompt');
      await chat.send();
      expect(requests.last.headers['Authorization'], 'Bearer openai-key');
      expect(requests.last.body, isNot(contains('Delhi')));
      chat.dispose();
    },
  );

  testWidgets('on-page drafts are temporary, revisable and anchored', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(1300, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final settings = DocumentSettingsController();
    final editor = EditorController(PageSettingsController(settings), settings);
    final vm = editor.viewModel;
    final chat = AiChatVM(
      AiRepository(client: () => MockClient((_) async => reply())),
    )..configure('test');
    expect(chat.mode, GenerationMode.page);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [FlutterQuillLocalizations.delegate],
        home: Scaffold(
          body: EditorView(controller: editor, chat: chat),
        ),
      ),
    );
    final count = vm.components.length;
    vm.selectComponent(vm.components.first);
    chat.draft = 'Menu';
    await chat.send(editor: editor);
    await tester.pumpAndSettle();
    expect(find.text('AI draft'), findsOneWidget);
    expect(vm.components.length, count);
    await tester.tap(find.text('Regenerate'));
    await tester.pumpAndSettle();
    expect(chat.turns.length, 1);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('AI draft'), findsNothing);
    expect(vm.components.length, count);
    chat.draft = 'Menu again';
    await chat.send(editor: editor);
    vm.selectComponent(vm.components.last);
    chat.draft = 'Add tea';
    await chat.send(editor: editor);
    await tester.pumpAndSettle();
    expect(vm.components.length, count);
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(vm.components[2].component.state, isA<TableComponentState>());
    expect(vm.components.length, count + 2);
    vm.undo();
    expect(vm.components.length, count);
    await tester.pumpWidget(const SizedBox());
    editor.dispose();
    chat.dispose();
  });

  test(
    'direct mode persists, inserts once, and avoids stale targets',
    () async {
      SharedPreferences.setMockInitialValues({});
      final settings = DocumentSettingsController();
      final editor = EditorController(
        PageSettingsController(settings),
        settings,
      );
      final vm = editor.viewModel;
      final chat = AiChatVM(
        AiRepository(client: () => MockClient((_) async => reply())),
      )..configure('test');
      await chat.setMode(GenerationMode.direct);
      final restored = AiChatVM(AiRepository());
      await restored.loadMode();
      expect(restored.mode, GenerationMode.direct);
      restored.dispose();
      final count = vm.components.length;
      chat.draft = 'Menu';
      await chat.send(editor: editor);
      expect(vm.components.length, count + 2);
      expect(chat.preview, isNull);
      vm.undo();
      expect(vm.components.length, count);
      chat.draft = 'Different page';
      final sending = chat.send(editor: editor);
      vm.addPageBelowSelected();
      final nextCount = vm.components.length;
      await sending;
      expect(vm.components.length, nextCount);
      expect(chat.error, contains('changed'));
      editor.dispose();
      chat.dispose();
    },
  );
}
