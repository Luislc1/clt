import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/services/ai_exception.dart';
import 'package:clt/features/assistant/services/openai_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/ai_fixtures.dart';

const _key = AiFixtures.apiKey;

void main() {
  group('OpenAiClient.parseExpense', () {
    test('usa Bearer no endereço configurado', () async {
      // Arrange
      late http.Request sent;
      final client = OpenAiClient(
        client: MockClient((request) async {
          sent = request;
          return AiFixtures.openAi();
        }),
      );
      final config = AiFixtures.config(AiProvider.openai, baseUrl: 'https://openrouter.ai/api/v1/');

      // Act
      await client.parseExpense(config, AiFixtures.request());

      // Assert
      expect(sent.url.toString(), 'https://openrouter.ai/api/v1/chat/completions');
      expect(sent.headers['Authorization'], 'Bearer $_key');
      expect(sent.url.toString(), isNot(contains(_key)));
    });

    test('pede modo JSON e põe o formato da resposta na instrução', () async {
      // Arrange
      late http.Request sent;
      final client = OpenAiClient(
        client: MockClient((request) async {
          sent = request;
          return AiFixtures.openAi();
        }),
      );
      final config = AiFixtures.config(AiProvider.openai, model: 'gpt-6-luna');

      // Act
      await client.parseExpense(config, AiFixtures.request(transcript: 'almocei 32 no pix'));

      // Assert
      final body = AiFixtures.bodyOf(sent);
      final messages = body['messages']! as List<Object?>;
      expect(body['model'], 'gpt-6-luna');
      expect(body['response_format'], {'type': 'json_object'});
      expect(body.containsKey('temperature'), isFalse);
      expect((messages.first! as Map)['content'], contains('Formato da resposta'));
      expect((messages.last! as Map)['content'], 'almocei 32 no pix');
    });

    test('devolve o rascunho interpretado', () async {
      // Arrange
      final client = OpenAiClient(client: MockClient((_) async => AiFixtures.openAi()));

      // Act
      final draft = await client.parseExpense(
        AiFixtures.config(AiProvider.openai),
        AiFixtures.request(),
      );

      // Assert
      expect(draft.amountCents, 3200);
      expect(draft.categorySlug, 'mercado');
    });

    test('sem suporte a modo JSON, repete sem response_format e lembra', () async {
      // Arrange
      final sentFormat = <bool>[];
      final client = OpenAiClient(
        client: MockClient((request) async {
          final hasFormat = AiFixtures.bodyOf(request).containsKey('response_format');
          sentFormat.add(hasFormat);
          return hasFormat
              ? AiFixtures.json({
                  'error': {'message': 'response_format is not supported'},
                }, 400)
              : AiFixtures.openAi();
        }),
      );
      final config = AiFixtures.config(
        AiProvider.openai,
        model: 'llama',
        baseUrl: 'http://192.168.0.10:11434/v1',
      );
      await client.parseExpense(config, AiFixtures.request());

      // Act
      await client.parseExpense(config, AiFixtures.request());

      // Assert
      expect(sentFormat, [true, false, false]);
    });

    test('créditos esgotados pedem outra chave e escondem a chave', () async {
      // Arrange
      final client = OpenAiClient(
        client: MockClient(
          (_) async => AiFixtures.json({
            'error': {
              'message': 'You exceeded your current quota ($_key)',
              'type': 'insufficient_quota',
              'code': 'insufficient_quota',
            },
          }, 429),
        ),
      );

      // Act
      final result = client.parseExpense(
        AiFixtures.config(AiProvider.openai),
        AiFixtures.request(),
      );

      // Assert
      await expectLater(
        result,
        throwsA(
          isA<AiException>()
              .having((e) => e.isBillingError, 'isBillingError', isTrue)
              .having((e) => e.userMessage, 'userMessage', contains('OpenAI'))
              .having((e) => e.detail, 'detail', startsWith('HTTP 429 insufficient_quota'))
              .having((e) => e.detail, 'detail', isNot(contains(_key))),
        ),
      );
    });
  });

  group('OpenAiClient.testKey', () {
    test('lista os modelos do endereço padrão', () async {
      // Arrange
      late http.Request sent;
      final client = OpenAiClient(
        client: MockClient((request) async {
          sent = request;
          return AiFixtures.json({'data': <Object>[]});
        }),
      );
      final config = AiFixtures.config(AiProvider.openai, model: '');

      // Act
      await client.testKey(config);

      // Assert
      expect(sent.method, 'GET');
      expect(sent.url.toString(), 'https://api.openai.com/v1/models');
    });
  });
}
