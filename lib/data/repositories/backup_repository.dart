import 'package:sqflite/sqflite.dart';

import '../../models/backup.dart';
import '../database/app_database.dart';
import 'settings_repository.dart';

/// Exporta e importa o banco inteiro (Ajustes → Seus dados).
class BackupRepository {
  BackupRepository(AppDatabase database) : _db = database.db;

  final Database _db;

  /// Preferências que são só deste aparelho: não saem no backup e não são trocadas.
  static const deviceOnlySettings = {SettingsRepository.onboardingKey};

  int get schemaVersion => AppDatabase.version;

  /// Todas as tabelas, linha por linha.
  Future<Backup> export(DateTime now) async {
    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in Backup.tableOrder) {
      final rows = await _db.query(table, orderBy: 'rowid');
      tables[table] = table == 'settings'
          ? rows.where((r) => !deviceOnlySettings.contains(r['key'])).toList()
          : rows;
    }
    return Backup(schemaVersion: AppDatabase.version, exportedAt: now, tables: tables);
  }

  /// Troca todos os dados pelos do backup, numa transação: se qualquer linha falhar,
  /// nada muda. Colunas que este banco não conhece são ignoradas e as que faltam
  /// (backup de uma versão antiga) ficam com o valor padrão da coluna.
  Future<void> restore(Backup backup) async {
    if (backup.schemaVersion > AppDatabase.version) {
      throw const BackupException(BackupException.newerVersion);
    }
    final keep = List.filled(deviceOnlySettings.length, '?').join(', ');
    try {
      await _db.transaction((txn) async {
        for (final table in Backup.tableOrder.reversed) {
          if (table == 'settings') {
            await txn.delete(
              table,
              where: 'key NOT IN ($keep)',
              whereArgs: [...deviceOnlySettings],
            );
          } else {
            await txn.delete(table);
          }
        }
        for (final table in Backup.tableOrder) {
          final info = await txn.rawQuery('PRAGMA table_info($table)');
          final columns = {for (final c in info) c['name'] as String};
          final batch = txn.batch();
          for (final row in backup.rows(table)) {
            if (table == 'settings' && deviceOnlySettings.contains(row['key'])) continue;
            batch.insert(table, {
              for (final e in row.entries)
                if (columns.contains(e.key)) e.key: e.value,
            });
          }
          await batch.commit(noResult: true);
        }
        await AppDatabase.ensureSeedCategories(txn);
      });
    } on DatabaseException catch (e) {
      // Linha que o banco recusou (categoria que não existe, valor inválido...).
      throw BackupException(BackupException.damaged, detail: _shortCode(e));
    }
  }

  /// Só o tipo do erro do SQLite, sem os valores da linha.
  static String _shortCode(DatabaseException e) {
    final text = e.toString();
    for (final code in ['FOREIGN KEY', 'UNIQUE', 'NOT NULL', 'CHECK']) {
      if (text.contains(code)) return 'SQLite: $code';
    }
    return 'SQLite: ${e.getResultCode() ?? 'erro'}';
  }
}
