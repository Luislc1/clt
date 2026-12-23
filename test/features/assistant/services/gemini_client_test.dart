import 'dart:convert';

import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/models/prompt_templates.dart';
import 'package:clt/features/assistant/services/ai_exception.dart';
import 'package:clt/features/assistant/services/gemini_client.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/ai_fixtures.dart';

const _key = AiFixtures.apiKey;
final _config = AiFixtures.config(AiProvider.gemini, model: 'modelo-teste');

http.Response _rejectedSchema() => http.Response(
  '{"error":{"code":400,"status":"INVALID_ARGUMENT","message":"Unknown name responseJsonSchema"}}',
  400,
);

Map<String, Object?> _generationConfig(http.Request request) =>
    AiFixtures.bodyOf(request)['generationConfig']! as Map<String, Object?>;

Future<AiException> _errorFor(GeminiClient client) async {
  try {
    await client.parseExpense(_config, AiFixtures.request());
  } on AiException catch (error) {
    return error;
  }
  throw StateError('esperava AiException');
}

void main() {
  group('GeminiClient.parseExpense', () {
    test('envia a chave só no header, nunca na URL', () async {
      // Arrange
      late http.Request sent;
      final client = GeminiClient(
        client: MockClient((request) async {
          sent = request;
          return AiFixtures.gemini();
        }),
      );

      // Act
      await client.parseExpense(_config, AiFixtures.request());

      // Assert
      expect(sent.headers['x-goog-api-key'], _key);
      expect(sent.url.toString(), isNot(contains(_key)));
      expect(sent.url.path, endsWith('/models/modelo-teste:generateContent'));
    });

    test('pede JSON com schema e sem temperatura', () async {
      // Arrange
      late http.Request sent;
      final client = GeminiClient(
        client: MockClient((request) async {
          sent = request;
          return AiFixtures.gemini();
        }),
      );

      // Act
      await client.parseExpense(_config, AiFixtures.request());

      // Assert
      final config = _generationConfig(sent);
      expect(config['responseMimeType'], 'application/json');
      expect(config.containsKey('responseJsonSchema'), isTrue);
      expect(config.containsKey('temperature'), isFalse);
      expect(client.workingMode, GeminiOutputMode.jsonSchema);
    });

    test('devolve o rascunho interpretado com a fala original', () async {
      // Arrange
      final client = GeminiClient(client: MockClient((_) async => AiFixtures.gemini()));
      final request = AiFixtures.request(transcript: 'almocei 32 no pix');

      // Act
      final draft = await client.parseExpense(_config, request);

      // Assert
      expect(draft.type, EntryType.expense);
      expect(draft.amountCents, 3200);
      expect(draft.categorySlug, 'mercado');
      expect(draft.transcript, 'almocei 32 no pix');
    });

    test('resposta sem JSON vira mensagem de que não entendeu', () async {
      // Arrange
      final client = GeminiClient(
        client: MockClient(
          (_) async => AiFixtures.geminiParts([
            {'text': 'não é json'},
          ]),
        ),
      );

      // Act
      final error = await _errorFor(client);

      // Assert
      expect(error.userMessage, contains('Não entendi esse gasto'));
    });

    test('repete uma vez quando a IA está sobrecarregada', () async {
      // Arrange
      var calls = 0;
      final client = GeminiClient(
        retryDelay: Duration.zero,
        client: MockClient((_) async {
          calls++;
          return calls == 1 ? http.Response('{"error":{"code":503}}', 503) : AiFixtures.gemini();
        }),
      );

      // Act
      final draft = await client.parseExpense(_config, AiFixtures.request());

      // Assert
      expect(calls, 2);
      expect(draft.amountCents, 3200);
    });

    test('envia os custos fixos ativos na instrução', () async {
      // Arrange
      late http.Request sent;
      final client = GeminiClient(
        client: MockClient((request) async {
          sent = request;
          return AiFixtures.gemini();
        }),
      );
      final request = AiFixtures.request(fixedCosts: ['Netflix (assinatura)']);

      // Act
      await client.parseExpense(_config, request);

      // Assert
      final instruction = jsonEncode(AiFixtures.bodyOf(sent)['systemInstruction']);
      expect(instruction, contains('Netflix (assinatura)'));
      expect(instruction, contains('cancelar_fixo'));
    });

    test('usa os textos personalizados e não impõe schema com formato próprio', () async {
      // Arrange
      late http.Request sent;
      final client = GeminiClient(
        client: MockClient((request) async {
          sent = request;
          return AiFixtures.gemini();
        }),
      );
      final config = AiFixtures.config(
        AiProvider.gemini,
        prompts: const PromptTemplates(
          system: 'Você é meu contador. Hoje: {hoje}.',
          input: 'Frase: {frase}',
          output: 'Responda JSON com {campos}.',
        ),
      );

      // Act
      await client.parseExpense(config, AiFixtures.request(transcript: 'almocei 32'));

      // Assert
      final body = AiFixtures.bodyOf(sent);
      final instruction = jsonEncode(body['systemInstruction']);
      final userText = jsonEncode(body['contents']);
      expect(instruction, contains('Você é meu contador. Hoje: 2026-12-21.'));
      expect(instruction, contains('Responda JSON com acao, fixo_nome'));
      expect(userText, contains('Frase: almocei 32'));
      expect(_generationConfig(sent).containsKey('responseJsonSchema'), isFalse);
      expect(_generationConfig(sent).containsKey('responseSchema'), isFalse);
      expect(client.workingMode, isNull);
    });
  });

  group('GeminiClient formatos alternativos', () {
    test('cai para responseSchema quando o schema JSON é recusado', () async {
      // Arrange
      final configs = <Map<String, Object?>>[];
      final client = GeminiClient(
        retryDelay: Duration.zero,
        client: MockClient((request) async {
          final config = _generationConfig(request);
          configs.add(config);
          return config.containsKey('responseJsonSchema') ? _rejectedSchema() : AiFixtures.gemini();
        }),
      );

      // Act
      await client.parseExpense(_config, AiFixtures.request());

      // Assert
      expect(configs, hasLength(2));
      expect(configs.last.containsKey('responseSchema'), isTrue);
      expect(client.workingMode, GeminiOutputMode.openApiSchema);
    });

    test('lembra o formato que funcionou na chamada seguinte', () async {
      // Arrange
      final configs = <Map<String, Object?>>[];
      final client = GeminiClient(
        retryDelay: Duration.zero,
        client: MockClient((request) async {
          final config = _generationConfig(request);
          configs.add(config);
          return config.containsKey('responseJsonSchema') ? _rejectedSchema() : AiFixtures.gemini();
        }),
      );
      await client.parseExpense(_config, AiFixtures.request());

      // Act
      await client.parseExpense(_config, AiFixtures.request());

      // Assert
      expect(configs, hasLength(3));
      expect(configs.last.containsKey('responseSchema'), isTrue);
    });

    test('sem schema, aceita JSON entre cercas de markdown e ignora o raciocínio', () async {
      // Arrange
      late http.Request last;
      final client = GeminiClient(
        retryDelay: Duration.zero,
        client: MockClient((request) async {
          last = request;
          final config = _generationConfig(request);
          if (config.containsKey('responseJsonSchema') || config.containsKey('responseSchema')) {
            return _rejectedSchema();
          }
          return AiFixtures.geminiParts([
            {'text': 'pensando...', 'thought': true},
            {'text': '```json\n${jsonEncode(AiFixtures.answer)}\n```'},
          ]);
        }),
      );

      // Act
      final draft = await client.parseExpense(_config, AiFixtures.request());

      // Assert
      expect(draft.amountCents, 3200);
      expect(client.workingMode, GeminiOutputMode.plainJson);
      expect(
        jsonEncode(AiFixtures.bodyOf(last)['systemInstruction']),
        contains('exatamente as chaves'),
      );
    });
  });

  group('GeminiClient erros', () {
    final cases = <String, (int, String, String)>{
      'chave inválida': (
        400,
        '{"error":{"message":"API key not valid."}}',
        'Chave da API inválida',
      ),
      'modelo inexistente': (404, '{}', 'Modelo indisponível'),
      'limite de uso': (429, '{}', 'Limite de uso'),
      'servidor instável': (
        503,
        '{"error":{"code":503,"status":"UNAVAILABLE"}}',
        'A IA está instável',
      ),
      'pedido recusado': (
        400,
        '{"error":{"code":400,"status":"INVALID_ARGUMENT"}}',
        'A IA recusou o pedido',
      ),
    };

    for (final MapEntry(key: name, value: (status, body, message)) in cases.entries) {
      test('$name vira mensagem em português sem a chave', () async {
        // Arrange
        final client = GeminiClient(
          retryDelay: Duration.zero,
          client: MockClient((_) async => http.Response(body, status)),
        );

        // Act
        final error = await _errorFor(client);

        // Assert
        expect(error.userMessage, contains(message));
        expect(error.userMessage, isNot(contains(_key)));
        expect(error.toString(), isNot(contains(_key)));
      });
    }

    test('403 é erro de autenticação', () async {
      // Arrange
      final client = GeminiClient(client: MockClient((_) async => http.Response('{}', 403)));

      // Act
      final error = await _errorFor(client);

      // Assert
      expect(error.isAuthError, isTrue);
    });

    test('detalhe técnico traz status e mensagem da API', () async {
      // Arrange
      final client = GeminiClient(
        retryDelay: Duration.zero,
        client: MockClient(
          (_) async => http.Response(
            '{"error":{"code":503,"status":"UNAVAILABLE","message":"The model is overloaded."}}',
            503,
          ),
        ),
      );

      // Act
      final error = await _errorFor(client);

      // Assert
      expect(error.detail, 'HTTP 503 UNAVAILABLE: The model is overloaded.');
    });

    test('a chave nunca aparece no detalhe técnico', () async {
      // Arrange
      final client = GeminiClient(
        retryDelay: Duration.zero,
        client: MockClient(
          (_) async => http.Response('{"error":{"message":"falhou com a chave $_key"}}', 500),
        ),
      );

      // Act
      final error = await _errorFor(client);

      // Assert
      expect(error.detail, isNot(contains(_key)));
      expect(error.detail, contains('•••'));
    });

    test('créditos esgotados pedem outra chave sem repetir a chamada', () async {
      // Arrange
      var calls = 0;
      final client = GeminiClient(
        retryDelay: Duration.zero,
        client: MockClient((_) async {
          calls++;
          return http.Response(
            '{"error":{"code":402,"status":"RESOURCE_EXHAUSTED","message":"credits depleted"}}',
            402,
          );
        }),
      );

      // Act
      final error = await _errorFor(client);

      // Assert
      expect(calls, 1);
      expect(error.isBillingError, isTrue);
      expect(error.needsNewKey, isTrue);
      expect(error.userMessage, contains('créditos da sua conta da API acabaram'));
      expect(error.detail, startsWith('HTTP 402 RESOURCE_EXHAUSTED'));
    });
  });

  group('GeminiClient.testKey', () {
    test('lista os modelos com a chave só no header', () async {
      // Arrange
      late http.Request sent;
      final client = GeminiClient(
        client: MockClient((request) async {
          sent = request;
          return http.Response('{"models":[]}', 200);
        }),
      );
      final config = AiFixtures.config(AiProvider.gemini, model: '');

      // Act
      await client.testKey(config);

      // Assert
      expect(sent.method, 'GET');
      expect(sent.headers['x-goog-api-key'], _key);
      expect(sent.url.toString(), isNot(contains(_key)));
    });

    test('recusa chave sem créditos para o modelo escolhido', () async {
      // Arrange
      final client = GeminiClient(
        client: MockClient(
          (request) async => request.method == 'GET'
              ? http.Response('{"models":[]}', 200)
              : http.Response('{"error":{"code":402,"status":"RESOURCE_EXHAUSTED"}}', 402),
        ),
      );

      // Act
      final result = client.testKey(_config);

      // Assert
      await expectLater(
        result,
        throwsA(isA<AiException>().having((e) => e.isBillingError, 'isBillingError', isTrue)),
      );
    });

    test('aceita a chave mesmo com o modelo errado', () async {
      // Arrange
      final client = GeminiClient(
        client: MockClient(
          (request) async => request.method == 'GET'
              ? http.Response('{"models":[]}', 200)
              : http.Response('{"error":{"code":404}}', 404),
        ),
      );
      final config = AiFixtures.config(AiProvider.gemini, model: 'modelo-que-nao-existe');

      // Act
      final result = client.testKey(config);

      // Assert
      await expectLater(result, completes);
    });
  });
}
