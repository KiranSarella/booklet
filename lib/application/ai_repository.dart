import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:booklet/business/ai_block.dart';

enum AiProvider {
  chatGpt('ChatGPT', 'OpenAI', 'gpt-4.1-mini'),
  gemini('Gemini', 'Google', 'gemini-3.1-flash-lite');

  const AiProvider(this.label, this.company, this.model);
  final String label;
  final String company;
  final String model;
}

class AiFailure implements Exception {
  const AiFailure(this.message);
  final String message;
}

class AiRepository {
  AiRepository({http.Client Function()? client})
    : _client = client ?? http.Client.new;
  final http.Client Function() _client;
  static const _instructions =
      'Write an editable Booklet draft. Return the complete updated draft for revisions. Use plain text without Markdown. Use one block per paragraph or list item, without markers. Set rows to [] except for tables. For tables use empty text and rectangular string rows with headers first, up to 12 columns and 50 rows. Limit to 80 blocks.';
  static const _schema = {
    'type': 'object',
    'additionalProperties': false,
    'required': ['blocks'],
    'properties': {
      'blocks': {
        'type': 'array',
        'items': {
          'type': 'object',
          'additionalProperties': false,
          'required': ['type', 'text', 'rows'],
          'properties': {
            'type': {'type': 'string', 'enum': AiBlock.types},
            'text': {'type': 'string'},
            'rows': {
              'type': 'array',
              'items': {
                'type': 'array',
                'items': {'type': 'string'},
              },
            },
          },
        },
      },
    },
  };

  Future<List<AiBlock>> generate(
    AiProvider provider,
    String key,
    List<Map<String, String>> messages,
    Future<void> cancel,
  ) async {
    final gemini = provider == AiProvider.gemini;
    final model = provider.model;
    final client = _client();
    try {
      final request =
          http.AbortableRequest(
              'POST',
              gemini
                  ? Uri.https(
                      'generativelanguage.googleapis.com',
                      '/v1beta/models/$model:generateContent',
                    )
                  : Uri.https('api.openai.com', '/v1/responses'),
              abortTrigger: cancel,
            )
            ..followRedirects = false
            ..headers.addAll({
              if (gemini)
                'x-goog-api-key': key
              else
                'Authorization': 'Bearer $key',
              'Content-Type': 'application/json; charset=utf-8',
            })
            ..body = jsonEncode(
              gemini
                  ? {
                      'systemInstruction': {
                        'parts': [
                          {'text': _instructions},
                        ],
                      },
                      'contents': [
                        for (final message in messages)
                          {
                            'role': message['role'] == 'assistant'
                                ? 'model'
                                : 'user',
                            'parts': [
                              {'text': message['content']},
                            ],
                          },
                      ],
                      'generationConfig': {
                        'maxOutputTokens': 8192,
                        'responseMimeType': 'application/json',
                        'responseJsonSchema': _schema,
                      },
                    }
                  : {
                      'model': model,
                      'store': false,
                      'max_output_tokens': 4096,
                      'instructions': _instructions,
                      'input': messages,
                      'text': {
                        'format': {
                          'type': 'json_schema',
                          'name': 'booklet_draft',
                          'strict': true,
                          'schema': _schema,
                        },
                      },
                    },
            );
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 90));
      if (response.statusCode != 200) {
        throw AiFailure(switch (response.statusCode) {
          401 => 'Check your ${provider.label} API key.',
          403 || 404 => 'Check your project’s access to $model.',
          429 => 'Check API quota and billing, or retry later.',
          400 when gemini => 'Check the Gemini API key and request length.',
          400 => 'Try a shorter prompt or start a new chat.',
          _ =>
            '${provider.label} request failed (${response.statusCode}). Try again.',
        });
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (gemini) {
        if (data case {
          'candidates': [
            {'finishReason': 'STOP', 'content': {'parts': List parts}},
            ...,
          ],
        }) {
          final text = StringBuffer();
          for (final part in parts) {
            if (part case {'text': String value} when part['thought'] != true) {
              text.write(value);
            }
          }
          return AiBlock.parse(jsonDecode(text.toString()));
        }
        throw const AiFailure(
          'Gemini did not finish this draft. Try a shorter or different prompt.',
        );
      }
      if (data case {'status': 'completed', 'output': List output}) {
        for (final item in output) {
          if (item case {'type': 'message', 'content': List parts}) {
            for (final part in parts) {
              if (part case {'type': 'refusal'}) {
                throw const AiFailure(
                  'OpenAI declined this request. Try a different prompt.',
                );
              }
              if (part case {'type': 'output_text', 'text': String text}) {
                return AiBlock.parse(jsonDecode(text));
              }
            }
          }
        }
      }
      throw const AiFailure(
        'Incomplete draft. Try requesting a shorter section.',
      );
    } on TimeoutException {
      throw const AiFailure('Request timed out. Try again.');
    } on FormatException {
      throw const AiFailure('Invalid draft. Try a simpler request.');
    } finally {
      client.close();
    }
  }
}
