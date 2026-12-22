import 'package:sqflite/sqflite.dart';

import '../../core/utils/dates.dart';
import '../database/app_database.dart';

/// Salário do mês: um valor por mês de referência (AAAA-MM). Cada mês começa sem salário.
class SalaryRepository {
  SalaryRepository(AppDatabase database) : _db = database.db;

  final Database _db;

  /// Salário do mês de [date], ou null se ainda não foi informado.
  Future<int?> of(DateTime date) async {
    final rows = await _db.query(
      'salaries',
      columns: ['amount_cents'],
      where: 'ref_month = ?',
      whereArgs: [Dates.refMonth(date)],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['amount_cents'] as int;
  }

  /// Define (ou substitui) o salário do mês de [date].
  Future<void> set(DateTime date, int amountCents) => _db.insert('salaries', {
    'ref_month': Dates.refMonth(date),
    'amount_cents': amountCents,
    'updated_at': DateTime.now().toIso8601String(),
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> clear(DateTime date) =>
      _db.delete('salaries', where: 'ref_month = ?', whereArgs: [Dates.refMonth(date)]);
}
