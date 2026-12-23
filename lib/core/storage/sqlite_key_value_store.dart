import 'package:sqflite/sqflite.dart';

import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/storage/key_value_store.dart';

class SqliteKeyValueStore implements KeyValueStore {
  SqliteKeyValueStore(AppDatabase database) : _db = database.db;

  final Database _db;

  static const table = 'settings';

  @override
  Future<String?> read(String key) async {
    final rows = await _db.query(table, where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  @override
  Future<void> write(String key, String value) =>
      _db.insert(table, {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> remove(String key) => _db.delete(table, where: 'key = ?', whereArgs: [key]);
}
