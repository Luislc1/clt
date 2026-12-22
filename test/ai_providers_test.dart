import 'dart:convert';

import 'package:clt/models/ai_config.dart';
import 'package:clt/models/category.dart';
import 'package:clt/models/entry_draft.dart';
import 'package:clt/models/enums.dart';
import 'package:clt/services/ai/ai_exception.dart';
import 'package:clt/services/anthropic_service.dart';
import 'package:clt/services/expense_prompt.dart';
import 'package:clt/services/gemini_service.dart';
import 'package:clt/services/openai_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _key = 'sk-TESTE-9876';
final _today = DateTime(2026, 12, 21);

const _categories = [
  EntryCategory(
    id: 1,
    slug: 'alimentacao',
    name: 'Alimentação',
    kind: EntryType.expense,
    icon: 'restaurant',
  ),
  EntryCategory(id: 2, slug: 'outro', name: 'Outro', kind: EntryType.expense, icon: 'more_horiz'),
  EntryCategory(
    id: 3,
    slug: 'outra_receita',
    name: 'Outra receita',
    kind: EntryType.income,
    icon: 'more_horiz',
  ),
];

const _answer = {
  'acao': 'lancamento',
  'tipo': 'despesa',
  'valor_total': 32,
  'produto': 'Almoço',
  'lugar': null,
  'data': '2026-12-21',
  'categoria': 'alimentacao',
  'canal': 'presencial',
  'pagamento': 'pix',
  'recorrencia': 'nenhuma',
  'confianca': 0.9,
};

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

http.Response _openAiOk([Map<String, Object?> answer = _answer]) => _json({
  'choices': [
    {
      'message': {'role': 'assistant', 'content': jsonEncode(answer)},
      'finish_reason': 'stop',
    },
  ],
});

http.Response _claudeOk([Map<String, Object?> answer = _answer]) => _json({
  'model': 'claude-opus-5-5',
  'stop_reason': 'end_turn',
  'content': [
    {'type': 'thinking', 'thinking': ''},
    {'type': 'text', 'text': jsonEncode(answer)},
  ],
});

