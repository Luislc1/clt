import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/database/database_schema.dart';
import 'package:clt/features/categories/data/category_seeder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/test_database.dart';

void main() {
  group('AppDatabase.openAt', () {
    test('avisa que o banco foi criado só na primeira abertura', () async {
      // Arrange
      final path = await testDatabasePath();
      final first = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
      await first.db.close();

      // Act
      final again = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
      addTearDown(again.db.close);

      // Assert
      expect(first.created, isTrue);
      expect(again.created, isFalse);
    });

    test('roda os seeders ao criar o banco', () async {
      // Arrange
      final path = await testDatabasePath();

      // Act
      final database = await AppDatabase.openAt(
        path,
        factory: databaseFactoryFfiNoIsolate,
        seeders: const [CategorySeeder()],
      );
      addTearDown(database.db.close);

      // Assert
      expect(await database.db.query('categories'), hasLength(17));
    });

    test('liga a checagem de chaves estrangeiras', () async {
      // Arrange
      final database = await openTestDatabase();

      // Act
      final rows = await database.db.rawQuery('PRAGMA foreign_keys');

      // Assert
      expect(rows.single.values.single, 1);
    });

    test('a versão do banco é a da última migração', () async {
      // Arrange
      final last = DatabaseSchema.migrations.last;

      // Act
      final version = AppDatabase.version;

      // Assert
      expect(version, last.version);
    });
  });

  group('DatabaseSchema.upgrade', () {
    test('banco da versão 1 ganha as tabelas e colunas novas', () async {
      // Arrange
      final path = await testDatabasePath();
      final v1 = await databaseFactoryFfiNoIsolate.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            final batch = db.batch();
            DatabaseSchema.createAt(batch, 1);
            await batch.commit(noResult: true);
          },
        ),
      );
      await v1.close();

      // Act
      final database = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
      addTearDown(database.db.close);

      // Assert
      final tables = await database.db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final reserveColumns = await database.db.rawQuery('PRAGMA table_info(reserve_movements)');
      expect(tables.map((t) => t['name']), containsAll(['salaries', 'reserve_movements']));
      expect(reserveColumns.map((c) => c['name']), contains('source'));
    });
  });
}
