import 'package:sqflite/sqflite.dart';

import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/investments/data/reserve_repository.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/investments/models/reserve_movement.dart';

class SqliteReserveRepository implements ReserveRepository {
  SqliteReserveRepository(AppDatabase database) : _db = database.db;

  final Database _db;

  static const _table = 'reserve_movements';

  @override
  Future<int> total() async {
    final rows = await _db.rawQuery('SELECT COALESCE(SUM(amount_cents), 0) AS t FROM $_table');
    return rows.first['t'] as int;
  }

  @override
  Future<List<ReserveMovement>> history() async {
    final rows = await _db.query(_table, orderBy: 'date DESC, id DESC');
    return rows.map(ReserveMovement.fromMap).toList();
  }

  @override
  Future<int> movedInMonth(DateTime month) async {
    final rows = await _db.rawQuery(
      'SELECT COALESCE(SUM(amount_cents), 0) AS t FROM $_table '
      "WHERE kind != 'adjust' AND substr(date, 1, 7) = ?",
      [Dates.refMonth(month)],
    );
    return rows.first['t'] as int;
  }

  @override
  Future<void> deposit(int cents, DateTime date, {String? note, bool byVoice = false}) =>
      _insert(ReserveMove.deposit, cents.abs(), date, note, byVoice);

  @override
  Future<void> withdraw(int cents, DateTime date, {String? note, bool byVoice = false}) =>
      _insert(ReserveMove.withdraw, -cents.abs(), date, note, byVoice);

  @override
  Future<void> setTotal(int cents, DateTime date, {bool byVoice = false}) async {
    final diff = cents - await total();
    if (diff != 0) await _insert(ReserveMove.adjust, diff, date, null, byVoice);
  }

  @override
  Future<void> delete(int id) => _db.delete(_table, where: 'id = ?', whereArgs: [id]);

  Future<void> _insert(
    ReserveMove kind,
    int cents,
    DateTime date,
    String? note,
    bool byVoice,
  ) async {
    if (cents == 0) return;
    final movement = ReserveMovement(
      kind: kind,
      amountCents: cents,
      date: date,
      note: note,
      byVoice: byVoice,
    );
    await _db.insert(_table, movement.toMap());
  }
}
