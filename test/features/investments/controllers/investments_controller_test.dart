import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/investments/controllers/investments_controller.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/data_change_spy.dart';
import '../../../support/fakes/fake_recurrence_repository.dart';
import '../../../support/fakes/fake_reserve_repository.dart';
import '../../../support/test_data.dart';

void main() {
  late FakeReserveRepository reserve;
  late FakeRecurrenceRepository recurrences;
  late DataChangeSpy changes;
  late InvestmentsController controller;

  setUp(() {
    reserve = FakeReserveRepository();
    recurrences = FakeRecurrenceRepository();
    changes = DataChangeSpy();
    controller = InvestmentsController(reserve, recurrences, changes);
  });

  group('InvestmentsController meta', () {
    test('a meta é seis meses de custos fixos', () async {
      // Arrange
      recurrences.recurrences.add(TestData.recurrence(amountCents: 150000));
      await reserve.setTotal(300000, Dates.today());

      // Act
      await controller.load();

      // Assert
      expect(controller.totalCents, 300000);
      expect(controller.goalCents, 900000);
      expect(controller.monthsCovered, 2);
      expect(controller.goalProgress, closeTo(1 / 3, 1e-9));
    });

    test('sem custos fixos não há meta', () async {
      // Arrange
      await reserve.setTotal(500000, Dates.today());

      // Act
      await controller.load();

      // Assert
      expect(controller.goalCents, isNull);
      expect(controller.monthsCovered, isNull);
      expect(controller.goalProgress, isNull);
    });

    test('acima da meta o progresso para em 100%', () async {
      // Arrange
      recurrences.recurrences.add(TestData.recurrence(amountCents: 10000));
      await reserve.setTotal(500000, Dates.today());

      // Act
      await controller.load();

      // Assert
      expect(controller.goalProgress, 1);
    });
  });

  group('InvestmentsController movimentos', () {
    test('guardar soma ao total e avisa as outras telas', () async {
      // Arrange
      await controller.load();

      // Act
      await controller.deposit(50000);

      // Assert
      expect(controller.totalCents, 50000);
      expect(controller.history.single.kind, ReserveMove.deposit);
      expect(changes.count, 1);
    });

    test('retirar diminui o total', () async {
      // Arrange
      await controller.deposit(50000);

      // Act
      await controller.withdraw(20000);

      // Assert
      expect(controller.totalCents, 30000);
      expect(controller.history.first.amountCents, -20000);
    });

    test('ajustar o total grava só a diferença', () async {
      // Arrange
      await controller.deposit(50000);

      // Act
      await controller.setTotal(80000);

      // Assert
      expect(controller.totalCents, 80000);
      expect(reserve.movements.last.kind, ReserveMove.adjust);
      expect(reserve.movements.last.amountCents, 30000);
    });

    test('excluir um movimento desfaz o valor', () async {
      // Arrange
      await controller.deposit(50000);
      final id = controller.history.single.id!;

      // Act
      await controller.delete(id);

      // Assert
      expect(controller.totalCents, 0);
      expect(controller.history, isEmpty);
    });
  });
}
