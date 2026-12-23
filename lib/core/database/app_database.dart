import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:clt/core/database/database_schema.dart';
import 'package:clt/core/database/database_seeder.dart';

class AppDatabase {
  AppDatabase._(this.db, {required this.created});

  final Database db;
  final bool created;

  static const _fileName = 'clt.db';

  static int get version => DatabaseSchema.version;

  static Future<AppDatabase> open({List<DatabaseSeeder> seeders = const []}) async {
    final dir = await getDatabasesPath();
    return openAt(p.join(dir, _fileName), seeders: seeders);
  }

  static Future<AppDatabase> openAt(
    String path, {
    DatabaseFactory? factory,
    List<DatabaseSeeder> seeders = const [],
  }) async {
    var created = false;
    final db = await (factory ?? databaseFactory).openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          created = true;
          final batch = db.batch();
          DatabaseSchema.create(batch);
          for (final seeder in seeders) {
            seeder.seed(batch);
          }
          await batch.commit(noResult: true);
        },
        onUpgrade: (db, oldVersion, _) async {
          final batch = db.batch();
          DatabaseSchema.upgrade(batch, oldVersion);
          await batch.commit(noResult: true);
        },
      ),
    );
    return AppDatabase._(db, created: created);
  }
}
