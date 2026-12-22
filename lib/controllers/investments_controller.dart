import 'package:flutter/foundation.dart';

import '../core/utils/dates.dart';
import '../data/repositories/recurrence_repository.dart';
import '../data/repositories/reserve_repository.dart';
import '../models/recurrence.dart';
import '../models/reserve_movement.dart';

/// Investimentos: reserva de emergência (total, guardar, retirar, corrigir e histórico).
class InvestmentsController extends ChangeNotifier {
  InvestmentsController(this._reserve, this._recurrences);

  final ReserveRepository _reserve;
  final RecurrenceRepository _recurrences;

  /// Meta comum de reserva: 6 meses de custos fixos.
  static const goalMonths = 6;

  int totalCents = 0;
  int fixedCostsCents = 0;
  List<ReserveMovement> history = const [];
  bool loading = true;

  /// Meta em reais: 6× os custos fixos por mês. Sem custos fixos, não há meta.
  int? get goalCents => fixedCostsCents > 0 ? fixedCostsCents * goalMonths : null;

  /// Quantos meses de custos fixos a reserva cobre (ex.: 2,4).
  double? get monthsCovered =>
      fixedCostsCents > 0 ? (totalCents < 0 ? 0 : totalCents / fixedCostsCents) : null;

  /// Progresso até a meta, de 0 a 1.
  double? get goalProgress {
    final goal = goalCents;
    if (goal == null) return null;
    return (totalCents / goal).clamp(0, 1).toDouble();
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    final results = await Future.wait([
      _reserve.total(),
      _reserve.history(),
      _recurrences.active(),
    ]);
    totalCents = results[0] as int;
    history = results[1] as List<ReserveMovement>;
    fixedCostsCents = (results[2] as List<Recurrence>).fold(0, (sum, r) => sum + r.amountCents);
    loading = false;
    notifyListeners();
  }

  Future<void> deposit(int cents) async {
    await _reserve.deposit(cents, Dates.today());
    await load();
  }

  Future<void> withdraw(int cents) async {
    await _reserve.withdraw(cents, Dates.today());
    await load();
  }

  Future<void> setTotal(int cents) async {
    await _reserve.setTotal(cents, Dates.today());
    await load();
  }

  Future<void> delete(int id) async {
    await _reserve.delete(id);
    await load();
  }
}
