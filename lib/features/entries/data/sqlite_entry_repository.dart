import 'package:sqflite/sqflite.dart';

import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/database/month_range.dart';
import 'package:clt/features/entries/data/entry_repository.dart';
import 'package:clt/features/entries/models/entry.dart';

class SqliteEntryRepository implements EntryRepository {
  SqliteEntryRepository(AppDatabase database) : _db = database.db;

  final Database _db;

  static const _select = '''
    SELECT e.*, c.name AS category_name, c.icon AS category_icon, c.slug AS category_slug,
           r.total_installments AS total_installments
    FROM entries e
    JOIN categories c ON c.id = e.category_id
    LEFT JOIN recurrences r ON r.id = e.recurrence_id
  ''';

  @override
  Future<int> insert(Entry entry) => _db.insert('entries', entry.toMap());

  @override
  Future<void> update(Entry entry) {
    assert(entry.id != null);
    return _db.update('entries', entry.toMap(), where: 'id = ?', whereArgs: [entry.id]);
  }

  @override
  Future<void> delete(int id) => _db.delete('entries', where: 'id = ?', whereArgs: [id]);

  @override
  Future<Entry?> byId(int id) async {
    final rows = await _db.rawQuery('$_select WHERE e.id = ?', [id]);
    return rows.isEmpty ? null : Entry.fromMap(rows.first);
  }

  @override
  Future<List<Entry>> inMonth(DateTime month) async {
    final (from, to) = MonthRange.of(month);
    final rows = await _db.rawQuery(
      '$_select WHERE e.date BETWEEN ? AND ? ORDER BY e.date DESC, e.id DESC',
      [from, to],
    );
    return rows.map(Entry.fromMap).toList();
  }
}
