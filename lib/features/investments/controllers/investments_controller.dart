import 'package:flutter/foundation.dart';

import 'package:clt/core/events/data_changes.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/investments/data/reserve_repository.dart';
import 'package:clt/features/investments/models/reserve_movement.dart';
import 'package:clt/features/recurrences/data/recurrence_repository.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';

class InvestmentsController extends ChangeNotifier {
  InvestmentsController(this._reserve, this._recurrences, this._changes);

  final ReserveRepository _reserve;
  final RecurrenceReader _recurrences;
  final DataChangeNotifier _changes;

  static const goalMonths = 6;

  int totalCents = 0;
  int fixedCostsCents = 0;
  List<ReserveMovement> history = const [];
  bool loading = true;

  int? get goalCents => fixedCostsCents > 0 ? fixedCostsCents * goalMonths : null;

  double? get monthsCovered =>
      fixedCostsCents > 0 ? (totalCents < 0 ? 0 : totalCents / fixedCostsCents) : null;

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

  Future<void> deposit(int cents) => _write(() => _reserve.deposit(cents, Dates.today()));

  Future<void> withdraw(int cents) => _write(() => _reserve.withdraw(cents, Dates.today()));

  Future<void> setTotal(int cents) => _write(() => _reserve.setTotal(cents, Dates.today()));

  Future<void> delete(int id) => _write(() => _reserve.delete(id));

  Future<void> _write(Future<void> Function() action) async {
    await action();
    _changes.dataChanged();
    await load();
  }
}
