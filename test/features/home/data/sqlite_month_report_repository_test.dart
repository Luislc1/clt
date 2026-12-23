import 'package:clt/core/database/app_database.dart';
import 'package:clt/features/entries/data/sqlite_entry_repository.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/home/data/sqlite_month_report_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_data.dart';
import '../../../support/test_database.dart';

void main() {
  final december = DateTime(2026, 12);

  late AppDatabase database;
  late SqliteEntryRepository entries;
  late SqliteMonthReportRepository reports;

  Future<void> add(
    String slug,
    int cents, {
    EntryType type = EntryType.expense,
    DateTime? date,
    EntrySource source = EntrySource.manual,
  }) async {
    final category = await categoryOf(database, slug);
    await entries.insert(
      TestData.entry(
        type: type,
        amountCents: cents,
        date: date ?? DateTime(2026, 12, 10),
        category: category,
        source: source,
      ),
    );
  }

  setUp(() async {
    database = await openTestDatabase();
    entries = SqliteEntryRepository(database);
    reports = SqliteMonthReportRepository(database);
  });

  group('SqliteMonthReportRepository.summary', () {
    test('soma entradas e saídas só do mês', () async {
      // Arrange
      await add('mercado', 10000);
      await add('transporte', 5000);
      await add('outra_receita', 20000, type: EntryType.income);
      await add('mercado', 99900, date: DateTime(2026, 11, 30));

      // Act
      final summary = await reports.summary(december);

      // Assert
      expect(summary.expenseCents, 15000);
      expect(summary.incomeCents, 20000);
    });
  });

  group('SqliteMonthReportRepository.expenseByCategory', () {
    test('agrupa os gastos por categoria do maior para o menor', () async {
      // Arrange
      await add('transporte', 5000);
      await add('mercado', 10000);
      await add('mercado', 2000);
      await add('outra_receita', 20000, type: EntryType.income);

      // Act
      final totals = await reports.expenseByCategory(december);

      // Assert
      expect(totals.map((t) => (t.slug, t.totalCents)), [('mercado', 12000), ('transporte', 5000)]);
    });
  });

  group('SqliteMonthReportRepository.hasOwnEntries', () {
    test('mês só com lançamentos automáticos não conta como acompanhado', () async {
      // Arrange
      await add('assinaturas', 5590, source: EntrySource.recurrence);

      // Act
      final tracked = await reports.hasOwnEntries(december);

      // Assert
      expect(tracked, isFalse);
    });

    test('um lançamento feito pela pessoa conta como acompanhado', () async {
      // Arrange
      await add('mercado', 1000, source: EntrySource.voice);

      // Act
      final tracked = await reports.hasOwnEntries(december);

      // Assert
      expect(tracked, isTrue);
    });
  });
}
