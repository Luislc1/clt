import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/ai_config.dart';
import '../models/category.dart';
import '../models/entry_draft.dart';
import 'ai/ai_exception.dart';
import 'ai/ai_http.dart';
import 'ai/expense_parser.dart';
import 'expense_prompt.dart';

/// Formatos de saída estruturada, tentados nesta ordem. Se a API recusar um com HTTP 400,
/// o serviço tenta o próximo e passa a usar o que funcionou.
enum GeminiOutputMode {
  /// `responseJsonSchema` com JSON Schema padrão (formato atual da API).
  jsonSchema,

  /// `responseSchema` no formato OpenAPI (formato antigo).
  openApiSchema,

  /// Só `responseMimeType: application/json`; o formato vai descrito na instrução.
  plainJson,
}

/// Chamada REST ao Gemini com a chave do próprio usuário (header, nunca na URL).
class GeminiService extends AiHttpService {
  GeminiService({super.client, super.retryDelay});

  @override
  AiProvider get provider => AiProvider.gemini;

  static const _base = 'https://generativelanguage.googleapis.com/v1beta';

  GeminiOutputMode? _workingMode;

  /// Formato que a API aceitou na última chamada bem-sucedida.
  GeminiOutputMode? get workingMode => _workingMode;

  Map<String, String> _headers(String apiKey) => {
    'Content-Type': 'application/json',
    'x-goog-api-key': apiKey,
  };

  /// O Google responde 400 (e não 401) para chave inválida.
  @override
  bool isAuthError(http.Response res) =>
      super.isAuthError(res) ||
      (res.statusCode == 400 && AiHttpService.bodyLower(res).contains('api key'));

  /// Testa a chave listando modelos (RF-01). Com [model], faz também uma chamada mínima
  /// para pegar créditos esgotados (HTTP 402), que a listagem de modelos não acusa.
  /// Outros erros dessa chamada (modelo errado, cota) não impedem salvar a chave.
  Future<void> testKey(String apiKey, {String? model}) async {
    final res = await send(
      () => client.get(Uri.parse('$_base/models?pageSize=1'), headers: _headers(apiKey)),
      apiKey,
    );
    throwIfError(res, apiKey);
    if (model == null || model.trim().isEmpty) return;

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

  /// Transforma a frase transcrita num rascunho validado (RN-10).
  Future<EntryDraft> parseExpense({
    required String apiKey,
    required String model,
    required String transcript,
    required DateTime today,
    required List<EntryCategory> categories,
    List<String> fixedCosts = const [],
    PromptTemplates prompts = PromptTemplates.none,
  }) async {
    final uri = Uri.parse('$_base/models/${_modelId(model)}:generateContent');
    // Formato de resposta personalizado: sem schema, vale o texto da pessoa.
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
        // Formato recusado (ex.: campo de schema não suportado): tenta o próximo.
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
      // Sem `temperature`: depreciado nos modelos Gemini 3.x.
      'generationConfig': {
        'responseMimeType': 'application/json',
        if (mode == GeminiOutputMode.jsonSchema)
          'responseJsonSchema': ExpensePrompt.jsonSchema(categories),
        if (mode == GeminiOutputMode.openApiSchema)
          'responseSchema': ExpensePrompt.responseSchema(categories),
      },
    };
  }

  /// Lê o texto da resposta (ignorando partes de raciocínio) e extrai o objeto JSON.
  Map<String, Object?> _decodeJson(http.Response res) {
    final decoded = AiHttpService.decodeBody(res);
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
        AiHttpService.notUnderstood,
        detail: 'finishReason: ${candidate['finishReason']}',
      );
    }
    return json;
  }
}
