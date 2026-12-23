import 'dart:convert';

import 'package:clt/features/assistant/models/ai_config.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/models/expense_request.dart';
import 'package:clt/features/assistant/models/prompt_templates.dart';
import 'package:http/http.dart' as http;

import 'test_data.dart';

abstract final class AiFixtures {
  static const apiKey = 'sk-TESTE-9876';
  static final today = DateTime(2026, 12, 21);

  static const answer = <String, Object?>{
    'acao': 'lancamento',
    'tipo': 'despesa',
    'valor_total': 32,
    'produto': 'Almoço',
    'lugar': null,
    'data': '2026-12-21',
    'categoria': 'mercado',
    'canal': 'presencial',
    'pagamento': 'pix',
    'recorrencia': 'nenhuma',
    'confianca': 0.9,
  };

  static AiConfig config(
    AiProvider provider, {
    String? model,
    String? baseUrl,
    PromptTemplates prompts = PromptTemplates.none,
  }) => AiConfig(
    provider: provider,
    apiKey: apiKey,
    model: model ?? provider.defaultModel,
    baseUrl: baseUrl,
    prompts: prompts,
  );

  static ExpenseRequest request({
    String transcript = 'almocei 32 no pix',
    List<String> fixedCosts = const [],
  }) => ExpenseRequest(
    transcript: transcript,
    today: today,
    categories: TestData.categories,
    fixedCosts: fixedCosts,
  );

  static http.Response json(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  static http.Response gemini([Map<String, Object?> payload = answer]) => geminiParts([
    {'text': jsonEncode(payload)},
  ]);

  static http.Response geminiParts(List<Map<String, Object?>> parts) => json({
    'candidates': [
      {
        'content': {'parts': parts},
      },
    ],
  });

  static http.Response openAi([Map<String, Object?> payload = answer]) => json({
    'choices': [
      {
        'message': {'role': 'assistant', 'content': jsonEncode(payload)},
        'finish_reason': 'stop',
      },
    ],
  });

  static http.Response claude([Map<String, Object?> payload = answer]) => json({
    'model': 'claude-opus-5-5',
    'stop_reason': 'end_turn',
    'content': [
      {'type': 'thinking', 'thinking': ''},
      {'type': 'text', 'text': jsonEncode(payload)},
    ],
  });

  static http.Response claudeError(int status, String type, String message) => json({
    'type': 'error',
    'error': {'type': type, 'message': message},
  }, status);

  static Map<String, Object?> bodyOf(http.Request request) =>
      jsonDecode(request.body) as Map<String, Object?>;
}
