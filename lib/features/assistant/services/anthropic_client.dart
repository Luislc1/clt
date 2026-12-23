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

enum AnthropicMode { structured, plain, bare }

class AnthropicClient extends AiHttpClient {
  AnthropicClient({super.client, super.retryDelay});

  @override
  AiProvider get provider => AiProvider.anthropic;

  static const _base = 'https://api.anthropic.com/v1';
  static const apiVersion = '2026-10-21';

  static const _fallbackModels = {
    'claude-fable-5-2',
    'claude-fable-5-1',
    'claude-opus-5-5',
    'claude-opus-5',
    'claude-sonnet-5-5',
  };
  static const _fallbackBeta = 'server-side-fallback-2026-07-01';

  @override
  Duration get timeout => const Duration(seconds: 30);

  @override
  bool isTransient(int code) => super.isTransient(code) || code == 529;

  @override
  bool isBillingError(http.Response res) =>
      super.isBillingError(res) ||
      (res.statusCode == 400 && AiHttpClient.bodyLower(res).contains('credit balance'));

  String? _modeModel;
  AnthropicMode? _workingMode;

  AnthropicMode? get workingMode => _workingMode;

  Map<String, String> _headers(String apiKey, {bool fallback = false}) => {
    'Content-Type': 'application/json',
    'x-api-key': apiKey,
    'anthropic-version': apiVersion,
    if (fallback) 'anthropic-beta': _fallbackBeta,
  };

  @override
  Future<void> testKey(AiConfig config) async {
    final apiKey = config.apiKey;
    final model = config.model;
    final res = await send(
      () => client.get(Uri.parse('$_base/models?limit=1'), headers: _headers(apiKey)),
      apiKey,
    );
    throwIfError(res, apiKey);
    if (model.trim().isEmpty) return;
    try {
      final probe = await send(
        () => client.post(
          Uri.parse('$_base/messages'),
          headers: _headers(apiKey),
          body: jsonEncode({
            'model': model.trim(),
            'max_tokens': 256,
            'messages': [
              {'role': 'user', 'content': 'Responda apenas: ok'},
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

  static Map<String, Object?> schema(List<EntryCategory> categories) {
    final s = Map<String, Object?>.of(ExpensePrompt.jsonSchema(categories));
    s['required'] = (s['properties']! as Map).keys.toList();
    s['additionalProperties'] = false;
    return s;
  }

  @override
  Future<EntryDraft> parseExpense(AiConfig config, ExpenseRequest request) async {
    final apiKey = config.apiKey;
    final model = config.model;
    final prompts = config.prompts;
    final transcript = request.transcript;
    final today = request.today;
    final categories = request.categories;
    final fixedCosts = request.fixedCosts;
    final modelId = model.trim();
    if (_modeModel != modelId) {
      _modeModel = modelId;
      _workingMode = null;
    }
    final custom = prompts.output != null;
    final modes = AnthropicMode.values
        .sublist(_workingMode?.index ?? 0)
        .where((m) => !(custom && m == AnthropicMode.structured))
        .toList();
    final fallback = _fallbackModels.contains(modelId);
    final system = ExpensePrompt.systemInstruction(
      today: today,
      categories: categories,
      fixedCosts: fixedCosts,
      template: prompts.system,
    );
    final userText = ExpensePrompt.userMessage(transcript, today: today, template: prompts.input);

    AiException? rejected;
    for (final mode in modes) {
      final structured = mode == AnthropicMode.structured;
      final body = jsonEncode({
        'model': modelId,
        'max_tokens': 8192,
        'system': structured
            ? system
            : system + ExpensePrompt.plainJsonHint(categories, template: prompts.output),
        'messages': [
          {'role': 'user', 'content': userText},
        ],
        if (mode != AnthropicMode.bare)
          'output_config': {
            'effort': 'low',
            if (structured) 'format': {'type': 'json_schema', 'schema': schema(categories)},
          },
        if (fallback) 'fallbacks': 'default',
      });
      final res = await postWithRetry(
        Uri.parse('$_base/messages'),
        _headers(apiKey, fallback: fallback),
        body,
        apiKey,
      );
      if (res.statusCode == 400 && !isAuthError(res) && !isBillingError(res)) {
        rejected = errorFor(res, apiKey);
        continue;
      }
      throwIfError(res, apiKey);
      final json = _decodeJson(res, apiKey);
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

  Map<String, Object?> _decodeJson(http.Response res, String apiKey) {
    final decoded = AiHttpClient.decodeBody(res);
    final stop = decoded['stop_reason'];
    if (stop == 'refusal') {
      final details = decoded['stop_details'];
      throw AiException(
        'A IA recusou esse pedido. Tente falar de outro jeito ou lance manualmente.',
        detail: 'stop_reason: refusal${details is Map ? ' (${details['category']})' : ''}',
      );
    }
    final content = decoded['content'];
    final text = (content is List ? content : const [])
        .whereType<Map>()
        .where((b) => b['type'] == 'text')
        .map((b) => b['text'])
        .whereType<String>()
        .join();
    final json = ExpenseParser.extractJsonObject(text);
    if (json == null) {
      throw AiException(AiHttpClient.notUnderstood, detail: 'stop_reason: $stop');
    }
    return json;
  }
}
