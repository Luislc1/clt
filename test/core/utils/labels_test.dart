import 'package:clt/core/utils/labels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('monthsLabel', () {
    final cases = {
      0.0: '0 meses',
      1.0: '1 mês',
      1.56: '1,5 mês',
      2.0: '2 meses',
      3.99: '3,9 meses',
    };

    for (final MapEntry(key: months, value: expected) in cases.entries) {
      test('$months vira "$expected"', () {
        // Arrange
        final value = months;

        // Act
        final label = monthsLabel(value);

        // Assert
        expect(label, expected);
      });
    }
  });

  group('greetingFor', () {
    final cases = {
      5: 'Bom dia',
      11: 'Bom dia',
      12: 'Boa tarde',
      17: 'Boa tarde',
      18: 'Boa noite',
      2: 'Boa noite',
    };

    for (final MapEntry(key: hour, value: expected) in cases.entries) {
      test('às $hour h diz "$expected"', () {
        // Arrange
        final now = DateTime(2026, 12, 22, hour);

        // Act
        final greeting = greetingFor(now);

        // Assert
        expect(greeting, expected);
      });
    }
  });
}
