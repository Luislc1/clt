import 'dart:convert';

import 'package:clt/models/category.dart';
import 'package:clt/models/entry_draft.dart';
import 'package:clt/models/enums.dart';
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
  } on GeminiException catch (e) {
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
    expect((body['generationConfig'] as Map)['responseMimeType'], 'application/json');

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
    Future<GeminiException> errorFor(int status, [String body = '{}']) async {
      final service = GeminiService(client: MockClient((_) async => http.Response(body, status)));
      final result = await _parse(service);
      expect(result, isA<GeminiException>());
      final e = result as GeminiException;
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
    test('servidor', () async {
      expect((await errorFor(503)).userMessage, contains('Não foi possível falar com a IA'));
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
    final e = await _parse(service) as GeminiException;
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
}
