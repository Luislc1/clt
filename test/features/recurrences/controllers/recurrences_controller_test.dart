import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/recurrences/controllers/recurrences_controller.dart';
import 'package:clt/features/recurrences/models/recurrence_item.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/data_change_spy.dart';
import '../../../support/fakes/fake_recurrence_repository.dart';
import '../../../support/test_data.dart';

void main() {
  final today = Dates.today();

  late FakeRecurrenceRepository repository;
  late DataChangeSpy changes;
  late RecurrencesController controller;

  RecurrenceItem item(String description) =>
      controller.items.firstWhere((i) => i.recurrence.description == description);

  setUp(() {
    repository = FakeRecurrenceRepository([
      TestData.recurrence(
        id: 1,
        kind: RecurrenceKind.fixedBill,
        description: 'Aluguel',
        amountCents: 60000,
        billingDay: 1,
        startDate: DateTime(2026),
      ),
      TestData.recurrence(
        id: 2,
        kind: RecurrenceKind.fixedBill,
        description: 'Internet',
        amountCents: 10000,
        billingDay: 1,
        startDate: DateTime(2026),
      ),
    ]);
    repository.markLaunched(2, today);
    changes = DataChangeSpy();
    controller = RecurrencesController(repository, changes);
  });

  group('RecurrencesController.load', () {
    test('custo vencido sem lançamento no mês aparece como não lançado', () async {
      // Arrange
      final aluguel = repository.byId(1);

      // Act
      await controller.load();

      // Assert
      expect(item(aluguel.description).dueThisMonth, isTrue);
      expect(item(aluguel.description).missingThisMonth, isTrue);
    });

    test('custo com lançamento no mês aparece como lançado', () async {
      // Arrange
      final internet = repository.byId(2);

      // Act
      await controller.load();

      // Assert
      expect(item(internet.description).launched, isTrue);
      expect(item(internet.description).missingThisMonth, isFalse);
    });

    test('soma o total mensal e separa por tipo', () async {
      // Arrange
      repository.recurrences.add(TestData.recurrence(id: 3, amountCents: 5590));

      // Act
      await controller.load();

      // Assert
      expect(controller.monthlyTotalCents, 60000 + 10000 + 5590);
      expect(controller.byKind(RecurrenceKind.subscription), hasLength(1));
      expect(controller.byKind(RecurrenceKind.fixedBill), hasLength(2));
    });

    test('parcelado mostra o mês da última parcela', () async {
      // Arrange
      repository.recurrences.add(
        TestData.recurrence(
          id: 4,
          kind: RecurrenceKind.installment,
          description: 'Fone',
          billingDay: 10,
          startDate: DateTime(2026, 9, 10),
          totalInstallments: 3,
        ),
      );

      // Act
      await controller.load();

      // Assert
      expect(item('Fone').lastMonth, DateTime(2026, 11, 1));
    });
  });

  group('RecurrencesController escrita', () {
    test('lançar no mês marca como lançado e avisa as outras telas', () async {
      // Arrange
      await controller.load();

      // Act
      final launched = await controller.launchThisMonth(item('Aluguel').recurrence);

      // Assert
      expect(launched, isTrue);
      expect(item('Aluguel').launched, isTrue);
      expect(item('Aluguel').missingThisMonth, isFalse);
      expect(changes.count, 1);
    });

    test('cancelar tira o custo da lista de ativos', () async {
      // Arrange
      await controller.load();

      // Act
      await controller.cancel(1);

      // Assert
      expect(controller.items.map((i) => i.recurrence.description), ['Internet']);
      expect(repository.byId(1).endDate, Dates.lastDayOfMonth(today));
    });

    test('mudar valor e dia atualiza e lança o que venceu', () async {
      // Arrange
      await controller.load();

      // Act
      await controller.updateAmountAndDay(
        item('Aluguel').recurrence,
        amountCents: 65000,
        billingDay: 5,
      );

      // Assert
      expect(item('Aluguel').recurrence.amountCents, 65000);
      expect(item('Aluguel').recurrence.billingDay, 5);
      expect(repository.materializedOn, hasLength(1));
      expect(changes.count, 1);
    });
  });
}
