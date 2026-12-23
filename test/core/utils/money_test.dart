import 'package:clt/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money.parse', () {
    const validInputs = {
      '1.234,56': 123456,
      '45,9': 4590,
      'R\$ 12': 1200,
      '45.90': 4590,
      '1.234': 123400,
    };

    for (final MapEntry(key: input, value: cents) in validInputs.entries) {
      test('converte "$input" em $cents centavos', () {
        // Arrange
        final text = input;

        // Act
        final result = Money.parse(text);

        // Assert
        expect(result, cents);
      });
    }

    for (final input in ['', 'abc', '0']) {
      test('rejeita "$input"', () {
        // Arrange
        final text = input;

        // Act
        final result = Money.parse(text);

        // Assert
        expect(result, isNull);
      });
    }
  });

  group('Money.fromReais', () {
    test('converte reais em centavos', () {
      // Arrange
      const reais = 182.3;

      // Act
      final result = Money.fromReais(reais);

      // Assert
      expect(result, 18230);
    });

    test('rejeita valor ausente ou negativo', () {
      // Arrange
      const values = <double?>[null, -5];

      // Act
      final results = values.map(Money.fromReais);

      // Assert
      expect(results, everyElement(isNull));
    });
  });

  group('Money.splitInstallments', () {
    test('joga o resto da divisão na primeira parcela', () {
      // Arrange
      const totalCents = 10000;

      // Act
      final result = Money.splitInstallments(totalCents, 3);

      // Assert
      expect(result, (3333, 3334));
    });

    test('divide em partes iguais quando não sobra resto', () {
      // Arrange
      const totalCents = 60000;

      // Act
      final result = Money.splitInstallments(totalCents, 3);

      // Assert
      expect(result, (20000, 20000));
    });
  });

  group('Money.format', () {
    test('formata em reais no padrão brasileiro', () {
      // Arrange
      const cents = 123456;

      // Act
      final result = Money.format(cents).replaceAll('\u00A0', ' ');

      // Assert
      expect(result, 'R\$ 1.234,56');
    });
  });
}
