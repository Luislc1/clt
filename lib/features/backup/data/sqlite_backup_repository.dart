import 'package:sqflite/sqflite.dart';

import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/database/database_seeder.dart';
import 'package:clt/features/backup/data/backup_repository.dart';
import 'package:clt/features/backup/models/backup.dart';
import 'package:clt/features/backup/models/backup_exception.dart';

class SqliteBackupRepository implements BackupRepository {
  SqliteBackupRepository(
    AppDatabase database, {
    this.deviceOnlySettings = const {},
    this.seeders = const [],
  }) : _db = database.db;

  final Database _db;
  final Set<String> deviceOnlySettings;
  final List<DatabaseSeeder> seeders;

  static const _settingsTable = 'settings';
  static const _sqliteCodes = ['FOREIGN KEY', 'UNIQUE', 'NOT NULL', 'CHECK'];

  @override
  int get schemaVersion => AppDatabase.version;

  @override
  Future<Backup> export(DateTime now) async {
    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in Backup.tableOrder) {
      final rows = await _db.query(table, orderBy: 'rowid');
      tables[table] = table == _settingsTable ? rows.where(_leavesDevice).toList() : rows;
    }
    return Backup(schemaVersion: schemaVersion, exportedAt: now, tables: tables);
  }

  @override
  Future<void> restore(Backup backup) async {
    if (backup.schemaVersion > schemaVersion) {
      throw const BackupException(BackupException.newerVersion);
    }
    try {
      await _db.transaction((txn) async {
        await _clear(txn);
        for (final table in Backup.tableOrder) {
          await _insertRows(txn, table, backup.rows(table));
        }
        final batch = txn.batch();
        for (final seeder in seeders) {
          seeder.seed(batch, onlyMissing: true);
        }
        await batch.commit(noResult: true);
      });
    } on DatabaseException catch (e) {
      throw BackupException(BackupException.damaged, detail: _shortCode(e));
    }
  }

  bool _leavesDevice(Map<String, Object?> row) => !deviceOnlySettings.contains(row['key']);

  Future<void> _clear(Transaction txn) async {
    for (final table in Backup.tableOrder.reversed) {
      if (table != _settingsTable) {
        await txn.delete(table);
      } else if (deviceOnlySettings.isEmpty) {
        await txn.delete(table);
      } else {
        final kept = List.filled(deviceOnlySettings.length, '?').join(', ');
        await txn.delete(table, where: 'key NOT IN ($kept)', whereArgs: [...deviceOnlySettings]);
      }
    }
  }

  Future<void> _insertRows(Transaction txn, String table, List<Map<String, Object?>> rows) async {
    final info = await txn.rawQuery('PRAGMA table_info($table)');
    final columns = {for (final column in info) column['name'] as String};
    final batch = txn.batch();
    for (final row in rows) {
      if (table == _settingsTable && !_leavesDevice(row)) continue;
      batch.insert(table, {
        for (final cell in row.entries)
          if (columns.contains(cell.key)) cell.key: cell.value,
      });
    }
    await batch.commit(noResult: true);
  }

  static String _shortCode(DatabaseException e) {
    final text = e.toString();
    for (final code in _sqliteCodes) {
      if (text.contains(code)) return 'SQLite: $code';
    }
    return 'SQLite: ${e.getResultCode() ?? 'erro'}';
  }
}
