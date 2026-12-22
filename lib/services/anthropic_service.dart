import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/ai_config.dart';
import '../models/category.dart';
import '../models/entry_draft.dart';
import 'ai/ai_exception.dart';
import 'ai/ai_http.dart';
import 'ai/expense_parser.dart';
import 'expense_prompt.dart';

/// Formatos tentados na Anthropic, nesta ordem. Um 400 (fora chave e créditos) passa
/// para o próximo; o que funcionou fica lembrado para o mesmo modelo.
enum AnthropicMode {
  /// Saída estruturada (`output_config.format` com JSON Schema) e esforço baixo.
  structured,

  /// Formato descrito na instrução, esforço baixo.
  plain,

  /// Formato descrito na instrução, sem `output_config` (modelos antigos).
  bare,
}

/// Messages API da Anthropic (Claude) por REST: Dart não tem SDK oficial.
class AnthropicService extends AiHttpService {
  AnthropicService({super.client, super.retryDelay});

  @override
  AiProvider get provider => AiProvider.anthropic;

  static const _base = 'https://api.anthropic.com/v1';
  static const apiVersion = '2026-10-21';

  /// Modelos que aceitam `fallbacks: "default"`: se o filtro de segurança recusar por
  /// engano, a própria API refaz o pedido num modelo alternativo.
  static const _fallbackModels = {
    'claude-fable-5-2',
    'claude-fable-5-1',
    'claude-opus-5-5',
    'claude-opus-5',
    'claude-sonnet-5-5',
  };
  static const _fallbackBeta = 'server-side-fallback-2026-07-01';

  /// O raciocínio do Claude não pode ser desligado nos modelos atuais: mais folga que os outros.
  @override
  Duration get timeout => const Duration(seconds: 30);

  /// 529 = API sobrecarregada (passageiro).
  @override
  bool isTransient(int code) => super.isTransient(code) || code == 529;

  @override
  bool isBillingError(http.Response res) =>
      super.isBillingError(res) ||
      (res.statusCode == 400 && AiHttpService.bodyLower(res).contains('credit balance'));

  String? _modeModel;
  AnthropicMode? _workingMode;

  /// Formato que funcionou na última chamada (para testes e diagnóstico).
  AnthropicMode? get workingMode => _workingMode;

  Map<String, String> _headers(String apiKey, {bool fallback = false}) => {
    'Content-Type': 'application/json',
    'x-api-key': apiKey,
    'anthropic-version': apiVersion,
    if (fallback) 'anthropic-beta': _fallbackBeta,
  };

  /// Testa a chave listando modelos. Com [model], faz uma chamada mínima para pegar falta
  /// de créditos; outros erros dela (modelo errado, limite) não impedem salvar.
  Future<void> testKey(String apiKey, {String? model}) async {
    final res = await send(
      () => client.get(Uri.parse('$_base/models?limit=1'), headers: _headers(apiKey)),
      apiKey,
    );
    throwIfError(res, apiKey);
    if (model == null || model.trim().isEmpty) return;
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

  /// JSON Schema aceito pela saída estruturada: objeto fechado e todos os campos presentes.
  static Map<String, Object?> schema(List<EntryCategory> categories) {
    final s = Map<String, Object?>.of(ExpensePrompt.jsonSchema(categories));
    s['required'] = (s['properties']! as Map).keys.toList();
    s['additionalProperties'] = false;
    return s;
  }

  Future<EntryDraft> parseExpense({
    required String apiKey,
    required String model,
    required String transcript,
    required DateTime today,
    required List<EntryCategory> categories,
    List<String> fixedCosts = const [],
    PromptTemplates prompts = PromptTemplates.none,
  }) async {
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
            // Extração curta: esforço baixo responde mais rápido.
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

  /// Junta os blocos de texto (ignora raciocínio e avisos de fallback) e extrai o JSON.
  Map<String, Object?> _decodeJson(http.Response res, String apiKey) {
    final decoded = AiHttpService.decodeBody(res);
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
      throw AiException(AiHttpService.notUnderstood, detail: 'stop_reason: $stop');
    }
    return json;
  }
}
