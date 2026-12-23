import 'package:clt/features/assistant/controllers/prompt_controller.dart';
import 'package:clt/features/assistant/data/key_value_prompt_repository.dart';
import 'package:clt/features/assistant/services/expense_prompt.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/in_memory_key_value_store.dart';

void main() {
  group('PromptController', () {
    test('carrega os textos salvos', () async {
      // Arrange
      final store = InMemoryKeyValueStore({KeyValuePromptRepository.inputKey: 'Frase: {frase}'});
      final controller = PromptController(KeyValuePromptRepository(store));

      // Act
      await controller.load();

      // Assert
      expect(controller.prompts.input, 'Frase: {frase}');
    });

    test('salvar atualiza os textos e avisa a tela', () async {
      // Arrange
      final controller = PromptController(KeyValuePromptRepository(InMemoryKeyValueStore()));
      var notified = 0;
      controller.addListener(() => notified++);

      // Act
      await controller.save(
        system: 'Você é meu contador.',
        input: ExpensePrompt.defaultInputTemplate,
        output: ExpensePrompt.defaultOutputTemplate,
      );

      // Assert
      expect(controller.prompts.system, 'Você é meu contador.');
      expect(controller.prompts.input, isNull);
      expect(notified, greaterThan(0));
    });
  });
}
