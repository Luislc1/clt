import 'package:clt/core/database/app_database.dart';
import 'package:clt/features/entries/data/sqlite_entry_repository.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/recurrences/data/sqlite_recurrence_repository.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_data.dart';
import '../../../support/test_database.dart';

void main() {
  late AppDatabase database;
  late SqliteRecurrenceRepository repository;
  late SqliteEntryRepository entries;

  Future<Recurrence> subscription({
    String description = 'Netflix',
    int billingDay = 10,
    DateTime? startDate,
    RecurrenceKind kind = RecurrenceKind.subscription,
    int? totalInstallments,
  }) async {
    final category = await categoryOf(database, 'assinaturas');
    final id = await repository.insert(
      TestData.recurrence(
        id: null,
        kind: kind,
        description: description,
        billingDay: billingDay,
        startDate: startDate ?? DateTime(2026, 10, billingDay),
        totalInstallments: totalInstallments,
        category: category,
      ),
    );
    return (await repository.active()).firstWhere((r) => r.id == id);
  }

  setUp(() async {
    database = await openTestDatabase();
    repository = SqliteRecurrenceRepository(database);
    entries = SqliteEntryRepository(database);
  });

  group('SqliteRecurrenceRepository.materializeDue', () {
    test('lança uma cobrança por mês vencido', () async {
      // Arrange
      await subscription(startDate: DateTime(2026, 10, 10));

      // Act
      final created = await repository.materializeDue(DateTime(2026, 12, 21));

      // Assert
      final december = await entries.inMonth(DateTime(2026, 12));
      expect(created, 3);
      expect(december.single.source, EntrySource.recurrence);
      expect(december.single.refMonth, '2026-12');
    });

    test('rodar de novo não duplica lançamentos', () async {
      // Arrange
      await subscription(startDate: DateTime(2026, 10, 10));
      await repository.materializeDue(DateTime(2026, 12, 21));

      // Act
      final created = await repository.materializeDue(DateTime(2026, 12, 21));

      // Assert
      expect(created, 0);
    });

    test('parcelado terminado sai da lista de ativos', () async {
      // Arrange
      await subscription(
        kind: RecurrenceKind.installment,
        startDate: DateTime(2026, 10, 10),
        totalInstallments: 2,
      );

      // Act
      await repository.materializeDue(DateTime(2026, 12, 21));

      // Assert
      expect(await repository.active(), isEmpty);
    });
  });

  group('SqliteRecurrenceRepository.launchedIn', () {
    test('devolve os custos que já têm lançamento no mês', () async {
      // Arrange
      final netflix = await subscription();
      await subscription(description: 'Spotify', billingDay: 28, startDate: DateTime(2026, 12, 28));
      await repository.materializeDue(DateTime(2026, 12, 21));

      // Act
      final launched = await repository.launchedIn('2026-12');

      // Assert
      expect(launched, {netflix.id});
    });
  });

  group('SqliteRecurrenceRepository.launchThisMonth', () {
    test('relança a cobrança do mês depois de excluída', () async {
      // Arrange
      final netflix = await subscription();
      await repository.materializeDue(DateTime(2026, 12, 21));
      final december = await entries.inMonth(DateTime(2026, 12));
      await entries.delete(december.single.id!);

      // Act
      final launched = await repository.launchThisMonth(netflix, DateTime(2026, 12, 21));

      // Assert
      expect(launched, isTrue);
      expect(await entries.inMonth(DateTime(2026, 12)), hasLength(1));
    });

    test('não lança o que ainda não venceu no mês', () async {
      // Arrange
      final later = await subscription(billingDay: 28, startDate: DateTime(2026, 11, 28));

      // Act
      final launched = await repository.launchThisMonth(later, DateTime(2026, 12, 21));

      // Assert
      expect(launched, isFalse);
    });
  });

  group('SqliteRecurrenceRepository edição', () {
    test('cancelar encerra no último dia do mês e tira dos ativos', () async {
      // Arrange
      final netflix = await subscription();

      // Act
      await repository.cancel(netflix.id!, DateTime(2026, 12, 21));

      // Assert
      final row = await database.db.query('recurrences', where: 'id = ?', whereArgs: [netflix.id]);
      expect(row.single['end_date'], '2026-12-31');
      expect(await repository.active(), isEmpty);
    });

    test('mudar valor e dia mantém a numeração das parcelas', () async {
      // Arrange
      final installment = await subscription(
        kind: RecurrenceKind.installment,
        billingDay: 20,
        startDate: DateTime(2026, 12, 20),
        totalInstallments: 3,
      );

      // Act
      await repository.updateAmountAndDay(installment, amountCents: 7000, billingDay: 5);

      // Assert
      final updated = (await repository.active()).single;
      expect(updated.amountCents, 7000);
      expect(updated.billingDay, 5);
      expect(updated.startDate, DateTime(2026, 12, 1));
    });
  });
}
