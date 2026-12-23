import 'package:clt/features/assistant/models/ai_config.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/models/expense_request.dart';
import 'package:clt/features/assistant/services/ai_client.dart';
import 'package:clt/features/assistant/services/ai_service.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/ai_fixtures.dart';

class _StubClient implements AiClient {
  _StubClient(this.provider);

  @override
  final AiProvider provider;

  final testedKeys = <AiConfig>[];

  @override
  Future<void> testKey(AiConfig config) async => testedKeys.add(config);

  @override
  Future<EntryDraft> parseExpense(AiConfig config, ExpenseRequest request) async =>
      EntryDraft(description: provider.id, transcript: request.transcript);
}

void main() {
  group('AiService', () {
    test('interpreta com o cliente do provedor escolhido', () async {
      // Arrange
      final service = AiService([_StubClient(AiProvider.gemini), _StubClient(AiProvider.openai)]);

      // Act
      final draft = await service.parseExpense(
        AiFixtures.config(AiProvider.openai),
        AiFixtures.request(),
      );

      // Assert
      expect(draft.description, 'openai');
    });

    test('testa a chave no cliente do provedor escolhido', () async {
      // Arrange
      final anthropic = _StubClient(AiProvider.anthropic);
      final service = AiService([_StubClient(AiProvider.gemini), anthropic]);
      final config = AiFixtures.config(AiProvider.anthropic);

      // Act
      await service.testKey(config);

      // Assert
      expect(anthropic.testedKeys, [config]);
    });

    test('provedor sem cliente registrado é um erro de configuração', () {
      // Arrange
      final service = AiService([_StubClient(AiProvider.gemini)]);

      // Act
      Future<void> call() => service.testKey(AiFixtures.config(AiProvider.anthropic));

      // Assert
      expect(call, throwsStateError);
    });
  });

  group('AiProvider', () {
    test('identificador desconhecido volta para o Gemini', () {
      // Arrange
      const id = 'desconhecido';

      // Act
      final provider = AiProvider.fromId(id);

      // Assert
      expect(provider, AiProvider.gemini);
    });

    test('só o OpenAI usa endereço configurável', () {
      // Arrange
      const providers = AiProvider.values;

      // Act
      final withBaseUrl = providers.where((p) => p.usesBaseUrl);

      // Assert
      expect(withBaseUrl, [AiProvider.openai]);
    });
  });
}
