import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:clt/core/utils/money.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('Money.parse', () {
    test('formato brasileiro', () {
      expect(Money.parse('1.234,56'), 123456);
      expect(Money.parse('45,9'), 4590);
      expect(Money.parse('R\$ 12'), 1200);
    });
    test('ponto como decimal', () {
      expect(Money.parse('45.90'), 4590);
      expect(Money.parse('1.234'), 123400); // 3 casas = milhar
    });
    test('inválidos', () {
      expect(Money.parse(''), isNull);
      expect(Money.parse('abc'), isNull);
      expect(Money.parse('0'), isNull);
    });
  });

  test('fromReais', () {
    expect(Money.fromReais(182.3), 18230);
    expect(Money.fromReais(null), isNull);
    expect(Money.fromReais(-5), isNull);
  });

  test('splitInstallments joga o resto na 1ª parcela', () {
    expect(Money.splitInstallments(10000, 3), (3333, 3334));
    expect(Money.splitInstallments(60000, 3), (20000, 20000));
  });

  test('format', () {
    expect(Money.format(123456).replaceAll('\u00A0', ' '), 'R\$ 1.234,56');
  });
}
