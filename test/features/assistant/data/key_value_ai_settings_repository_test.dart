import 'package:clt/features/assistant/data/key_value_ai_settings_repository.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/in_memory_key_value_store.dart';

void main() {
  group('KeyValueAiSettingsRepository', () {
    test('sem nada salvo usa o Gemini e o modelo padrão de cada provedor', () async {
      // Arrange
      final repository = KeyValueAiSettingsRepository(InMemoryKeyValueStore());

      // Act
      final provider = await repository.provider();
      final models = [for (final p in AiProvider.values) await repository.model(p)];

      // Assert
      expect(provider, AiProvider.gemini);
      expect(models, [for (final p in AiProvider.values) p.defaultModel]);
    });

    test('o modelo é guardado por provedor', () async {
      // Arrange
      final repository = KeyValueAiSettingsRepository(InMemoryKeyValueStore());

      // Act
      await repository.setModel(AiProvider.anthropic, ' claude-haiku-5-5 ');

      // Assert
      expect(await repository.model(AiProvider.anthropic), 'claude-haiku-5-5');
      expect(await repository.model(AiProvider.gemini), AiProvider.gemini.defaultModel);
    });

    test('endereço igual ao oficial não é gravado', () async {
      // Arrange
      final store = InMemoryKeyValueStore({
        KeyValueAiSettingsRepository.baseUrlKey: 'https://api.groq.com/openai/v1',
      });
      final repository = KeyValueAiSettingsRepository(store);

      // Act
      await repository.setOpenAiBaseUrl(AiProvider.openAiBaseUrl);

      // Assert
      expect(store.values, isEmpty);
      expect(await repository.openAiBaseUrl(), AiProvider.openAiBaseUrl);
    });
  });
}
