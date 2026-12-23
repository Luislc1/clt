import 'package:sqflite/sqflite.dart';

import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/database/month_range.dart';
import 'package:clt/features/home/data/month_report_repository.dart';
import 'package:clt/features/home/models/category_total.dart';
import 'package:clt/features/home/models/month_summary.dart';

class SqliteMonthReportRepository implements MonthReportRepository {
  SqliteMonthReportRepository(AppDatabase database) : _db = database.db;

  final Database _db;

  @override
  Future<MonthSummary> summary(DateTime month) async {
    final (from, to) = MonthRange.of(month);
    final rows = await _db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income'  THEN amount_cents END), 0) AS income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount_cents END), 0) AS expense
      FROM entries WHERE date BETWEEN ? AND ?''',
      [from, to],
    );
    final row = rows.first;
    return MonthSummary(incomeCents: row['income'] as int, expenseCents: row['expense'] as int);
  }

  @override
  Future<List<CategoryTotal>> expenseByCategory(DateTime month) async {
    final (from, to) = MonthRange.of(month);
    final rows = await _db.rawQuery(
      '''
      SELECT c.id, c.slug, c.name, c.icon, SUM(e.amount_cents) AS total
      FROM entries e JOIN categories c ON c.id = e.category_id
      WHERE e.type = 'expense' AND e.date BETWEEN ? AND ?
      GROUP BY c.id ORDER BY total DESC''',
      [from, to],
    );
    return [
      for (final row in rows)
        CategoryTotal(
          categoryId: row['id'] as int,
          slug: row['slug'] as String,
          name: row['name'] as String,
          icon: row['icon'] as String,
          totalCents: row['total'] as int,
        ),
    ];
  }

  @override
  Future<bool> hasOwnEntries(DateTime month) async {
    final (from, to) = MonthRange.of(month);
    final rows = await _db.rawQuery(
      "SELECT 1 FROM entries WHERE date BETWEEN ? AND ? AND source != 'recurrence' LIMIT 1",
      [from, to],
    );
    return rows.isNotEmpty;
  }
}
