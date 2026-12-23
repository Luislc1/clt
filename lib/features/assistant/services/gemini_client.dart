import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:clt/features/assistant/models/ai_config.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/models/expense_request.dart';
import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/assistant/services/ai_exception.dart';
import 'package:clt/features/assistant/services/ai_http_client.dart';
import 'package:clt/features/assistant/services/expense_parser.dart';
import 'package:clt/features/assistant/services/expense_prompt.dart';
import 'package:clt/features/assistant/models/prompt_templates.dart';

enum GeminiOutputMode { jsonSchema, openApiSchema, plainJson }

class GeminiClient extends AiHttpClient {
  GeminiClient({super.client, super.retryDelay});

  @override
  AiProvider get provider => AiProvider.gemini;

  static const _base = 'https://generativelanguage.googleapis.com/v1beta';

  GeminiOutputMode? _workingMode;

  GeminiOutputMode? get workingMode => _workingMode;

  Map<String, String> _headers(String apiKey) => {
    'Content-Type': 'application/json',
    'x-goog-api-key': apiKey,
  };

  @override
  bool isAuthError(http.Response res) =>
      super.isAuthError(res) ||
      (res.statusCode == 400 && AiHttpClient.bodyLower(res).contains('api key'));

  @override
  Future<void> testKey(AiConfig config) async {
    final apiKey = config.apiKey;
    final model = config.model;
    final res = await send(
      () => client.get(Uri.parse('$_base/models?pageSize=1'), headers: _headers(apiKey)),
      apiKey,
    );
    throwIfError(res, apiKey);
    if (model.trim().isEmpty) return;

    try {
      final probe = await send(
        () => client.post(
          Uri.parse('$_base/models/${_modelId(model)}:generateContent'),
          headers: _headers(apiKey),
          body: jsonEncode({
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': 'Responda apenas: ok'},
                ],
              },
            ],
          }),
        ),
        apiKey,
      );
      if (isBillingError(probe) || isAuthError(probe)) throw errorFor(probe, apiKey);
    } on AiException catch (e) {
      if (e.needsNewKey) rethrow;
    }
  }

  static String _modelId(String model) => model.trim().replaceFirst(RegExp(r'^models/'), '');

  @override
  Future<EntryDraft> parseExpense(AiConfig config, ExpenseRequest request) async {
    final apiKey = config.apiKey;
    final model = config.model;
    final prompts = config.prompts;
    final transcript = request.transcript;
    final today = request.today;
    final categories = request.categories;
    final fixedCosts = request.fixedCosts;
    final uri = Uri.parse('$_base/models/${_modelId(model)}:generateContent');
    final custom = prompts.output != null;
    final modes = custom
        ? const [GeminiOutputMode.plainJson]
        : GeminiOutputMode.values.sublist(_workingMode?.index ?? 0);

    AiException? rejected;
    for (final mode in modes) {
      final body = jsonEncode(
        _requestBody(
          mode,
          transcript: transcript,
          today: today,
          categories: categories,
          fixedCosts: fixedCosts,
          prompts: prompts,
        ),
      );
      final res = await postWithRetry(uri, _headers(apiKey), body, apiKey);
      if (res.statusCode == 400 && !isAuthError(res)) {
        rejected = errorFor(res, apiKey);
        continue;
      }
      throwIfError(res, apiKey);
      final json = _decodeJson(res);
      if (!custom) _workingMode = mode;
      return ExpenseParser.toDraft(
        json,
        transcript: transcript,
        today: today,
        categories: categories,
      );
    }
    throw rejected!;
  }

  Map<String, Object?> _requestBody(
    GeminiOutputMode mode, {
    required String transcript,
    required DateTime today,
    required List<EntryCategory> categories,
    required List<String> fixedCosts,
    required PromptTemplates prompts,
  }) {
    var instruction = ExpensePrompt.systemInstruction(
      today: today,
      categories: categories,
      fixedCosts: fixedCosts,
      template: prompts.system,
    );
    if (mode == GeminiOutputMode.plainJson) {
      instruction += ExpensePrompt.plainJsonHint(categories, template: prompts.output);
    }
    return {
      'systemInstruction': {
        'parts': [
          {'text': instruction},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': ExpensePrompt.userMessage(transcript, today: today, template: prompts.input)},
          ],
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        if (mode == GeminiOutputMode.jsonSchema)
          'responseJsonSchema': ExpensePrompt.jsonSchema(categories),
        if (mode == GeminiOutputMode.openApiSchema)
          'responseSchema': ExpensePrompt.responseSchema(categories),
      },
    };
  }

  Map<String, Object?> _decodeJson(http.Response res) {
    final decoded = AiHttpClient.decodeBody(res);
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      final block = (decoded['promptFeedback'] as Map?)?['blockReason'];
      throw AiException(
        'A IA não respondeu a esse pedido. Tente falar de outro jeito.',
        detail: block == null ? 'Resposta sem candidatos' : 'Bloqueado: $block',
      );
    }
    final candidate = candidates.first as Map;
    final parts = (candidate['content'] as Map?)?['parts'];
    final text = (parts is List ? parts : const [])
        .whereType<Map>()
        .where((p) => p['thought'] != true)
        .map((p) => p['text'])
        .whereType<String>()
        .join();
    final json = ExpenseParser.extractJsonObject(text);
    if (json == null) {
      throw AiException(
        AiHttpClient.notUnderstood,
        detail: 'finishReason: ${candidate['finishReason']}',
      );
    }
    return json;
  }
}
