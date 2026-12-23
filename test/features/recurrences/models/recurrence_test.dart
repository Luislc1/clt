import 'package:clt/features/recurrences/models/recurrence.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_data.dart';

void main() {
  group('Recurrence', () {
    test('o total do parcelado soma a primeira parcela e as demais', () {
      // Arrange
      final installment = TestData.recurrence(
        kind: RecurrenceKind.installment,
        amountCents: 3333,
        firstAmountCents: 3334,
        totalInstallments: 3,
      );

      // Act
      final total = installment.totalCents;

      // Assert
      expect(total, 10000);
    });

    test('assinatura tem como total o valor mensal', () {
      // Arrange
      final subscription = TestData.recurrence(amountCents: 5590);

      // Act
      final total = subscription.totalCents;

      // Assert
      expect(total, 5590);
    });

    test('com data de fim conta como cancelada', () {
      // Arrange
      final active = TestData.recurrence();

      // Act
      final cancelled = active.copyWith(endDate: DateTime(2026, 12, 31));

      // Assert
      expect(active.isCancelled, isFalse);
      expect(cancelled.isCancelled, isTrue);
    });

    test('sobrevive à ida e volta pelo banco', () {
      // Arrange
      final original = TestData.recurrence(id: 3, totalInstallments: 4, lastRefMonth: '2026-12');

      final row = original.toMap();

      // Act
      final copy = Recurrence.fromMap(row);

      // Assert
      expect(copy.toMap(), row);
    });
  });
}
