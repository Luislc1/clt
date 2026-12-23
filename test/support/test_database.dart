import 'dart:io';

import 'package:clt/app/app_dependencies.dart';
import 'package:clt/core/database/app_database.dart';
import 'package:clt/features/categories/models/entry_category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<String> testDatabasePath([String name = 'clt.db']) async {
  final dir = await Directory.systemTemp.createTemp('clt_test_');
  addTearDown(() => dir.delete(recursive: true));
  return p.join(dir.path, name);
}

Future<AppDatabase> openTestDatabase([String name = 'clt.db']) async {
  final database = await AppDatabase.openAt(
    await testDatabasePath(name),
    factory: databaseFactoryFfiNoIsolate,
    seeders: AppDependencies.seeders,
  );
  addTearDown(database.db.close);
  return database;
}

Future<int> categoryIdOf(AppDatabase database, String slug) async {
  final rows = await database.db.query('categories', where: 'slug = ?', whereArgs: [slug]);
  return rows.single['id']! as int;
}

Future<Map<String, List<Map<String, Object?>>>> dumpTables(
  AppDatabase database,
  Iterable<String> tables,
) async => {
  for (final table in tables)
    table: [for (final row in await database.db.query(table, orderBy: 'rowid')) Map.of(row)],
};

Future<EntryCategory> categoryOf(AppDatabase database, String slug) async {
  final rows = await database.db.query('categories', where: 'slug = ?', whereArgs: [slug]);
  return EntryCategory.fromMap(rows.single);
}
