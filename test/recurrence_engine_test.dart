import 'package:flutter_test/flutter_test.dart';
import 'package:clt/models/enums.dart';
import 'package:clt/models/recurrence.dart';
import 'package:clt/services/recurrence_engine.dart';

Recurrence _r({
  RecurrenceKind kind = RecurrenceKind.subscription,
  required DateTime start,
  required int day,
  int amount = 5590,
  int? first,
  int? total,
  DateTime? end,
}) => Recurrence(
  id: 1,
  kind: kind,
  description: 'Teste',
  amountCents: amount,
  firstAmountCents: first,
  categoryId: 1,
  channel: Channel.online,
  billingDay: day,
  startDate: start,
  totalInstallments: total,
  endDate: end,
);

void main() {
  const engine = RecurrenceEngine();

  test('assinatura lança um por mês até hoje', () {
    final occ = engine.dueOccurrences(
      _r(start: DateTime(2026, 10, 12), day: 12),
      DateTime(2026, 12, 21),
    );
    expect(occ.map((o) => o.refMonth), ['2026-10', '2026-11', '2026-12']);
  });

  test('não lança o mês atual antes do dia da cobrança', () {
    final occ = engine.dueOccurrences(
      _r(start: DateTime(2026, 11, 25), day: 25),
      DateTime(2026, 12, 21),
    );
    expect(occ.map((o) => o.refMonth), ['2026-11']);
  });

  test('dia 31 vira o último dia em fevereiro', () {
    final occ = engine.dueOccurrences(
      _r(start: DateTime(2027, 1, 31), day: 31),
      DateTime(2027, 3, 31),
    );
    expect(occ.map((o) => o.date.day), [31, 28, 31]);
  });

  test('parcelado para na última parcela e soma o total', () {
    final occ = engine.dueOccurrences(
      _r(
        kind: RecurrenceKind.installment,
        start: DateTime(2026, 9, 10),
        day: 10,
        amount: 3333,
        first: 3334,
        total: 3,
      ),
      DateTime(2027, 2, 1),
    );
    expect(occ.length, 3);
    expect(occ.map((o) => o.installmentNumber), [1, 2, 3]);
    expect(occ.fold<int>(0, (s, o) => s + o.amountCents), 10000);
  });

  test('dia de cobrança antes da data inicial começa no mês seguinte', () {
    final occ = engine.dueOccurrences(
      _r(kind: RecurrenceKind.installment, start: DateTime(2026, 12, 20), day: 5, total: 2),
      DateTime(2027, 3, 1),
    );
    expect(occ.map((o) => o.refMonth), ['2027-01', '2027-02']);
    expect(occ.first.installmentNumber, 1);
  });

  test('cancelada não lança depois do fim', () {
    final occ = engine.dueOccurrences(
      _r(start: DateTime(2026, 9, 1), day: 1, end: DateTime(2026, 10, 15)),
      DateTime(2026, 12, 21),
    );
    expect(occ.map((o) => o.refMonth), ['2026-09', '2026-10']);
  });

  test('cancelada no meio do mês ainda lança a cobrança daquele mês', () {
    // Cancelar grava end_date = último dia do mês: a cobrança do dia 25 ainda entra.
    final occ = engine.dueOccurrences(
      _r(start: DateTime(2026, 10, 25), day: 25, end: DateTime(2026, 12, 31)),
      DateTime(2027, 2, 1),
    );
    expect(occ.map((o) => o.refMonth), ['2026-10', '2026-11', '2026-12']);
  });

  test('tênis de 600 em 3x gera 3 lançamentos que somam 600', () {
    final occ = engine.dueOccurrences(
      _r(
        kind: RecurrenceKind.installment,
        start: DateTime(2026, 12, 21),
        day: 21,
        amount: 20000,
        total: 3,
      ),
      DateTime(2027, 6, 1),
    );
    expect(occ.length, 3);
    expect(occ.fold<int>(0, (s, o) => s + o.amountCents), 60000);
  });

  group('firstChargeMonth', () {
    test('mesmo mês quando o dia ainda não passou', () {
      final r = _r(start: DateTime(2026, 12, 3), day: 10);
      expect(engine.firstChargeMonth(r), DateTime(2026, 12, 1));
    });
    test('mês seguinte quando o dia já passou', () {
      final r = _r(start: DateTime(2026, 12, 20), day: 5);
      expect(engine.firstChargeMonth(r), DateTime(2027, 1, 1));
    });
    test('trocar o dia com start ancorado não renumera parcelas', () {
      final original = _r(
        kind: RecurrenceKind.installment,
        start: DateTime(2026, 12, 20),
        day: 20,
        total: 3,
      );
      final anchored = _r(
        kind: RecurrenceKind.installment,
        start: engine.firstChargeMonth(original),
        day: 5,
        total: 3,
      );
      final occ = engine.dueOccurrences(anchored, DateTime(2027, 6, 1));
      expect(occ.map((o) => o.refMonth), ['2026-12', '2027-01', '2027-02']);
      expect(occ.map((o) => o.installmentNumber), [1, 2, 3]);
    });
  });
}
