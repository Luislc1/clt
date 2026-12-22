import 'dart:convert';

import 'package:clt/models/category.dart';
import 'package:clt/models/entry_draft.dart';
import 'package:clt/models/enums.dart';
import 'package:clt/models/reserve_movement.dart';
import 'package:clt/services/ai/ai_exception.dart';
import 'package:clt/services/ai/expense_parser.dart';
import 'package:clt/services/gemini_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _key = 'AIzaTESTE1234';

final _categories = [
  const EntryCategory(
    id: 1,
    slug: 'alimentacao',
    name: 'Alimentação',
    kind: EntryType.expense,
    icon: 'restaurant',
  ),
  const EntryCategory(
    id: 2,
    slug: 'transporte',
    name: 'Transporte',
    kind: EntryType.expense,
    icon: 'directions_car',
  ),
  const EntryCategory(
    id: 3,
    slug: 'assinaturas',
    name: 'Assinaturas',
    kind: EntryType.expense,
    icon: 'subscriptions',
  ),
  const EntryCategory(
    id: 4,
    slug: 'outro',
    name: 'Outro',
    kind: EntryType.expense,
    icon: 'more_horiz',
  ),
  const EntryCategory(
    id: 5,
    slug: 'salario',
    name: 'Salário',
    kind: EntryType.income,
    icon: 'payments',
  ),
  const EntryCategory(
    id: 6,
    slug: 'outra_receita',
    name: 'Outra receita',
    kind: EntryType.income,
    icon: 'more_horiz',
  ),
];

http.Response _gemini(Map<String, Object?> payload) => http.Response.bytes(
  utf8.encode(
    jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': jsonEncode(payload)},
            ],
          },
        },
      ],
    }),
  ),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Future<Object> _parse(GeminiService s, {String text = 'teste'}) async {
  try {
    return await s.parseExpense(
      apiKey: _key,
      model: 'modelo-teste',
      transcript: text,
      today: DateTime(2026, 12, 21),
      categories: _categories,
    );
  } on AiException catch (e) {
    return e;
  }
}

