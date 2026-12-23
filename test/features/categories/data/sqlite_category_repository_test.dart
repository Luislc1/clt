import 'package:clt/features/categories/data/sqlite_category_repository.dart';
import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_database.dart';

void main() {
  late SqliteCategoryRepository repository;

  setUp(() async => repository = SqliteCategoryRepository(await openTestDatabase()));

  group('SqliteCategoryRepository', () {
    test('o banco novo traz as categorias padrão', () async {
      // Arrange
      const slugs = [EntryCategory.otherExpense, EntryCategory.otherIncome, EntryCategory.salary];

      // Act
      final categories = await repository.all();

      // Assert
      expect(categories, hasLength(17));
      expect(categories.map((c) => c.slug), containsAll(slugs));
    });

    for (final kind in EntryType.values) {
      test('filtra as categorias de ${kind.name}', () async {
        // Arrange
        final wanted = kind;

        // Act
        final categories = await repository.all(kind: wanted);

        // Assert
        expect(categories, isNotEmpty);
        expect(categories.map((c) => c.kind), everyElement(wanted));
      });
    }
  });
}
