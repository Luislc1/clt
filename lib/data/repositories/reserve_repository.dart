import 'package:sqflite/sqflite.dart';

import '../../core/utils/dates.dart';
import '../../models/reserve_movement.dart';
import '../database/app_database.dart';

/// Reserva de emergência: o total é a soma dos movimentos (guardar +, retirar −, correção ±).
class ReserveRepository {
  ReserveRepository(AppDatabase database) : _db = database.db;

  final Database _db;

  Future<int> total() async {
    final rows = await _db.rawQuery(
      'SELECT COALESCE(SUM(amount_cents), 0) AS t FROM reserve_movements',
    );
    return rows.first['t'] as int;
  }

  /// Movimentos, do mais recente para o mais antigo.
  Future<List<ReserveMovement>> history({int? limit}) async {
    final rows = await _db.query('reserve_movements', orderBy: 'date DESC, id DESC', limit: limit);
    return rows.map(ReserveMovement.fromMap).toList();
  }

  /// Quanto foi guardado (+) ou retirado (−) no mês, sem as correções de total.
  /// Entra no saldo do mês com o sinal trocado: guardar tira do saldo.
  Future<int> movedInMonth(DateTime month) async {
    final rows = await _db.rawQuery(
      'SELECT COALESCE(SUM(amount_cents), 0) AS t FROM reserve_movements '
      "WHERE kind != 'adjust' AND substr(date, 1, 7) = ?",
      [Dates.refMonth(month)],
    );
    return rows.first['t'] as int;
  }

  Future<void> deposit(int cents, DateTime date, {String? note, bool byVoice = false}) =>
      _insert(ReserveMove.deposit, cents.abs(), date, note, byVoice);

  Future<void> withdraw(int cents, DateTime date, {String? note, bool byVoice = false}) =>
      _insert(ReserveMove.withdraw, -cents.abs(), date, note, byVoice);

  /// Corrige o total para [cents], gravando a diferença. Sem diferença, não grava nada.
  Future<void> setTotal(int cents, DateTime date, {bool byVoice = false}) async {
    final diff = cents - await total();
    if (diff != 0) await _insert(ReserveMove.adjust, diff, date, null, byVoice);
  }

  Future<void> delete(int id) => _db.delete('reserve_movements', where: 'id = ?', whereArgs: [id]);

  Future<void> _insert(
    ReserveMove kind,
    int cents,
    DateTime date,
    String? note,
    bool byVoice,
  ) async {
    if (cents == 0) return;
    await _db.insert(
      'reserve_movements',
      ReserveMovement(
        kind: kind,
        amountCents: cents,
        date: date,
        note: note,
        byVoice: byVoice,
      ).toMap(),
    );
  }
}