void main() {
  test('envia a chave só no header e interpreta um gasto simples', () async {
    late http.Request sent;
    final service = GeminiService(
      client: MockClient((req) async {
        sent = req;
        return _gemini({
          'tipo': 'despesa',
          'valor_total': 45,
          'produto': 'Combustível',
          'lugar': 'Posto',
          'data': '2026-12-20',
          'categoria': 'transporte',
          'canal': 'presencial',
          'pagamento': 'pix',
          'recorrencia': 'nenhuma',
          'confianca': 0.9,
        });
      }),
    );

    final draft = await service.parseExpense(
      apiKey: _key,
      model: 'modelo-teste',
      transcript: 'Gastei 45 no posto ontem',
      today: DateTime(2026, 12, 21),
      categories: _categories,
    );

    expect(sent.headers['x-goog-api-key'], _key);
    expect(sent.url.toString(), isNot(contains(_key)));
    expect(sent.url.path, endsWith('/models/modelo-teste:generateContent'));
    final body = jsonDecode(sent.body) as Map<String, Object?>;
    final config = body['generationConfig'] as Map;
    expect(config['responseMimeType'], 'application/json');
    expect(config.containsKey('responseJsonSchema'), isTrue);
    expect(config.containsKey('temperature'), isFalse); // depreciado no Gemini 3.x
    expect(service.workingMode, GeminiOutputMode.jsonSchema);

    expect(draft.type, EntryType.expense);
    expect(draft.amountCents, 4500);
    expect(draft.description, 'Combustível');
    expect(draft.place, 'Posto');
    expect(draft.date, DateTime(2026, 12, 20));
    expect(draft.categorySlug, 'transporte');
    expect(draft.paymentMethod, PaymentMethod.pix);
    expect(draft.recurrence, RecurrenceKind.none);
    expect(draft.source, EntrySource.voice);
    expect(draft.transcript, 'Gastei 45 no posto ontem');
  });

  test('categoria desconhecida vira "outro" e valor inválido fica vazio (RN-10)', () async {
    final service = GeminiService(
      client: MockClient(
        (_) async => _gemini({
          'tipo': 'despesa',
          'valor_total': -3,
          'produto': 'Aula de cerâmica',
          'lugar': null,
          'data': 'ontem',
          'categoria': 'hobbies',
          'categoria_outro': 'Hobbies',
          'canal': 'presencial',
          'pagamento': 'nao_informado',
          'recorrencia': 'nenhuma',
          'confianca': 0.4,
        }),
      ),
    );
    final draft = await _parse(service);
    final d = draft as EntryDraft;
    expect(d.categorySlug, 'outro');
    expect(d.customCategory, 'Hobbies');
    expect(d.amountCents, isNull);
    expect(d.place, isNull);
    expect(d.paymentMethod, isNull);
    expect(d.date, DateTime(2026, 12, 21)); // data inválida -> hoje
  });

  test('parcelado mantém o valor total e limita as parcelas', () async {
    final service = GeminiService(
      client: MockClient(
        (_) async => _gemini({
          'tipo': 'despesa',
          'valor_total': 450,
          'produto': 'Fone',
          'lugar': 'Amazon',
          'data': '2026-12-21',
          'categoria': 'alimentacao',
          'canal': 'online',
          'pagamento': 'credito',
          'recorrencia': 'parcelado',
          'parcelas': 99,
          'dia_cobranca': null,
          'confianca': 0.8,
        }),
      ),
    );
    final d = await _parse(service) as EntryDraft;
    expect(d.recurrence, RecurrenceKind.installment);
    expect(d.amountCents, 45000);
    expect(d.installments, 48);
    expect(d.billingDay, 21); // sem dia citado -> dia da data
    expect(d.channel, Channel.online);
  });

  test('receita nunca vira recorrência', () async {
    final service = GeminiService(
      client: MockClient(
        (_) async => _gemini({
          'tipo': 'receita',
          'valor_total': 4500,
          'produto': 'Salário',
          'lugar': null,
          'data': null,
          'categoria': 'salario',
          'canal': 'presencial',
          'pagamento': 'nao_informado',
          'recorrencia': 'assinatura',
          'confianca': 0.95,
        }),
      ),
    );
    final d = await _parse(service) as EntryDraft;
    expect(d.type, EntryType.income);
    expect(d.recurrence, RecurrenceKind.none);
    expect(d.billingDay, isNull);
  });

  group('erros viram mensagens em português sem a chave', () {
    Future<AiException> errorFor(int status, [String body = '{}']) async {
      final service = GeminiService(
        client: MockClient((_) async => http.Response(body, status)),
        retryDelay: Duration.zero,
      );
      final result = await _parse(service);
      expect(result, isA<AiException>());
      final e = result as AiException;
      expect(e.userMessage, isNot(contains(_key)));
      expect(e.toString(), isNot(contains(_key)));
      return e;
    }

    test('chave inválida', () async {
      final e = await errorFor(400, '{"error":{"message":"API key not valid."}}');
      expect(e.isAuthError, isTrue);
      expect(e.userMessage, contains('Chave da API inválida'));
    });
    test('403', () async => expect((await errorFor(403)).isAuthError, isTrue));
    test('modelo inexistente', () async {
      expect((await errorFor(404)).userMessage, contains('Modelo indisponível'));
    });
    test('cota', () async {
      expect((await errorFor(429)).userMessage, contains('Limite de uso'));
    });
    test('servidor instável', () async {
      final e = await errorFor(
        503,
        '{"error":{"code":503,"status":"UNAVAILABLE","message":"The model is overloaded."}}',
      );
      expect(e.userMessage, contains('A IA está instável'));
      expect(e.detail, 'HTTP 503 UNAVAILABLE: The model is overloaded.');
    });
    test('400 em todos os formatos', () async {
      final e = await errorFor(
        400,
        '{"error":{"code":400,"status":"INVALID_ARGUMENT","message":"Bad schema"}}',
      );
      expect(e.userMessage, contains('A IA recusou o pedido'));
      expect(e.detail, 'HTTP 400 INVALID_ARGUMENT: Bad schema');
    });
    test('a chave nunca aparece no detalhe', () async {
      final e = await errorFor(500, '{"error":{"message":"falhou com a chave $_key"}}');
      expect(e.detail, isNot(contains(_key)));
      expect(e.detail, contains('•••'));
    });
  });

  test('resposta sem JSON válido', () async {
    final service = GeminiService(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'não é json'},
                  ],
                },
              },
            ],
          }),
          200,
        ),
      ),
    );
    final e = await _parse(service) as AiException;
    expect(e.userMessage, contains('Não entendi esse gasto'));
  });

  test('testKey usa o header e aceita 200', () async {
    late http.Request sent;
    final service = GeminiService(
      client: MockClient((req) async {
        sent = req;
        return http.Response('{"models":[]}', 200);
      }),
    );
    await service.testKey(_key);
    expect(sent.method, 'GET');
    expect(sent.headers['x-goog-api-key'], _key);
    expect(sent.url.toString(), isNot(contains(_key)));
  });

  group('formatos alternativos quando a API recusa o schema', () {
    final ok = {
      'tipo': 'despesa',
      'valor_total': 110,
      'produto': 'Assinatura do Claude',
      'lugar': 'Claude',
      'data': '2026-12-21',
      'categoria': 'assinaturas',
      'canal': 'online',
      'pagamento': 'credito',
      'recorrencia': 'assinatura',
      'dia_cobranca': 5,
      'confianca': 0.9,
    };
    http.Response rejected() => http.Response(
      '{"error":{"code":400,"status":"INVALID_ARGUMENT","message":"Unknown name responseJsonSchema"}}',
      400,
    );

    test('cai para responseSchema e lembra o formato que funcionou', () async {
      final configs = <Map>[];
      final service = GeminiService(
        retryDelay: Duration.zero,
        client: MockClient((req) async {
          final config = (jsonDecode(req.body) as Map)['generationConfig'] as Map;
          configs.add(config);
          return config.containsKey('responseJsonSchema') ? rejected() : _gemini(ok);
        }),
      );

      final d = await _parse(service) as EntryDraft;
      expect(d.recurrence, RecurrenceKind.subscription);
      expect(d.billingDay, 5);
      expect(configs.length, 2);
      expect(configs[1].containsKey('responseSchema'), isTrue);
      expect(service.workingMode, GeminiOutputMode.openApiSchema);

      await _parse(service);
      expect(configs.length, 3); // a 2ª fala já vai direto no formato aceito
      expect(configs[2].containsKey('responseSchema'), isTrue);
    });

    test('sem schema nenhum, aceita JSON com cercas de markdown', () async {
      final bodies = <Map>[];
      final service = GeminiService(
        retryDelay: Duration.zero,
        client: MockClient((req) async {
          final body = jsonDecode(req.body) as Map;
          bodies.add(body);
          final config = body['generationConfig'] as Map;
          if (config.containsKey('responseJsonSchema') || config.containsKey('responseSchema')) {
            return rejected();
          }
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'candidates': [
                  {
                    'content': {
                      'parts': [
                        {'text': 'pensando...', 'thought': true},
                        {'text': '```json\n${jsonEncode(ok)}\n```'},
                      ],
                    },
                  },
                ],
              }),
            ),
            200,
          );
        }),
      );

      final d = await _parse(service) as EntryDraft;
      expect(d.amountCents, 11000);
      expect(service.workingMode, GeminiOutputMode.plainJson);
      final instruction =
          (((bodies.last['systemInstruction'] as Map)['parts'] as List).first as Map)['text']
              as String;
      expect(instruction, contains('exatamente as chaves'));
    });
  });

  test('repete uma vez quando a IA está sobrecarregada', () async {
    var calls = 0;
    final service = GeminiService(
      retryDelay: Duration.zero,
      client: MockClient((_) async {
        calls++;
        if (calls == 1) return http.Response('{"error":{"code":503}}', 503);
        return _gemini({
          'tipo': 'despesa',
          'valor_total': 10,
          'produto': 'Café',
          'lugar': 'Padaria',
          'data': '2026-12-21',
          'categoria': 'alimentacao',
          'canal': 'presencial',
          'pagamento': 'pix',
          'recorrencia': 'nenhuma',
          'confianca': 0.9,
        });
      }),
    );
    final d = await _parse(service) as EntryDraft;
    expect(calls, 2);
    expect(d.amountCents, 1000);
  });

  test('extractJsonObject', () {
    expect(ExpenseParser.extractJsonObject('```json\n{"a": 1}\n```'), {'a': 1});
    expect(ExpenseParser.extractJsonObject('sem json'), isNull);
    expect(ExpenseParser.extractJsonObject('{quebrado'), isNull);
  });

  group('créditos esgotados (HTTP 402)', () {
    const depleted =
        '{"error":{"code":402,"status":"RESOURCE_EXHAUSTED","message":"Your prepayment credits are depleted."}}';

    test('mensagem em português e pede outra chave, sem repetir a chamada', () async {
      var calls = 0;
      final service = GeminiService(
        retryDelay: Duration.zero,
        client: MockClient((_) async {
          calls++;
          return http.Response(depleted, 402);
        }),
      );
      final e = await _parse(service) as AiException;
      expect(calls, 1);
      expect(e.isBillingError, isTrue);
      expect(e.needsNewKey, isTrue);
      expect(e.userMessage, contains('créditos da sua conta da API acabaram'));
      expect(e.detail, startsWith('HTTP 402 RESOURCE_EXHAUSTED'));
    });

    test('testKey com modelo recusa chave sem créditos', () async {
      final service = GeminiService(
        client: MockClient(
          (req) async => req.method == 'GET'
              ? http.Response('{"models":[]}', 200)
              : http.Response(depleted, 402),
        ),
      );
      expect(
        () => service.testKey(_key, model: 'gemini-3.5-flash-lite'),
        throwsA(isA<AiException>().having((e) => e.isBillingError, 'isBillingError', true)),
      );
    });

    test('testKey aceita a chave se o modelo estiver errado (troca em Ajustes)', () async {
      final service = GeminiService(
        client: MockClient(
          (req) async => req.method == 'GET'
              ? http.Response('{"models":[]}', 200)
              : http.Response('{"error":{"code":404}}', 404),
        ),
      );
      await service.testKey(_key, model: 'modelo-que-nao-existe');
    });
  });

  group('pagamento: à vista por padrão, crédito só se falar', () {
    Map<String, Object?> base(Map<String, Object?> extra) => {
      'tipo': 'despesa',
      'valor_total': 300,
      'produto': 'Tênis',
      'lugar': null,
      'data': '2026-12-21',
      'categoria': 'alimentacao',
      'canal': 'presencial',
      'pagamento': 'nao_informado',
      'recorrencia': 'nenhuma',
      'parcelas': null,
      'dia_cobranca': null,
      'confianca': 0.9,
      ...extra,
    };

    Future<EntryDraft> parse(Map<String, Object?> extra) async =>
        await _parse(GeminiService(client: MockClient((_) async => _gemini(base(extra)))))
            as EntryDraft;

    test('sem falar de crédito: à vista, sem parcelas', () async {
      final d = await parse({});
      expect(d.paymentMethod, isNull);
      expect(d.recurrence, RecurrenceKind.none);
      expect(d.installments, isNull);
    });

    test('"no crédito em 3x" vira parcelado mesmo se a IA não marcar a recorrência', () async {
      final d = await parse({'pagamento': 'credito', 'parcelas': 3});
      expect(d.paymentMethod, PaymentMethod.credit);
      expect(d.recurrence, RecurrenceKind.installment);
      expect(d.installments, 3);
      expect(d.billingDay, 21);
    });

    test('crédito sem dizer as vezes: crédito à vista, sem recorrência', () async {
      final d = await parse({'pagamento': 'credito', 'parcelas': 1});
      expect(d.paymentMethod, PaymentMethod.credit);
      expect(d.recurrence, RecurrenceKind.none);
    });

    test('parcelado é sempre no crédito', () async {
      final d = await parse({'recorrencia': 'parcelado', 'parcelas': 5});
      expect(d.paymentMethod, PaymentMethod.credit);
      expect(d.installments, 5);
    });
  });

  group('cancelar custo fixo', () {
    test('a fala "cancelei a Netflix" vira ação de cancelar com o nome', () async {
      final service = GeminiService(
        client: MockClient(
          (_) async => _gemini({
            'acao': 'cancelar_fixo',
            'fixo_nome': ' Netflix ',
            'tipo': 'despesa',
            'valor_total': null,
            'categoria': 'assinaturas',
            'canal': 'online',
            'pagamento': 'nao_informado',
            'recorrencia': 'nenhuma',
            'confianca': 0.9,
          }),
        ),
      );
      final d = await _parse(service, text: 'cancelei a Netflix') as EntryDraft;
      expect(d.action, DraftAction.cancelFixed);
      expect(d.fixedName, 'Netflix');
      expect(d.transcript, 'cancelei a Netflix');
    });

    test('os custos fixos ativos vão na instrução; sem acao é lançamento', () async {
      late Map<String, Object?> body;
      final service = GeminiService(
        client: MockClient((req) async {
          body = jsonDecode(req.body) as Map<String, Object?>;
          return _gemini({
            'tipo': 'despesa',
            'valor_total': 10,
            'categoria': 'alimentacao',
            'canal': 'presencial',
            'pagamento': 'pix',
            'recorrencia': 'nenhuma',
            'confianca': 0.9,
          });
        }),
      );
      final d = await service.parseExpense(
        apiKey: _key,
        model: 'modelo-teste',
        transcript: 'pão 10 reais',
        today: DateTime(2026, 12, 21),
        categories: _categories,
        fixedCosts: const ['Netflix (assinatura)', 'Aluguel (conta fixa)'],
      );
      expect(d.action, DraftAction.entry);
      expect(d.amountCents, 1000);
      expect(jsonEncode(body['systemInstruction']), contains('Netflix (assinatura)'));
      expect(jsonEncode(body['systemInstruction']), contains('cancelar_fixo'));
    });
  });

  group('reserva de emergência', () {
    Future<EntryDraft> parseReserve(String? move, Object? value) async => await _parse(
      GeminiService(
        client: MockClient(
          (_) async => _gemini({
            'acao': 'reserva',
            'reserva_movimento': move,
            'tipo': 'despesa',
            'valor_total': value,
            'data': '2026-12-20',
            'categoria': 'outro',
            'canal': 'presencial',
            'pagamento': 'nao_informado',
            'recorrencia': 'nenhuma',
            'confianca': 0.9,
          }),
        ),
      ),
      text: 'coloquei 500 na reserva',
    ) as EntryDraft;

    test('"coloquei 500 na reserva" vira guardar 500 na data falada', () async {
      final d = await parseReserve('guardar', 500);
      expect(d.action, DraftAction.reserve);
      expect(d.reserveMove, ReserveMove.deposit);
      expect(d.amountCents, 50000);
      expect(d.date, DateTime(2026, 12, 20));
    });

    test('retirar, definir e valor inválido', () async {
      expect((await parseReserve('retirar', 200)).reserveMove, ReserveMove.withdraw);
      expect((await parseReserve('definir', 10000)).reserveMove, ReserveMove.adjust);
      expect((await parseReserve(null, 'muito')).amountCents, isNull);
      expect((await parseReserve('guardar', -5)).amountCents, isNull);
    });
  });
}
