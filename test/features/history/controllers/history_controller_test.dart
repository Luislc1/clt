import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/history/controllers/history_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/data_change_spy.dart';
import '../../../support/fakes/fake_entry_repository.dart';
import '../../../support/test_data.dart';

void main() {
  final month = DateTime(2026, 12);

  late FakeEntryRepository entries;
  late DataChangeSpy changes;

  setUp(() {
    entries = FakeEntryRepository([
      TestData.entry(
        description: 'Uber',
        amountCents: 2500,
        date: DateTime(2026, 12, 3),
        category: TestData.transport,
      ),
      TestData.entry(description: 'Feira', amountCents: 8000, date: DateTime(2026, 12, 5)),
      TestData.entry(description: 'Mercado', amountCents: 12000, date: DateTime(2026, 12, 5)),
      TestData.entry(
        type: EntryType.income,
        description: 'Freela',
        amountCents: 50000,
        date: DateTime(2026, 12, 10),
        category: TestData.otherIncome,
      ),
      TestData.entry(description: 'Mês passado', date: DateTime(2026, 11, 30)),
    ]);
    changes = DataChangeSpy();
  });

  group('HistoryController.load', () {
    test('mostra só o mês pedido, agrupado por dia do mais novo para o mais antigo', () async {
      // Arrange
      final controller = HistoryController(entries, changes, month: month);

      // Act
      await controller.load();

      // Assert
      expect(controller.filtered, hasLength(4));
      expect(controller.groups.map((g) => g.date.day), [10, 5, 3]);
    });

    test('soma entradas e saídas do mês', () async {
      // Arrange
      final controller = HistoryController(entries, changes, month: month);

      // Act
      await controller.load();

      // Assert
      expect(controller.filteredExpenseCents, 2500 + 8000 + 12000);
      expect(controller.filteredIncomeCents, 50000);
    });

    test('lista cada categoria do mês uma vez', () async {
      // Arrange
      final controller = HistoryController(entries, changes, month: month);

      // Act
      await controller.load();

      // Assert
      expect(
        controller.categories.map((c) => c.name),
        unorderedEquals(['Transporte', 'Mercado', 'Outra receita']),
      );
    });

    test('filtro de categoria sem lançamentos no mês é descartado', () async {
      // Arrange
      final controller = HistoryController(
        entries,
        changes,
        month: month,
        categoryFilter: TestData.salary.id,
      );

      // Act
      await controller.load();

      // Assert
      expect(controller.categoryFilter, isNull);
    });
  });

  group('HistoryController.filterByCategory', () {
    test('mostra só os lançamentos da categoria escolhida', () async {
      // Arrange
      final controller = HistoryController(entries, changes, month: month);
      await controller.load();

      // Act
      controller.filterByCategory(TestData.market.id);

      // Assert
      expect(controller.filtered.map((e) => e.description), containsAll(['Feira', 'Mercado']));
      expect(controller.filteredExpenseCents, 20000);
    });
  });

  group('HistoryController.delete', () {
    test('exclui o lançamento e avisa as outras telas', () async {
      // Arrange
      final controller = HistoryController(entries, changes, month: month);
      await controller.load();
      final uber = controller.filtered.firstWhere((e) => e.description == 'Uber');

      // Act
      await controller.delete(uber.id!);

      // Assert
      expect(controller.filtered.map((e) => e.description), isNot(contains('Uber')));
      expect(changes.count, 1);
    });
  });
}
