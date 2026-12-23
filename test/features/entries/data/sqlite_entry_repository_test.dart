import 'package:clt/core/database/app_database.dart';
import 'package:clt/features/entries/data/sqlite_entry_repository.dart';
import 'package:clt/features/recurrences/data/sqlite_recurrence_repository.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_data.dart';
import '../../../support/test_database.dart';

void main() {
  late AppDatabase database;
  late SqliteEntryRepository repository;

  setUp(() async {
    database = await openTestDatabase();
    repository = SqliteEntryRepository(database);
  });

  group('SqliteEntryRepository', () {
    test('lê o lançamento gravado com os dados da categoria', () async {
      // Arrange
      final market = await categoryOf(database, 'mercado');
      final id = await repository.insert(
        TestData.entry(description: 'Feira', amountCents: 4500, category: market),
      );

      // Act
      final entry = await repository.byId(id);

      // Assert
      expect(entry!.description, 'Feira');
      expect(entry.amountCents, 4500);
      expect(entry.categoryName, market.name);
      expect(entry.categorySlug, 'mercado');
    });

    test('lista só o mês pedido, do mais novo para o mais antigo', () async {
      // Arrange
      final market = await categoryOf(database, 'mercado');
      for (final (description, date) in [
        ('Antigo', DateTime(2026, 11, 30)),
        ('Começo', DateTime(2026, 12, 1)),
        ('Fim', DateTime(2026, 12, 31)),
      ]) {
        await repository.insert(
          TestData.entry(description: description, date: date, category: market),
        );
      }

      // Act
      final entries = await repository.inMonth(DateTime(2026, 12));

      // Assert
      expect(entries.map((e) => e.description), ['Fim', 'Começo']);
    });

    test('atualizar troca os dados do lançamento', () async {
      // Arrange
      final market = await categoryOf(database, 'mercado');
      final id = await repository.insert(TestData.entry(amountCents: 1000, category: market));
      final saved = (await repository.byId(id))!;

      // Act
      await repository.update(
        TestData.entry(id: id, amountCents: 2500, date: saved.date, category: market),
      );

      // Assert
      expect((await repository.byId(id))!.amountCents, 2500);
    });

    test('excluir apaga o lançamento', () async {
      // Arrange
      final market = await categoryOf(database, 'mercado');
      final id = await repository.insert(TestData.entry(category: market));

      // Act
      await repository.delete(id);

      // Assert
      expect(await repository.byId(id), isNull);
    });

    test('parcela mostra o total de parcelas no título', () async {
      // Arrange
      final category = await categoryOf(database, 'compras_online');
      final recurrences = SqliteRecurrenceRepository(database);
      await recurrences.insert(
        TestData.recurrence(
          id: null,
          kind: RecurrenceKind.installment,
          description: 'Fone',
          billingDay: 10,
          startDate: DateTime(2026, 11, 10),
          totalInstallments: 3,
          category: category,
        ),
      );
      await recurrences.materializeDue(DateTime(2026, 12, 15));

      // Act
      final entries = await repository.inMonth(DateTime(2026, 12));

      // Assert
      expect(entries.single.displayTitle, 'Fone (2/3)');
    });
  });
}
