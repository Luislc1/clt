import 'package:sqflite/sqflite.dart';

import 'package:clt/core/database/app_database.dart';
import 'package:clt/features/categories/data/category_repository.dart';
import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/entries/models/entry_type.dart';

class SqliteCategoryRepository implements CategoryRepository {
  SqliteCategoryRepository(AppDatabase database) : _db = database.db;

  final Database _db;

  @override
  Future<List<EntryCategory>> all({EntryType? kind}) async {
    final rows = await _db.query(
      'categories',
      where: kind == null ? null : 'kind = ?',
      whereArgs: kind == null ? null : [kind.db],
      orderBy: 'is_system DESC, sort_order, name',
    );
    return rows.map(EntryCategory.fromMap).toList();
  }
}