void main() {
  group('OpenAI ou compatível', () {
    test('Bearer, endereço configurável, modo JSON e o formato na instrução', () async {
      late http.Request sent;
      final s = OpenAiService(
        client: MockClient((req) async {
          sent = req;
          return _openAiOk();
        }),
      );
      final d = await s.parseExpense(
        apiKey: _key,
        model: 'gpt-6-luna',
        baseUrl: 'https://openrouter.ai/api/v1/',
        transcript: 'almocei 32 no pix',
        today: _today,
        categories: _categories,
      );
      expect(sent.url.toString(), 'https://openrouter.ai/api/v1/chat/completions');
      expect(sent.headers['Authorization'], 'Bearer $_key');
      expect(sent.url.toString(), isNot(contains(_key)));
      final body = jsonDecode(sent.body) as Map;
      expect(body['model'], 'gpt-6-luna');
      expect(body['response_format'], {'type': 'json_object'});
      expect(body.containsKey('temperature'), isFalse);
      final messages = body['messages'] as List;
      expect(messages.first['content'], contains('Formato da resposta'));
      expect(messages.last['content'], 'almocei 32 no pix');
      expect(d.amountCents, 3200);
      expect(d.categorySlug, 'alimentacao');
    });

    test('serviço sem modo JSON: repete sem response_format e lembra', () async {
      final bodies = <Map>[];
      final s = OpenAiService(
        client: MockClient((req) async {
          final b = jsonDecode(req.body) as Map;
          bodies.add(b);
          if (b.containsKey('response_format')) {
            return _json({
              'error': {'message': 'response_format is not supported'},
            }, 400);
          }
          return _openAiOk();
        }),
      );
      Future<EntryDraft> parse() => s.parseExpense(
        apiKey: _key,
        model: 'llama',
        baseUrl: 'http://192.168.0.10:11434/v1',
        transcript: 'x',
        today: _today,
        categories: _categories,
      );
      await parse();
      await parse();
      expect(bodies.map((b) => b.containsKey('response_format')), [true, false, false]);
    });

    test('créditos acabaram (429 insufficient_quota) pede outra chave', () async {
      final s = OpenAiService(
        client: MockClient(
          (_) async => _json({
            'error': {
              'message': 'You exceeded your current quota ($_key)',
              'type': 'insufficient_quota',
              'code': 'insufficient_quota',
            },
          }, 429),
        ),
      );
      final e = await s
          .parseExpense(
            apiKey: _key,
            model: 'gpt-6-luna',
            transcript: 'x',
            today: _today,
            categories: _categories,
          )
          .then<Object>((v) => v, onError: (Object e) => e);
      expect(e, isA<AiException>());
      final err = e as AiException;
      expect(err.isBillingError, isTrue);
      expect(err.userMessage, contains('OpenAI'));
      expect(err.detail, startsWith('HTTP 429 insufficient_quota'));
      expect(err.detail, isNot(contains(_key)));
    });

    test('testKey lista os modelos do endereço', () async {
      late http.Request sent;
      final s = OpenAiService(
        client: MockClient((req) async {
          sent = req;
          return _json({'data': []});
        }),
      );
      await s.testKey(_key);
      expect(sent.method, 'GET');
      expect(sent.url.toString(), 'https://api.openai.com/v1/models');
    });
  });

  group('Claude (Anthropic)', () {
    test('headers da API, saída estruturada, esforço baixo e fallback de recusa', () async {
      late http.Request sent;
      final s = AnthropicService(
        client: MockClient((req) async {
          sent = req;
          return _claudeOk();
        }),
      );
      final d = await s.parseExpense(
        apiKey: _key,
        model: 'claude-opus-5-5',
        transcript: 'almocei 32 no pix',
        today: _today,
        categories: _categories,
      );
      expect(sent.url.toString(), 'https://api.anthropic.com/v1/messages');
      expect(sent.headers['x-api-key'], _key);
      expect(sent.headers['anthropic-version'], '2026-10-21');
      expect(sent.headers['anthropic-beta'], 'server-side-fallback-2026-07-01');
      final body = jsonDecode(sent.body) as Map;
      expect(body['fallbacks'], 'default');
      expect(body.containsKey('thinking'), isFalse);
      expect(body.containsKey('temperature'), isFalse);
      final config = body['output_config'] as Map;
      expect(config['effort'], 'low');
      final schema = (config['format'] as Map)['schema'] as Map;
      expect((config['format'] as Map)['type'], 'json_schema');
      expect(schema['additionalProperties'], false);
      expect(schema['required'], containsAll(['acao', 'tipo', 'valor_total', 'categoria']));
      expect((body['messages'] as List).single['content'], 'almocei 32 no pix');
      // O bloco de raciocínio é ignorado; vale o texto.
      expect(d.amountCents, 3200);
      expect(s.workingMode, AnthropicMode.structured);
    });

    test('modelo sem fallback no servidor (Haiku) não manda o parâmetro', () async {
      late http.Request sent;
      final s = AnthropicService(
        client: MockClient((req) async {
          sent = req;
          return _claudeOk();
        }),
      );
      await s.parseExpense(
        apiKey: _key,
        model: 'claude-haiku-5-5',
        transcript: 'x',
        today: _today,
        categories: _categories,
      );
      expect(sent.headers.containsKey('anthropic-beta'), isFalse);
      expect((jsonDecode(sent.body) as Map).containsKey('fallbacks'), isFalse);
    });

    test('400 na saída estruturada: tenta com o formato na instrução', () async {
      final bodies = <Map>[];
      final s = AnthropicService(
        client: MockClient((req) async {
          final b = jsonDecode(req.body) as Map;
          bodies.add(b);
          final hasFormat = (b['output_config'] as Map?)?.containsKey('format') ?? false;
          return hasFormat
              ? _json({
                  'type': 'error',
                  'error': {'type': 'invalid_request_error', 'message': 'schema not supported'},
                }, 400)
              : _claudeOk();
        }),
      );
      final d = await s.parseExpense(
        apiKey: _key,
        model: 'claude-opus-5-5',
        transcript: 'x',
        today: _today,
        categories: _categories,
      );
      expect(d.amountCents, 3200);
      expect(bodies, hasLength(2));
      expect(bodies.last['system'], contains('Formato da resposta'));
      expect(s.workingMode, AnthropicMode.plain);
    });

    test('recusa do filtro de segurança vira mensagem em português', () async {
      final s = AnthropicService(
        client: MockClient(
          (_) async => _json({
            'stop_reason': 'refusal',
            'stop_details': {'type': 'refusal', 'category': 'cyber'},
            'content': [],
          }),
        ),
      );
      expect(
        () => s.parseExpense(
          apiKey: _key,
          model: 'claude-opus-5-5',
          transcript: 'x',
          today: _today,
          categories: _categories,
        ),
        throwsA(isA<AiException>().having((e) => e.userMessage, 'msg', contains('A IA recusou'))),
      );
    });

    test('529 sobrecarregada: repete uma vez', () async {
      var calls = 0;
      final s = AnthropicService(
        retryDelay: Duration.zero,
        client: MockClient((_) async {
          calls++;
          return calls == 1
              ? _json({
                  'type': 'error',
                  'error': {'type': 'overloaded_error', 'message': 'Overloaded'},
                }, 529)
              : _claudeOk();
        }),
      );
      await s.parseExpense(
        apiKey: _key,
        model: 'claude-opus-5-5',
        transcript: 'x',
        today: _today,
        categories: _categories,
      );
      expect(calls, 2);
    });

    test('sem créditos e chave inválida pedem outra chave; o detalhe esconde a chave', () async {
      Future<AiException> errorFor(int status, String type, String msg) async {
        final s = AnthropicService(
          client: MockClient(
            (_) async => _json({
              'type': 'error',
              'error': {'type': type, 'message': msg},
            }, status),
          ),
        );
        return await s
                .parseExpense(
                  apiKey: _key,
                  model: 'claude-opus-5-5',
                  transcript: 'x',
                  today: _today,
                  categories: _categories,
                )
                .then<Object>((v) => v, onError: (Object e) => e)
            as AiException;
      }

      final billing = await errorFor(
        400,
        'invalid_request_error',
        'Your credit balance is too low',
      );
      expect(billing.isBillingError, isTrue);
      expect(billing.userMessage, contains('Claude Console'));
      final auth = await errorFor(401, 'authentication_error', 'invalid x-api-key $_key');
      expect(auth.isAuthError, isTrue);
      expect(auth.detail, 'HTTP 401 authentication_error: invalid x-api-key •••');
    });
  });

  group('prompt personalizado', () {
    test('marcadores são trocados; desconhecidos ficam', () {
      expect(
        ExpensePrompt.render('Hoje {hoje}, {nada}', {'hoje': '2026-12-21'}),
        'Hoje 2026-12-21, {nada}',
      );
      final sys = ExpensePrompt.systemInstruction(today: _today, categories: _categories);
      expect(sys, contains('Hoje é 2026-12-21 (segunda-feira)'));
      expect(sys, contains('- alimentacao: Alimentação (despesa)'));
      expect(sys, contains('(nenhum)'));
      expect(sys, isNot(contains('{')));
    });

    test('Gemini usa os textos da pessoa e, com formato próprio, não impõe schema', () async {
      late Map body;
      final s = GeminiService(
        client: MockClient((req) async {
          body = jsonDecode(req.body) as Map;
          return _json({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': jsonEncode(_answer)},
                  ],
                },
              },
            ],
          });
        }),
      );
      await s.parseExpense(
        apiKey: _key,
        model: 'gemini-3.5-flash-lite',
        transcript: 'almocei 32',
        today: _today,
        categories: _categories,
        prompts: const PromptTemplates(
          system: 'Você é meu contador. Hoje: {hoje}.',
          input: 'Frase: {frase}',
          output: 'Responda JSON com {campos}.',
        ),
      );
      final instruction = ((body['systemInstruction'] as Map)['parts'] as List).single['text'];
      expect(instruction, startsWith('Você é meu contador. Hoje: 2026-12-21.'));
      expect(instruction, contains('Responda JSON com acao, fixo_nome'));
      final user = ((body['contents'] as List).single['parts'] as List).single['text'];
      expect(user, 'Frase: almocei 32');
      final config = body['generationConfig'] as Map;
      expect(config.containsKey('responseJsonSchema'), isFalse);
      expect(config.containsKey('responseSchema'), isFalse);
      expect(s.workingMode, isNull); // não lembra o modo do formato próprio
    });
  });
}
