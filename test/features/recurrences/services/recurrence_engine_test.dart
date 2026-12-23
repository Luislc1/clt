import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:clt/features/recurrences/services/recurrence_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_data.dart';

void main() {
  const engine = RecurrenceEngine();

  group('RecurrenceEngine.dueOccurrences', () {
    test('assinatura gera uma cobrança por mês até hoje', () {
      // Arrange
      final subscription = TestData.recurrence(startDate: DateTime(2026, 10, 12), billingDay: 12);

      // Act
      final occurrences = engine.dueOccurrences(subscription, DateTime(2026, 12, 21));

      // Assert
      expect(occurrences.map((o) => o.refMonth), ['2026-10', '2026-11', '2026-12']);
    });

    test('não cobra o mês atual antes do dia da cobrança', () {
      // Arrange
      final subscription = TestData.recurrence(startDate: DateTime(2026, 11, 25), billingDay: 25);

      // Act
      final occurrences = engine.dueOccurrences(subscription, DateTime(2026, 12, 21));

      // Assert
      expect(occurrences.map((o) => o.refMonth), ['2026-11']);
    });

    test('dia 31 vira o último dia de fevereiro', () {
      // Arrange
      final subscription = TestData.recurrence(startDate: DateTime(2027, 1, 31), billingDay: 31);

      // Act
      final occurrences = engine.dueOccurrences(subscription, DateTime(2027, 3, 31));

      // Assert
      expect(occurrences.map((o) => o.date.day), [31, 28, 31]);
    });

    test('parcelado para na última parcela e soma o total', () {
      // Arrange
      final installment = TestData.recurrence(
        kind: RecurrenceKind.installment,
        startDate: DateTime(2026, 9, 10),
        billingDay: 10,
        amountCents: 3333,
        firstAmountCents: 3334,
        totalInstallments: 3,
      );

      // Act
      final occurrences = engine.dueOccurrences(installment, DateTime(2027, 2, 1));

      // Assert
      expect(occurrences.map((o) => o.installmentNumber), [1, 2, 3]);
      expect(occurrences.fold<int>(0, (sum, o) => sum + o.amountCents), 10000);
    });

    test('dia de cobrança anterior à data inicial começa no mês seguinte', () {
      // Arrange
      final installment = TestData.recurrence(
        kind: RecurrenceKind.installment,
        startDate: DateTime(2026, 12, 20),
        billingDay: 5,
        totalInstallments: 2,
      );

      // Act
      final occurrences = engine.dueOccurrences(installment, DateTime(2027, 3, 1));

      // Assert
      expect(occurrences.map((o) => o.refMonth), ['2027-01', '2027-02']);
      expect(occurrences.first.installmentNumber, 1);
    });

    test('cancelada não cobra depois do fim', () {
      // Arrange
      final cancelled = TestData.recurrence(
        startDate: DateTime(2026, 9, 1),
        billingDay: 1,
        endDate: DateTime(2026, 10, 15),
      );

      // Act
      final occurrences = engine.dueOccurrences(cancelled, DateTime(2026, 12, 21));

      // Assert
      expect(occurrences.map((o) => o.refMonth), ['2026-09', '2026-10']);
    });

    test('cancelada no meio do mês ainda cobra aquele mês', () {
      // Arrange
      final cancelled = TestData.recurrence(
        startDate: DateTime(2026, 10, 25),
        billingDay: 25,
        endDate: DateTime(2026, 12, 31),
      );

      // Act
      final occurrences = engine.dueOccurrences(cancelled, DateTime(2027, 2, 1));

      // Assert
      expect(occurrences.map((o) => o.refMonth), ['2026-10', '2026-11', '2026-12']);
    });

    test('tênis de 600 em 3x gera três cobranças que somam 600', () {
      // Arrange
      final installment = TestData.recurrence(
        kind: RecurrenceKind.installment,
        startDate: DateTime(2026, 12, 21),
        billingDay: 21,
        amountCents: 20000,
        totalInstallments: 3,
      );

      // Act
      final occurrences = engine.dueOccurrences(installment, DateTime(2027, 6, 1));

      // Assert
      expect(occurrences, hasLength(3));
      expect(occurrences.fold<int>(0, (sum, o) => sum + o.amountCents), 60000);
    });
  });

  group('RecurrenceEngine.firstChargeMonth', () {
    test('é o mesmo mês quando o dia ainda não passou', () {
      // Arrange
      final subscription = TestData.recurrence(startDate: DateTime(2026, 12, 3), billingDay: 10);

      // Act
      final month = engine.firstChargeMonth(subscription);

      // Assert
      expect(month, DateTime(2026, 12, 1));
    });

    test('é o mês seguinte quando o dia já passou', () {
      // Arrange
      final subscription = TestData.recurrence(startDate: DateTime(2026, 12, 20), billingDay: 5);

      // Act
      final month = engine.firstChargeMonth(subscription);

      // Assert
      expect(month, DateTime(2027, 1, 1));
    });

    test('trocar o dia com o início ancorado não renumera as parcelas', () {
      // Arrange
      final original = TestData.recurrence(
        kind: RecurrenceKind.installment,
        startDate: DateTime(2026, 12, 20),
        billingDay: 20,
        totalInstallments: 3,
      );
      final anchored = TestData.recurrence(
        kind: RecurrenceKind.installment,
        startDate: engine.firstChargeMonth(original),
        billingDay: 5,
        totalInstallments: 3,
      );

      // Act
      final occurrences = engine.dueOccurrences(anchored, DateTime(2027, 6, 1));

      // Assert
      expect(occurrences.map((o) => o.refMonth), ['2026-12', '2027-01', '2027-02']);
      expect(occurrences.map((o) => o.installmentNumber), [1, 2, 3]);
    });
  });
}
