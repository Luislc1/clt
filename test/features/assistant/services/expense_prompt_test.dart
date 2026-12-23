import 'package:clt/features/assistant/services/expense_prompt.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/ai_fixtures.dart';
import '../../../support/test_data.dart';

void main() {
  group('ExpensePrompt.render', () {
    test('troca os marcadores conhecidos e mantém os desconhecidos', () {
      // Arrange
      const template = 'Hoje {hoje}, {nada}';

      // Act
      final text = ExpensePrompt.render(template, {'hoje': '2026-12-21'});

      // Assert
      expect(text, 'Hoje 2026-12-21, {nada}');
    });
  });

  group('ExpensePrompt.systemInstruction', () {
    test('traz a data, o dia da semana e as categorias', () {
      // Arrange
      final today = AiFixtures.today;

      // Act
      final text = ExpensePrompt.systemInstruction(today: today, categories: TestData.categories);

      // Assert
      expect(text, contains('Hoje é 2026-12-21 (segunda-feira)'));
      expect(text, contains('- mercado: Mercado (despesa)'));
      expect(text, contains('- salario: Salário (receita)'));
    });

    test('sem custos fixos mostra "(nenhum)" e não sobra marcador', () {
      // Arrange
      final today = AiFixtures.today;

      // Act
      final text = ExpensePrompt.systemInstruction(today: today, categories: TestData.categories);

      // Assert
      expect(text, contains('(nenhum)'));
      expect(text, isNot(contains('{')));
    });
  });
}
