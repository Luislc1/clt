import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/ai_config.dart';
import '../models/category.dart';
import '../models/entry_draft.dart';
import 'ai/ai_exception.dart';
import 'ai/ai_http.dart';
import 'ai/expense_parser.dart';
import 'expense_prompt.dart';

/// API de chat da OpenAI, ou de qualquer serviço compatível (OpenRouter, Groq, DeepSeek,
/// Ollama...), trocando o endereço base. Chave no header `Authorization: Bearer`.
class OpenAiService extends AiHttpService {
  OpenAiService({super.client, super.retryDelay});

  @override
  AiProvider get provider => AiProvider.openai;

  /// Endereços que recusaram `response_format` (alguns compatíveis não têm modo JSON).
  final _noJsonMode = <String>{};

  static String _base(String? baseUrl) {
    final b = (baseUrl == null || baseUrl.trim().isEmpty) ? AiProvider.openAiBaseUrl : baseUrl;
    return b.trim().replaceFirst(RegExp(r'/+$'), '');
  }

  Map<String, String> _headers(String apiKey) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $apiKey',
  };

  /// A OpenAI responde 429 `insufficient_quota` quando os créditos acabam.
  @override
  bool isBillingError(http.Response res) =>
      super.isBillingError(res) ||
      (res.statusCode == 429 && AiHttpService.bodyLower(res).contains('insufficient_quota'));

  /// Testa a chave listando os modelos do endereço configurado.
  Future<void> testKey(String apiKey, {String? baseUrl}) async {
    final res = await send(
      () => client.get(Uri.parse('${_base(baseUrl)}/models'), headers: _headers(apiKey)),
      apiKey,
    );
    throwIfError(res, apiKey);
  }

  Future<EntryDraft> parseExpense({
    required String apiKey,
    required String model,
    String? baseUrl,
    required String transcript,
    required DateTime today,
    required List<EntryCategory> categories,
    List<String> fixedCosts = const [],
    PromptTemplates prompts = PromptTemplates.none,
  }) async {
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
      // Sem temperature e sem max_tokens: modelos de raciocínio recusam ou renomearam.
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
        AiHttpService.bodyLower(res).contains('response_format')) {
      _noJsonMode.add(base);
      jsonMode = false;
      res = await postWithRetry(uri, _headers(apiKey), jsonEncode(body(jsonMode: false)), apiKey);
    }
    throwIfError(res, apiKey);

    final decoded = AiHttpService.decodeBody(res);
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
        detail: AiHttpService.sanitize(message['refusal'] as String, apiKey),
      );
    }
    final json = ExpenseParser.extractJsonObject((message['content'] as String?) ?? '');
    if (json == null) {
      throw AiException(
        AiHttpService.notUnderstood,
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
