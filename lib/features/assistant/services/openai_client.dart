import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:clt/features/assistant/models/ai_config.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/models/expense_request.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/assistant/services/ai_exception.dart';
import 'package:clt/features/assistant/services/ai_http_client.dart';
import 'package:clt/features/assistant/services/expense_parser.dart';
import 'package:clt/features/assistant/services/expense_prompt.dart';

class OpenAiClient extends AiHttpClient {
  OpenAiClient({super.client, super.retryDelay});

  @override
  AiProvider get provider => AiProvider.openai;

  final _noJsonMode = <String>{};

  static String _base(String? baseUrl) {
    final b = (baseUrl == null || baseUrl.trim().isEmpty) ? AiProvider.openAiBaseUrl : baseUrl;
    return b.trim().replaceFirst(RegExp(r'/+$'), '');
  }

  Map<String, String> _headers(String apiKey) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $apiKey',
  };

  @override
  bool isBillingError(http.Response res) =>
      super.isBillingError(res) ||
      (res.statusCode == 429 && AiHttpClient.bodyLower(res).contains('insufficient_quota'));

  @override
  Future<void> testKey(AiConfig config) async {
    final apiKey = config.apiKey;
    final baseUrl = config.baseUrl;
    final res = await send(
      () => client.get(Uri.parse('${_base(baseUrl)}/models'), headers: _headers(apiKey)),
      apiKey,
    );
    throwIfError(res, apiKey);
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
    final baseUrl = config.baseUrl;
    final base = _base(baseUrl);
    final system =
        ExpensePrompt.systemInstruction(
          today: today,
          categories: categories,
          fixedCosts: fixedCosts,
          template: prompts.system,
        ) +
        ExpensePrompt.plainJsonHint(categories, template: prompts.output);
    Map<String, Object?> body({required bool jsonMode}) => {
      'model': model.trim(),
      'messages': [
        {'role': 'system', 'content': system},
        {
          'role': 'user',
          'content': ExpensePrompt.userMessage(transcript, today: today, template: prompts.input),
        },
      ],
      if (jsonMode) 'response_format': {'type': 'json_object'},
    };

    final uri = Uri.parse('$base/chat/completions');
    var jsonMode = !_noJsonMode.contains(base);
    var res = await postWithRetry(
      uri,
      _headers(apiKey),
      jsonEncode(body(jsonMode: jsonMode)),
      apiKey,
    );
    if (jsonMode &&
        res.statusCode == 400 &&
        AiHttpClient.bodyLower(res).contains('response_format')) {
      _noJsonMode.add(base);
      jsonMode = false;
      res = await postWithRetry(uri, _headers(apiKey), jsonEncode(body(jsonMode: false)), apiKey);
    }
    throwIfError(res, apiKey);

    final decoded = AiHttpClient.decodeBody(res);
    final choices = decoded['choices'];
    final message = (choices is List && choices.isNotEmpty)
        ? (choices.first as Map)['message'] as Map?
        : null;
    if (message == null) {
      throw const AiException(
        'A IA não respondeu a esse pedido. Tente falar de outro jeito.',
        detail: 'Resposta sem choices',
      );
    }
    if (message['refusal'] is String) {
      throw AiException(
        'A IA recusou esse pedido. Tente falar de outro jeito ou lance manualmente.',
        detail: AiHttpClient.sanitize(message['refusal'] as String, apiKey),
      );
    }
    final json = ExpenseParser.extractJsonObject((message['content'] as String?) ?? '');
    if (json == null) {
      throw AiException(
        AiHttpClient.notUnderstood,
        detail: 'finish_reason: ${(choices as List).first['finish_reason']}',
      );
    }
    return ExpenseParser.toDraft(
      json,
      transcript: transcript,
      today: today,
      categories: categories,
    );
  }
}
