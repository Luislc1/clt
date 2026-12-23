import 'package:clt/core/utils/dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Dates ISO', () {
    test('converte data em texto ISO', () {
      // Arrange
      final date = DateTime(2026, 2, 5);

      // Act
      final result = Dates.toIso(date);

      // Assert
      expect(result, '2026-02-05');
    });

    test('lê texto ISO de volta em data', () {
      // Arrange
      const text = '2026-02-05';

      // Act
      final result = Dates.tryParseIso(text);

      // Assert
      expect(result, DateTime(2026, 2, 5));
    });

    test('devolve nulo para texto fora do padrão ISO', () {
      // Arrange
      const inputs = <String?>['05/02/2026', null];

      // Act
      final results = inputs.map(Dates.tryParseIso);

      // Assert
      expect(results, everyElement(isNull));
    });
  });

  group('Dates.refMonth', () {
    test('usa ano e mês da data', () {
      // Arrange
      final date = DateTime(2026, 3, 31);

      // Act
      final result = Dates.refMonth(date);

      // Assert
      expect(result, '2026-03');
    });
  });

  group('Dates.billingDate', () {
    final cases = {
      (2027, 2, 31): DateTime(2027, 2, 28),
      (2028, 2, 31): DateTime(2028, 2, 29),
      (2026, 4, 31): DateTime(2026, 4, 30),
    };

    for (final MapEntry(key: (year, month, day), value: expected) in cases.entries) {
      test('dia $day em $month/$year vira o último dia do mês', () {
        // Arrange
        final billingDay = day;

        // Act
        final result = Dates.billingDate(year, month, billingDay);

        // Assert
        expect(result, expected);
      });
    }
  });

  group('Dates.addMonths', () {
    test('avança para o ano seguinte', () {
      // Arrange
      final december = DateTime(2026, 12, 15);

      // Act
      final result = Dates.addMonths(december, 1);

      // Assert
      expect(result, DateTime(2027, 1, 1));
    });

    test('volta para o ano anterior', () {
      // Arrange
      final january = DateTime(2026, 1, 15);

      // Act
      final result = Dates.addMonths(january, -1);

      // Assert
      expect(result, DateTime(2025, 12, 1));
    });
  });

  group('formatos em pt-BR', () {
    test('formata data curta', () {
      // Arrange
      final date = DateTime(2026, 12, 21);

      // Act
      final result = Dates.toBr(date);

      // Assert
      expect(result, '21/12/2026');
    });

    test('formata o nome do mês', () {
      // Arrange
      final month = DateTime(2026, 12, 1);

      // Act
      final result = Dates.monthLabel(month);

      // Assert
      expect(result, 'Dezembro 2026');
    });
  });

  group('Dates.dayHeader', () {
    final today = DateTime(2026, 12, 21);
    final cases = {
      today: 'Hoje',
      DateTime(2026, 12, 20): 'Ontem',
      DateTime(2026, 12, 18): 'Sexta-feira, 18 de dezembro',
    };

    for (final MapEntry(key: date, value: expected) in cases.entries) {
      test('mostra "$expected"', () {
        // Arrange
        final day = date;

        // Act
        final result = Dates.dayHeader(day, today: today);

        // Assert
        expect(result, expected);
      });
    }
  });

  group('Dates.shortDay', () {
    final today = DateTime(2026, 12, 1);
    final cases = {
      today: 'Hoje',
      DateTime(2026, 11, 30): 'Ontem',
      DateTime(2026, 12, 2): 'Amanhã',
      DateTime(2026, 11, 18): '18/11/2026',
    };

    for (final MapEntry(key: date, value: expected) in cases.entries) {
      test('mostra "$expected" mesmo na virada do mês', () {
        // Arrange
        final day = date;

        // Act
        final result = Dates.shortDay(day, today: today);

        // Assert
        expect(result, expected);
      });
    }
  });
}
