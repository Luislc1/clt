import 'package:clt/features/home/models/month_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MonthSummary.balanceCents', () {
    test('sem salário é entradas menos saídas', () {
      // Arrange
      const summary = MonthSummary(incomeCents: 20000, expenseCents: 150000);

      // Act
      final balance = summary.balanceCents;

      // Assert
      expect(balance, 20000 - 150000);
    });

    test('soma o salário e desconta o que foi para a reserva', () {
      // Arrange
      const summary = MonthSummary(incomeCents: 20000, expenseCents: 150000);

      // Act
      final balance = summary.withSalary(450000).withReserve(50000).balanceCents;

      // Assert
      expect(balance, 450000 + 20000 - 150000 - 50000);
    });
  });
}
