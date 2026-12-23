import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/services/ai_exception.dart';
import 'package:clt/features/assistant/services/anthropic_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/ai_fixtures.dart';

const _key = AiFixtures.apiKey;
final _config = AiFixtures.config(AiProvider.anthropic, model: 'claude-opus-5-5');

AnthropicClient _recording(void Function(http.Request request) onRequest) => AnthropicClient(
  client: MockClient((request) async {
    onRequest(request);
    return AiFixtures.claude();
  }),
);

Future<AiException> _errorFor(int status, String type, String message) async {
  final client = AnthropicClient(
    client: MockClient((_) async => AiFixtures.claudeError(status, type, message)),
  );
  try {
    await client.parseExpense(_config, AiFixtures.request());
  } on AiException catch (error) {
    return error;
  }
  throw StateError('esperava AiException');
}

void main() {
  group('AnthropicClient.parseExpense', () {
    test('envia os headers da API com fallback no servidor', () async {
      // Arrange
      late http.Request sent;
      final client = _recording((request) => sent = request);

      // Act
      await client.parseExpense(_config, AiFixtures.request());

      // Assert
      expect(sent.url.toString(), 'https://api.anthropic.com/v1/messages');
      expect(sent.headers['x-api-key'], _key);
      expect(sent.headers['anthropic-version'], '2026-10-21');
      expect(sent.headers['anthropic-beta'], 'server-side-fallback-2026-07-01');
      expect(AiFixtures.bodyOf(sent)['fallbacks'], 'default');
    });

    test('pede saída estruturada com esforço baixo', () async {
      // Arrange
      late http.Request sent;
      final client = _recording((request) => sent = request);

      // Act
      await client.parseExpense(_config, AiFixtures.request(transcript: 'almocei 32 no pix'));

      // Assert
      final body = AiFixtures.bodyOf(sent);
      final output = body['output_config']! as Map<String, Object?>;
      final format = output['format']! as Map<String, Object?>;
      final schema = format['schema']! as Map<String, Object?>;
      expect(body.containsKey('thinking'), isFalse);
      expect(body.containsKey('temperature'), isFalse);
      expect(output['effort'], 'low');
      expect(format['type'], 'json_schema');
      expect(schema['additionalProperties'], false);
      expect(schema['required'], containsAll(['acao', 'tipo', 'valor_total', 'categoria']));
      expect(((body['messages']! as List).single as Map)['content'], 'almocei 32 no pix');
      expect(client.workingMode, AnthropicMode.structured);
    });

    test('modelo sem fallback no servidor não envia o parâmetro', () async {
      // Arrange
      late http.Request sent;
      final client = _recording((request) => sent = request);
      final config = AiFixtures.config(AiProvider.anthropic, model: 'claude-haiku-5-5');

      // Act
      await client.parseExpense(config, AiFixtures.request());

      // Assert
      expect(sent.headers.containsKey('anthropic-beta'), isFalse);
      expect(AiFixtures.bodyOf(sent).containsKey('fallbacks'), isFalse);
    });

    test('saída estruturada recusada: tenta com o formato na instrução', () async {
      // Arrange
      final bodies = <Map<String, Object?>>[];
      final client = AnthropicClient(
        client: MockClient((request) async {
          final body = AiFixtures.bodyOf(request);
          bodies.add(body);
          final hasFormat = (body['output_config'] as Map?)?.containsKey('format') ?? false;
          return hasFormat
              ? AiFixtures.claudeError(400, 'invalid_request_error', 'schema not supported')
              : AiFixtures.claude();
        }),
      );

      // Act
      final draft = await client.parseExpense(_config, AiFixtures.request());

      // Assert
      expect(draft.amountCents, 3200);
      expect(bodies, hasLength(2));
      expect(bodies.last['system'], contains('Formato da resposta'));
      expect(client.workingMode, AnthropicMode.plain);
    });

    test('recusa do filtro de segurança vira mensagem em português', () async {
      // Arrange
      final client = AnthropicClient(
        client: MockClient(
          (_) async => AiFixtures.json({
            'stop_reason': 'refusal',
            'stop_details': {'type': 'refusal', 'category': 'cyber'},
            'content': <Object>[],
          }),
        ),
      );

      // Act
      final result = client.parseExpense(_config, AiFixtures.request());

      // Assert
      await expectLater(
        result,
        throwsA(isA<AiException>().having((e) => e.userMessage, 'msg', contains('A IA recusou'))),
      );
    });

    test('sobrecarregada (529) repete uma vez', () async {
      // Arrange
      var calls = 0;
      final client = AnthropicClient(
        retryDelay: Duration.zero,
        client: MockClient((_) async {
          calls++;
          return calls == 1
              ? AiFixtures.claudeError(529, 'overloaded_error', 'Overloaded')
              : AiFixtures.claude();
        }),
      );

      // Act
      await client.parseExpense(_config, AiFixtures.request());

      // Assert
      expect(calls, 2);
    });
  });

  group('AnthropicClient erros', () {
    test('sem créditos pede outra chave e indica o Claude Console', () async {
      // Arrange
      const message = 'Your credit balance is too low';

      // Act
      final error = await _errorFor(400, 'invalid_request_error', message);

      // Assert
      expect(error.isBillingError, isTrue);
      expect(error.userMessage, contains('Claude Console'));
    });

    test('chave inválida pede outra chave e esconde a chave no detalhe', () async {
      // Arrange
      const message = 'invalid x-api-key $_key';

      // Act
      final error = await _errorFor(401, 'authentication_error', message);

      // Assert
      expect(error.isAuthError, isTrue);
      expect(error.detail, 'HTTP 401 authentication_error: invalid x-api-key •••');
    });
  });
}
