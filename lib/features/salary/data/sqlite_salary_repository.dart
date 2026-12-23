import 'package:sqflite/sqflite.dart';

import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/salary/data/salary_repository.dart';

class SqliteSalaryRepository implements SalaryRepository {
  SqliteSalaryRepository(AppDatabase database) : _db = database.db;

  final Database _db;

  static const _table = 'salaries';

  @override
  Future<int?> of(DateTime date) async {
    final rows = await _db.query(
      _table,
      columns: ['amount_cents'],
      where: 'ref_month = ?',
      whereArgs: [Dates.refMonth(date)],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['amount_cents'] as int;
  }

  @override
  Future<void> set(DateTime date, int amountCents) => _db.insert(_table, {
    'ref_month': Dates.refMonth(date),
    'amount_cents': amountCents,
    'updated_at': DateTime.now().toIso8601String(),
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> clear(DateTime date) =>
      _db.delete(_table, where: 'ref_month = ?', whereArgs: [Dates.refMonth(date)]);
}
