import 'package:clt/features/home/models/expense_comparison.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ExpenseComparison.between', () {
    test('gastar menos que no mês anterior mostra a queda', () {
      // Arrange
      const previous = 200000;

      // Act
      final comparison = ExpenseComparison.between(
        previousCents: previous,
        currentCents: 150000,
        previousTracked: true,
      );

      // Assert
      expect(comparison?.percent, 25);
      expect(comparison?.less, isTrue);
    });

    test('gastar mais que no mês anterior mostra o aumento', () {
      // Arrange
      const previous = 100000;

      // Act
      final comparison = ExpenseComparison.between(
        previousCents: previous,
        currentCents: 150000,
        previousTracked: true,
      );

      // Assert
      expect(comparison?.percent, 50);
      expect(comparison?.less, isFalse);
    });

    final withoutComparison = {
      'mês anterior sem gastos': (0, 150000, true),
      'mês atual sem gastos': (100000, 0, true),
      'mesmo valor': (100000, 100000, true),
      'mês anterior não acompanhado': (100000, 150000, false),
    };

    for (final MapEntry(key: name, value: (previous, current, tracked))
        in withoutComparison.entries) {
      test('$name não gera comparação', () {
        // Arrange
        final previousCents = previous;

        // Act
        final comparison = ExpenseComparison.between(
          previousCents: previousCents,
          currentCents: current,
          previousTracked: tracked,
        );

        // Assert
        expect(comparison, isNull);
      });
    }
  });
}
