import 'package:clt/features/assistant/data/secure_api_key_repository.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/in_memory_secret_store.dart';

void main() {
  group('SecureApiKeyRepository', () {
    test('guarda uma chave por provedor, sem espaços', () async {
      // Arrange
      final repository = SecureApiKeyRepository(InMemorySecretStore());

      // Act
      await repository.save(AiProvider.openai, ' sk-1111 ');

      // Assert
      expect(await repository.read(AiProvider.openai), 'sk-1111');
      expect(await repository.read(AiProvider.gemini), isNull);
    });

    test('apagar remove só a chave do provedor', () async {
      // Arrange
      final repository = SecureApiKeyRepository(InMemorySecretStore());
      await repository.save(AiProvider.openai, 'sk-1111');
      await repository.save(AiProvider.gemini, 'AIza-2222');

      // Act
      await repository.delete(AiProvider.openai);

      // Assert
      expect(await repository.read(AiProvider.openai), isNull);
      expect(await repository.read(AiProvider.gemini), 'AIza-2222');
    });

    test('limpar apaga todas as chaves', () async {
      // Arrange
      final store = InMemorySecretStore();
      final repository = SecureApiKeyRepository(store);
      await repository.save(AiProvider.openai, 'sk-1111');
      await repository.save(AiProvider.anthropic, 'sk-ant-3333');

      // Act
      await repository.clear();

      // Assert
      expect(store.values, isEmpty);
    });
  });
}
