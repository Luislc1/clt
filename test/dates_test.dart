import 'package:clt/core/utils/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  test('ISO ida e volta', () {
    expect(Dates.toIso(DateTime(2026, 2, 5)), '2026-02-05');
    expect(Dates.tryParseIso('2026-02-05'), DateTime(2026, 2, 5));
    expect(Dates.tryParseIso('05/02/2026'), isNull);
    expect(Dates.tryParseIso(null), isNull);
  });

  test('mês de referência', () {
    expect(Dates.refMonth(DateTime(2026, 3, 31)), '2026-03');
  });

  test('dia de cobrança limitado ao fim do mês', () {
    expect(Dates.billingDate(2027, 2, 31), DateTime(2027, 2, 28));
    expect(Dates.billingDate(2028, 2, 31), DateTime(2028, 2, 29));
    expect(Dates.billingDate(2026, 4, 31), DateTime(2026, 4, 30));
  });

  test('addMonths atravessa o ano', () {
    expect(Dates.addMonths(DateTime(2026, 12, 15), 1), DateTime(2027, 1, 1));
    expect(Dates.addMonths(DateTime(2026, 1, 15), -1), DateTime(2025, 12, 1));
  });

  test('formatos em pt-BR', () {
    expect(Dates.toBr(DateTime(2026, 12, 21)), '21/12/2026');
    expect(Dates.monthLabel(DateTime(2026, 12, 1)), 'Dezembro 2026');
  });

  test('cabeçalho do dia', () {
    final today = DateTime(2026, 12, 21);
    expect(Dates.dayHeader(today, today: today), 'Hoje');
    expect(Dates.dayHeader(DateTime(2026, 12, 20), today: today), 'Ontem');
    expect(Dates.dayHeader(DateTime(2026, 12, 18), today: today), 'Sexta-feira, 18 de dezembro');
  });

  test('data curta do card: hoje, ontem, amanhã e virada de mês', () {
    final today = DateTime(2026, 12, 1);
    expect(Dates.shortDay(today, today: today), 'Hoje');
    expect(Dates.shortDay(DateTime(2026, 11, 30), today: today), 'Ontem');
    expect(Dates.shortDay(DateTime(2026, 12, 2), today: today), 'Amanhã');
    expect(Dates.shortDay(DateTime(2026, 11, 18), today: today), '18/11/2026');
  });
}
