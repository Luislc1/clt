import 'package:sqflite/sqflite.dart';

import '../../core/utils/dates.dart';
import '../../models/entry.dart';
import '../../models/summary.dart';
import '../database/app_database.dart';

class EntryRepository {
  EntryRepository(AppDatabase database) : _db = database.db;

  final Database _db;

  static const _select = '''
    SELECT e.*, c.name AS category_name, c.icon AS category_icon, c.slug AS category_slug,
           r.total_installments AS total_installments
    FROM entries e
    JOIN categories c ON c.id = e.category_id
    LEFT JOIN recurrences r ON r.id = e.recurrence_id
  ''';

  Future<int> insert(Entry entry) => _db.insert('entries', entry.toMap());

  /// Usado pelo motor de recorrência: não duplica (recurrence_id, ref_month) (RN-07).
  Future<void> insertGenerated(Entry entry) =>
      _db.insert('entries', entry.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);

  Future<void> update(Entry entry) {
    assert(entry.id != null);
    return _db.update('entries', entry.toMap(), where: 'id = ?', whereArgs: [entry.id]);
  }

  Future<void> delete(int id) => _db.delete('entries', where: 'id = ?', whereArgs: [id]);

  Future<Entry?> byId(int id) async {
    final rows = await _db.rawQuery('$_select WHERE e.id = ?', [id]);
    return rows.isEmpty ? null : Entry.fromMap(rows.first);
  }

  Future<List<Entry>> inMonth(DateTime month, {int? categoryId, int? limit}) async {
    final (from, to) = _range(month);
    final where = StringBuffer('WHERE e.date BETWEEN ? AND ?');
    final args = <Object?>[from, to];
    if (categoryId != null) {
      where.write(' AND e.category_id = ?');
      args.add(categoryId);
    }
    final rows = await _db.rawQuery(
      '$_select $where ORDER BY e.date DESC, e.id DESC${limit != null ? ' LIMIT $limit' : ''}',
      args,
    );
    return rows.map(Entry.fromMap).toList();
  }

  /// O mês tem algum lançamento feito pela pessoa (por voz ou digitado), não só os que o
  /// motor de recorrência criou. Sem isso, comparar com o mês não faz sentido.
  Future<bool> hasOwnEntries(DateTime month) async {
    final (from, to) = _range(month);
    final rows = await _db.rawQuery(
      "SELECT 1 FROM entries WHERE date BETWEEN ? AND ? AND source != 'recurrence' LIMIT 1",
      [from, to],
    );
    return rows.isNotEmpty;
  }

  Future<MonthSummary> summary(DateTime month) async {
    final (from, to) = _range(month);
    final rows = await _db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income'  THEN amount_cents END), 0) AS income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount_cents END), 0) AS expense
      FROM entries WHERE date BETWEEN ? AND ?''',
      [from, to],
    );
    final r = rows.first;
    return MonthSummary(incomeCents: r['income'] as int, expenseCents: r['expense'] as int);
  }

  Future<List<CategoryTotal>> expenseByCategory(DateTime month) async {
    final (from, to) = _range(month);
    final rows = await _db.rawQuery(
      '''
      SELECT c.id, c.slug, c.name, c.icon, SUM(e.amount_cents) AS total
      FROM entries e JOIN categories c ON c.id = e.category_id
      WHERE e.type = 'expense' AND e.date BETWEEN ? AND ?
      GROUP BY c.id ORDER BY total DESC''',
      [from, to],
    );
    return rows
        .map(
          (r) => CategoryTotal(
            categoryId: r['id'] as int,
            slug: r['slug'] as String,
            name: r['name'] as String,
            icon: r['icon'] as String,
            totalCents: r['total'] as int,
          ),
        )
        .toList();
  }

  (String, String) _range(DateTime month) =>
      (Dates.toIso(Dates.firstDayOfMonth(month)), Dates.toIso(Dates.lastDayOfMonth(month)));
}
