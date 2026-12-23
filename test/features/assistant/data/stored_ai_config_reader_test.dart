import 'package:clt/features/assistant/data/key_value_ai_settings_repository.dart';
import 'package:clt/features/assistant/data/key_value_prompt_repository.dart';
import 'package:clt/features/assistant/data/secure_api_key_repository.dart';
import 'package:clt/features/assistant/data/stored_ai_config_reader.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/in_memory_key_value_store.dart';
import '../../../support/fakes/in_memory_secret_store.dart';

void main() {
  late KeyValueAiSettingsRepository settings;
  late SecureApiKeyRepository keys;
  late KeyValuePromptRepository prompts;
  late StoredAiConfigReader reader;

  setUp(() {
    final store = InMemoryKeyValueStore();
    settings = KeyValueAiSettingsRepository(store);
    keys = SecureApiKeyRepository(InMemorySecretStore());
    prompts = KeyValuePromptRepository(store);
    reader = StoredAiConfigReader(settings, keys, prompts);
  });

  group('StoredAiConfigReader', () {
    test('sem chave do provedor escolhido não há configuração', () async {
      // Arrange
      await keys.save(AiProvider.openai, 'sk-1111');

      // Act
      final config = await reader.read();

      // Assert
      expect(config, isNull);
    });

    test('monta a configuração do provedor escolhido', () async {
      // Arrange
      await settings.setProvider(AiProvider.anthropic);
      await settings.setModel(AiProvider.anthropic, 'claude-haiku-5-5');
      await keys.save(AiProvider.anthropic, 'sk-ant-3333');
      await prompts.setPrompts(input: 'Frase: {frase}');

      // Act
      final config = await reader.read();

      // Assert
      expect(config!.provider, AiProvider.anthropic);
      expect(config.apiKey, 'sk-ant-3333');
      expect(config.model, 'claude-haiku-5-5');
      expect(config.baseUrl, isNull);
      expect(config.prompts.input, 'Frase: {frase}');
    });

    test('só o OpenAI leva o endereço configurado', () async {
      // Arrange
      await settings.setProvider(AiProvider.openai);
      await settings.setOpenAiBaseUrl('https://api.groq.com/openai/v1');
      await keys.save(AiProvider.openai, 'gsk-1111');

      // Act
      final config = await reader.read();

      // Assert
      expect(config!.baseUrl, 'https://api.groq.com/openai/v1');
    });

    test('a descrição da configuração nunca mostra a chave', () async {
      // Arrange
      await keys.save(AiProvider.gemini, 'AIza-segredo-9999');

      // Act
      final text = (await reader.read()).toString();

      // Assert
      expect(text, isNot(contains('AIza-segredo-9999')));
    });
  });
}
