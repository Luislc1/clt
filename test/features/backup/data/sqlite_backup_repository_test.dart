import 'package:clt/app/app_dependencies.dart';
import 'package:clt/core/database/app_database.dart';
import 'package:clt/features/backup/data/sqlite_backup_repository.dart';
import 'package:clt/features/backup/models/backup.dart';
import 'package:clt/features/backup/models/backup_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_database.dart';

SqliteBackupRepository _repositoryOf(AppDatabase database) => SqliteBackupRepository(
  database,
  deviceOnlySettings: AppDependencies.deviceOnlySettings,
  seeders: AppDependencies.seeders,
);

Future<void> _fill(AppDatabase database) async {
  final db = database.db;
  const at = '2026-12-22T10:00:00';
  final hobbies = await db.insert('categories', {
    'slug': 'hobbies',
    'name': 'Hobbies',
    'kind': 'expense',
    'icon': 'brush',
    'is_system': 0,
    'sort_order': 99,
  });
  final transport = await categoryIdOf(database, 'transporte');
  final tv = await db.insert('recurrences', {
    'kind': 'installment',
    'description': 'TV',
    'amount_cents': 30000,
    'category_id': transport,
    'channel': 'online',
    'payment_method': 'credit',
    'billing_day': 22,
    'start_date': '2026-12-22',
    'total_installments': 10,
    'last_ref_month': '2026-12',
    'active': 1,
    'created_at': at,
  });
  await db.insert('entries', {
    'type': 'expense',
    'amount_cents': 30000,
    'description': 'TV',
    'date': '2026-12-22',
    'category_id': transport,
    'channel': 'online',
    'payment_method': 'credit',
    'recurrence_id': tv,
    'installment_number': 1,
    'ref_month': '2026-12',
    'source': 'recurrence',
    'created_at': at,
  });
  await db.insert('entries', {
    'type': 'expense',
    'amount_cents': 8000,
    'description': 'Aula de cerâmica',
    'date': '2026-12-20',
    'category_id': hobbies,
    'custom_category': 'Hobbies',
    'channel': 'in_person',
    'source': 'voice',
    'transcript': 'Paguei 80 na aula de cerâmica',
    'created_at': at,
  });
  await db.insert('salaries', {'ref_month': '2026-12', 'amount_cents': 450000, 'updated_at': at});
  await db.insert('reserve_movements', {
    'kind': 'deposit',
    'amount_cents': 50000,
    'date': '2026-12-10',
    'created_at': at,
    'source': 'voice',
  });
  await db.insert('settings', {'key': 'theme', 'value': 'dark'});
  await db.insert('settings', {'key': 'user_name', 'value': 'Ana'});
  await db.insert('settings', {'key': 'onboarding_done', 'value': '1'});
}

void main() {
  final dataTables = Backup.tableOrder.where((t) => t != 'settings');

  group('SqliteBackupRepository.export', () {
    test('não leva o que é só do aparelho nem chaves de API', () async {
      // Arrange
      final database = await openTestDatabase();
      await _fill(database);

      // Act
      final json = (await _repositoryOf(database).export(DateTime.utc(2026, 12, 22)))
          .toJsonString();

      // Assert
      expect(json, isNot(contains('onboarding_done')));
      expect(json, isNot(contains('api_key')));
      expect(json, contains('Aula de cerâmica'));
    });
  });

  group('SqliteBackupRepository.restore', () {
    test('importa em outro aparelho exatamente os mesmos dados', () async {
      // Arrange
      final source = await openTestDatabase('a.db');
      await _fill(source);
      final json = (await _repositoryOf(source).export(DateTime.utc(2026, 12, 22))).toJsonString();
      final target = await openTestDatabase('b.db');
      await target.db.insert('salaries', {
        'ref_month': '2026-11',
        'amount_cents': 1,
        'updated_at': 'x',
      });

      // Act
      await _repositoryOf(target).restore(Backup.parse(json, schemaVersion: AppDatabase.version));

      // Assert
      expect(await dumpTables(target, dataTables), await dumpTables(source, dataTables));
    });

    test('mantém as configurações que são só do aparelho', () async {
      // Arrange
      final source = await openTestDatabase('a.db');
      await _fill(source);
      final backup = await _repositoryOf(source).export(DateTime.utc(2026, 12, 22));
      final target = await openTestDatabase('b.db');
      await target.db.insert('settings', {'key': 'theme', 'value': 'light'});
      await target.db.insert('settings', {'key': 'onboarding_done', 'value': 'deste aparelho'});

      // Act
      await _repositoryOf(target).restore(backup);

      // Assert
      expect(
        await target.db.query('settings'),
        unorderedEquals([
          {'key': 'theme', 'value': 'dark'},
          {'key': 'user_name', 'value': 'Ana'},
          {'key': 'onboarding_done', 'value': 'deste aparelho'},
        ]),
      );
    });

    test('linha recusada pelo banco desfaz tudo e explica o motivo', () async {
      // Arrange
      final database = await openTestDatabase();
      await _fill(database);
      final before = await dumpTables(database, Backup.tableOrder);
      final broken = Backup(
        schemaVersion: AppDatabase.version,
        exportedAt: DateTime(2026, 12, 22),
        tables: {
          'entries': [
            {
              'id': 1,
              'type': 'expense',
              'amount_cents': 100,
              'description': 'Sem categoria',
              'date': '2026-12-22',
              'category_id': 999,
              'channel': 'in_person',
              'source': 'manual',
              'created_at': 'x',
            },
          ],
        },
      );

      // Act
      final result = _repositoryOf(database).restore(broken);

      // Assert
      await expectLater(
        result,
        throwsA(
          isA<BackupException>()
              .having((e) => e.message, 'message', BackupException.damaged)
              .having((e) => e.detail, 'detail', 'SQLite: FOREIGN KEY'),
        ),
      );
      expect(await dumpTables(database, Backup.tableOrder), before);
    });

    test('backup antigo usa o padrão nas colunas novas e devolve as categorias padrão', () async {
      // Arrange
      final database = await openTestDatabase();
      final old = Backup(
        schemaVersion: 3,
        exportedAt: DateTime(2026, 6, 1),
        tables: {
          'categories': [
            {
              'id': 7,
              'slug': 'transporte',
              'name': 'Transporte',
              'kind': 'expense',
              'icon': 'directions_car',
              'is_system': 1,
              'sort_order': 2,
            },
          ],
          'reserve_movements': [
            {
              'id': 1,
              'kind': 'deposit',
              'amount_cents': 1000,
              'date': '2026-05-01',
              'created_at': 'x',
              'coluna_de_outra_versao': 'ignorada',
            },
          ],
        },
      );

      // Act
      await _repositoryOf(database).restore(old);

      // Assert
      expect((await database.db.query('reserve_movements')).single['source'], 'manual');
      expect(await database.db.query('categories'), hasLength(17));
      expect(await categoryIdOf(database, 'transporte'), 7);
    });

    test('recusa backup de banco mais novo que o app', () async {
      // Arrange
      final database = await openTestDatabase();
      final newer = Backup(schemaVersion: 99, exportedAt: DateTime(2027), tables: const {});

      // Act
      final result = _repositoryOf(database).restore(newer);

      // Assert
      await expectLater(
        result,
        throwsA(isA<BackupException>().having((e) => e.message, 'm', BackupException.newerVersion)),
      );
    });
  });
}
