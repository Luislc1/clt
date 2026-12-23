import 'package:clt/features/assistant/data/key_value_prompt_repository.dart';
import 'package:clt/features/assistant/services/expense_prompt.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/in_memory_key_value_store.dart';

void main() {
  group('KeyValuePromptRepository', () {
    test('textos iguais ao padrão continuam padrão e não são gravados', () async {
      // Arrange
      final store = InMemoryKeyValueStore();
      final repository = KeyValuePromptRepository(store);

      // Act
      await repository.setPrompts(
        system: ExpensePrompt.defaultSystemTemplate,
        input: ' ${ExpensePrompt.defaultInputTemplate} ',
        output: ExpensePrompt.defaultOutputTemplate,
      );

      // Assert
      expect(store.values, isEmpty);
      expect((await repository.prompts()).isDefault, isTrue);
    });

    test('texto novo vira personalizado só naquele campo', () async {
      // Arrange
      final repository = KeyValuePromptRepository(InMemoryKeyValueStore());

      // Act
      await repository.setPrompts(
        system: ExpensePrompt.defaultSystemTemplate,
        input: 'Frase: {frase}',
        output: ExpensePrompt.defaultOutputTemplate,
      );

      // Assert
      final prompts = await repository.prompts();
      expect(prompts.input, 'Frase: {frase}');
      expect(prompts.system, isNull);
      expect(prompts.output, isNull);
    });

    test('campo apagado volta ao padrão', () async {
      // Arrange
      final store = InMemoryKeyValueStore({KeyValuePromptRepository.inputKey: 'Frase: {frase}'});
      final repository = KeyValuePromptRepository(store);

      // Act
      await repository.setPrompts(input: '   ');

      // Assert
      expect(store.values, isNot(contains(KeyValuePromptRepository.inputKey)));
    });
  });
}
